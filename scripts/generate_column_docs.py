#!/usr/bin/env python3
"""Keep column descriptions in downstream models in step with their upstream models.

A column in a downstream model is a pass-through when the model's SQL selects it unchanged
(a plain column reference, or a plain `x as <same name>`). If the upstream model it comes from
documents the column with {{ doc('...') }}, the downstream description must reference the same
doc block. Computed columns (casts, functions, renames) keep their own text.

The lineage is followed through intermediate models, so a mart that selects a column from a
stage model gets the doc of the event the stage model took it from.

Usage (from the repo root):
  python3 scripts/generate_column_docs.py           # report what would change
  python3 scripts/generate_column_docs.py --write   # apply the changes

Only the description lines of the affected columns are edited, so the rest of each yml file keeps
its formatting. Columns whose existing description references a different doc block are reported
as conflicts and left alone.
"""
import glob
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
MODELS = os.path.join(ROOT, "models")

REF_RE = re.compile(r"ref\(\s*['\"](\w+)['\"]\s*\)")
DOC_CALL_RE = re.compile(r"\{\{\s*doc\(\s*['\"](\w+)['\"]\s*\)\s*\}\}")
DOC_BLOCK_RE = re.compile(r"\{%\s*docs\s+(\w+)\s*%\}(.*?)\{%\s*enddocs\s*%\}", re.S)
PLAIN_RE = re.compile(r"^[A-Za-z_]\w*(\.[A-Za-z_]\w*)?$")
COLUMN_START_RE = re.compile(r"^      - name: (\S+)\s*$")


def norm(text):
    return re.sub(r"\s+", " ", text or "").strip()


def strip_sql_comments(sql):
    return "\n".join(line.split("--")[0] for line in sql.split("\n"))


def load_docs():
    docs = {}
    for path in glob.glob(os.path.join(MODELS, "**", "*.md"), recursive=True):
        for name, body in DOC_BLOCK_RE.findall(open(path).read()):
            docs[name] = norm(body)
    return docs


def load_models():
    """Return {model: {"yml", "sql", "refs", "columns": {name: description}}}."""
    models = {}
    for yml in glob.glob(os.path.join(MODELS, "**", "*.yml"), recursive=True):
        text = open(yml).read()
        for m in model_entries(text):
            sql_path = os.path.join(os.path.dirname(yml), m["name"] + ".sql")
            sql = strip_sql_comments(open(sql_path).read()) if os.path.exists(sql_path) else ""
            refs = list(dict.fromkeys(REF_RE.findall(sql)))
            columns = {}
            for col in column_blocks(text, m["name"]):
                columns[col["name"]] = col["description"]
            models[m["name"]] = {"yml": yml, "sql": sql, "refs": refs, "columns": columns}
    return models


def model_entries(text):
    return [{"name": n} for n in re.findall(r"^  - name: (\S+)\s*$", text, re.M)]


def column_blocks(text, model):
    """Parse the column entries of one model from the yml text.

    Each entry is {"name", "description"} where description is the raw description
    (single-line or block scalar joined with spaces). Columns are only read from the
    model whose `- name:` line matches `model`.
    """
    lines = text.split("\n")
    start = None
    for i, line in enumerate(lines):
        if re.match(r"^  - name: " + re.escape(model) + r"\s*$", line):
            start = i
            break
    if start is None:
        return []
    end = len(lines)
    for j in range(start + 1, len(lines)):
        if re.match(r"^  - name: ", lines[j]):
            end = j
            break
    out = []
    cols = [k for k in range(start, end) if COLUMN_START_RE.match(lines[k])]
    for idx, k in enumerate(cols):
        stop = cols[idx + 1] if idx + 1 < len(cols) else end
        name = COLUMN_START_RE.match(lines[k]).group(1)
        desc = ""
        for n in range(k + 1, stop):
            line = lines[n]
            if re.match(r"^        description:", line):
                single = re.match(r'^        description: "(.*)"\s*$', line)
                if single:
                    desc = single.group(1)
                else:
                    parts = []
                    for p in range(n + 1, stop):
                        if re.match(r"^          ", lines[p]):
                            parts.append(lines[p].strip())
                        else:
                            break
                    desc = " ".join(parts)
                break
        out.append({"name": name, "description": desc})
    return out


