"""Lint column descriptions in dbt_architecture.

Errors:
  - a column description restates the text of a shared doc block instead of referencing it
  - a {{ doc('name') }} reference that has no matching {% docs name %} block
Pass-through columns are checked with generate_column_docs.py (out of date or conflicting references).

Run from the repo root:  python3 scripts/check_column_docs.py
Exit code 1 if there are errors.
"""
import glob
import os
import re
import sys

import yaml

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
MODELS = os.path.join(ROOT, "models")

DOC_RE = re.compile(r"\{%\s*docs\s+(\w+)\s*%\}(.*?)\{%\s*enddocs\s*%\}", re.S)
REF_RE = re.compile(r"\{\{\s*doc\(\s*['\"](\w+)['\"]\s*\)\s*\}\}")
MODEL_REF_RE = re.compile(r"ref\(\s*['\"](\w+)['\"]\s*\)")


def norm(text):
    return re.sub(r"\s+", " ", text or "").strip()


def load_docs():
    docs = {}
    for path in glob.glob(os.path.join(MODELS, "**", "*.md"), recursive=True):
        for name, body in DOC_RE.findall(open(path).read()):
            docs[name] = norm(body)
    return docs


def load_models():
    """Return {model_name: {"columns": {col: raw_description}, "refs": set(), "sql": path}}."""
    models = {}
    for yml in glob.glob(os.path.join(MODELS, "**", "*.yml"), recursive=True):
        try:
            data = yaml.safe_load(open(yml)) or {}
        except yaml.YAMLError as exc:
            raise SystemExit(f"YAML error in {yml}: {exc}")
        for m in data.get("models") or []:
            name = m["name"]
            cols = {c["name"]: (c.get("description") or "") for c in m.get("columns") or []}
            sql = os.path.join(os.path.dirname(yml), name + ".sql")
            refs = set()
            if os.path.exists(sql):
                refs = set(MODEL_REF_RE.findall(open(sql).read()))
            models[name] = {"columns": cols, "refs": refs, "yml": yml}
    return models


def main():
    docs = load_docs()
    models = load_models()
    errors, warnings = [], []

    for name, m in sorted(models.items()):
        for col, desc in m["columns"].items():
            text = norm(REF_RE.sub("", desc))
            for ref in REF_RE.findall(desc):
                if ref not in docs:
                    errors.append(f"{name}.{col}: doc('{ref}') has no {{% docs {ref} %}} block")
            if text:
                for doc_name, doc_text in docs.items():
                    if text == doc_text:
                        errors.append(f"{name}.{col}: restates doc '{doc_name}'; use {{{{ doc('{doc_name}') }}}}")
                        break

    # pass-through columns must reference the doc their upstream model uses
    import importlib.util
    spec = importlib.util.spec_from_file_location(
        "generate_column_docs", os.path.join(os.path.dirname(os.path.abspath(__file__)), "generate_column_docs.py"))
    gen = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(gen)
    changes, conflicts = gen.pending_changes()
    for c in changes:
        errors.append(f"{c['model']}.{c['column']}: out of date with upstream; run scripts/generate_column_docs.py --write")
    for name, col, have, want in conflicts:
        errors.append(f"{name}.{col}: references doc '{have}' but upstream uses '{want}'")

    for e in errors:
        print("ERROR", e)
    print(f"{len(docs)} doc blocks, {len(models)} models: {len(errors)} errors, {len(warnings)} warnings")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