def classify(sql, col):
    """'plain' if the SQL selects col unchanged, 'computed' if it is transformed, None if not selected."""
    plain = computed = False
    for line in sql.split("\n"):
        m = re.search(r"(.+?)\s+as\s+" + re.escape(col) + r"\b", line)
        if m:
            expr = m.group(1).rstrip().rstrip(",").strip().split(",")[-1].strip()
            if PLAIN_RE.match(expr):
                plain = True
            else:
                computed = True
            continue
        if re.fullmatch(r"\s*(\w+\.)?" + re.escape(col) + r"\s*,?\s*", line):
            plain = True
    if computed:
        return "computed"
    return "plain" if plain else None


def origin_of(models, name, col, seen=()):
    """Where a column's definition comes from.

    Returns ("doc", doc_name), ("text", plain_text) or None. A doc reference always wins over
    plain text. Plain text is copied from the origin model, so a downstream copy mirrors it.
    """
    model = models.get(name)
    if model is None:
        return None
    if not model["refs"]:  # origin model (sources only): its own yml is the definition
        desc = model["columns"].get(col)
        if desc is None:
            return None
        refs = DOC_CALL_RE.findall(desc)
        if refs:
            return ("doc", refs[0])
        text = norm(desc)
        return ("text", text) if text else None
    if classify(model["sql"], col) != "plain":
        return None
    for upstream in model["refs"]:
        if upstream in seen or upstream not in models:
            continue
        found = origin_of(models, upstream, col, seen + (name,))
        if found:
            return found
    return None


def pending_changes():
    """Return (changes, conflicts). Each change describes one column whose description must change."""
    docs = load_docs()
    models = load_models()
    changes, conflicts = [], []
    for name, model in sorted(models.items()):
        if not model["refs"]:
            continue
        for col, raw in model["columns"].items():
            origin = origin_of(models, name, col)
            if origin is None:
                continue
            kind, value = origin
            if kind == "doc":
                existing_refs = DOC_CALL_RE.findall(raw)
                if existing_refs and existing_refs[0] != value:
                    conflicts.append((name, col, existing_refs[0], value))
                    continue
                extra = norm(DOC_CALL_RE.sub("", raw))
                shared = docs.get(value, "")
                if extra.startswith(shared):
                    extra = extra[len(shared):].strip()
                desired = norm("{{ doc('%s') }} %s" % (value, extra))
                if norm(raw) == desired:
                    continue
                changes.append({"model": name, "column": col, "yml": model["yml"],
                                "kind": "doc", "doc": value, "extra": extra})
            else:
                if norm(raw) == value:
                    continue
                if "{{" in value or '"' in value:
                    conflicts.append((name, col, "plain text with jinja or quotes", value))
                    continue
                changes.append({"model": name, "column": col, "yml": model["yml"],
                                "kind": "text", "text": value})
    return changes, conflicts


def apply_change(change):
    path = change["yml"]
    lines = open(path).read().split("\n")
    model = change["model"]
    start = next(i for i, l in enumerate(lines) if re.match(r"^  - name: " + re.escape(model) + r"\s*$", l))
    end = next((j for j in range(start + 1, len(lines)) if re.match(r"^  - name: ", lines[j])), len(lines))
    k = next(i for i in range(start, end) if lines[i] == "      - name: " + change["column"])
    stop = next((i for i in range(k + 1, end) if COLUMN_START_RE.match(lines[i])), end)
    if change["kind"] == "doc":
        new = ["        description: |", "          {{ doc('%s') }}" % change["doc"]]
        if change["extra"]:
            new.append("          " + change["extra"])
    else:
        new = ['        description: "%s"' % change["text"]]
    d = next((i for i in range(k + 1, stop) if lines[i].startswith("        description:")), None)
    if d is not None:
        e = d + 1
        if lines[d].rstrip().endswith("|"):
            while e < stop and lines[e].startswith("          "):
                e += 1
        lines[d:e] = new
    else:
        lines[k + 1:k + 1] = new
    open(path, "w").write("\n".join(lines))


def main():
    write = "--write" in sys.argv
    changes, conflicts = pending_changes()
    for name, col, have, want in conflicts:
        print(f"CONFLICT {name}.{col}: references doc '{have}', upstream says '{want}' (left unchanged)")
    for c in changes:
        what = f"doc('{c['doc']}')" + (" + extra line" if c["extra"] else "") if c["kind"] == "doc" else "copied text"
        print(f"{'UPDATE' if write else 'STALE '} {c['model']}.{c['column']} -> {what}")
    if write:
        for c in changes:
            apply_change(c)
    print(f"{len(changes)} column(s) {'updated' if write else 'out of date'}, {len(conflicts)} conflict(s)")
    return 0 if write or not (changes or conflicts) else 1


if __name__ == "__main__":
    sys.exit(main())
