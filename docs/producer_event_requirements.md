# What we need from event producers

**Audience:** squads that produce integration events and register them with the async schema tooling (`lunarctl schema`).
**Purpose:** list what the data platform needs to be told, so we can document, test and protect the event data in the warehouse without guessing.

Anything we can't read from the schema we have to infer from sample data. That is slow and sometimes wrong, especially for nullability, accepted values and PII.

Each item has a **priority** and a **status**:

- **Priority:** **Must** (we can't publish a correct model without it), **Should** (weaker docs or tests without it), **Nice** (helps, not blocking).
- **Status:** **Supported** (the schema already carries it, producers only need to fill it in), **Convention** (protobuf can hold it, usually in a comment, but nothing enforces it yet), **Gap** (there is no place for it today).

---

## 1. Checklist for a producer

Before publishing a new event or a new version:

- [ ] The owning squad and a contact are known to the data platform. *Example: `@lunarway/squad-northstar`, Slack `#squad-northstar`.*
- [ ] The message comment says when the event is emitted, which field is the entity key, and whether it is a snapshot or a delta. *Example: "Emitted when a user completes sign-up. Snapshot. Entity key: user_id."*
- [ ] Every field has a comment that explains what it means. *Example: `// Full name as entered by the user at sign-up.`*
- [ ] Every field says whether it is required or optional. *Example: `// Required.` or `// Optional, only set when status is CLOSED.`*
- [ ] Every closed set of values is an `enum`, with a comment per value. *Example: `enum UserStatus { USER_STATUS_ACTIVE = 1; ... }`.*
- [ ] Every `repeated` field says what identifies one element. *Example: `// One item per order line. line_id identifies it.`*
- [ ] Every personal data field has `redact = true`, the message has an `id` field, and the entity has a retire event. *Example: `string full_name = 2 [(lunar.metadata.pii.v1.redact) = true];`*
- [ ] Personal data that is not a string (dates, numbers, lists) is flagged in the field comment. *Example: `// Personal data. Date of birth.` above a `google.protobuf.Timestamp`.*

---

## 2. Event level

| # | What we need | Priority | Status | Example |
|---|--------------|----------|--------|---------|
| 2.1 | **Owning squad**, as a GitHub team handle, plus a Slack channel or other contact | Must | Gap | `@lunarway/squad-northstar`, Slack `#squad-northstar` |
| 2.2 | **Domain, service and entity** the event belongs to | Must | Supported | Domain `onboarding`, service `user`, entity `user`, set in `schema.yaml` under `produce.integrationEvents`. Proto package `lunar.onboarding.user.v1` |
| 2.3 | **Event name:** one proto message per event | Must | Supported | `message UserCreated { ... }` |
| 2.4 | **Event description:** when the event is emitted and what one event means. Goes in the comment above the message, carried into the schema as `doc` | Must | Supported | `// Emitted when a user completes sign-up. Full snapshot of the user.` |
| 2.5 | **Entity key:** the field that identifies the entity the event is about. The PII id option only exists for personal data, so the key is stated in the message comment | Must | Convention | `// Entity key: user_id.` above `string user_id = 1;` |
| 2.6 | **Snapshot or delta:** whether each event carries the full state of the entity, or only what changed. Decides whether one event is enough to know the current state | Must | Convention | `UserUpdated` carries every user field (snapshot). `UserEmailChanged` carries only `email` (delta) |
| 2.7 | **Versioning:** a breaking change becomes a new message in the same proto file with a suffix, and the old one is marked deprecated. Breaking changes are checked by the tooling | Must | Supported | `UserCreatedV2` is added, and `UserCreated` is marked `deprecated` |
| 2.8 | **Ordering and sequence:** how events for one entity are ordered, and whether they can arrive out of order, twice, or with gaps. Decides how we pick the latest row | Should | Convention | `// Events for one user are ordered by sequence. sequence goes up by one per change.` |
| 2.9 | **Delivery guarantees:** at-least-once (duplicates possible), at-most-once (loss possible), and whether old events are re-sent in replays or backfills. Stated once per service | Should | Convention | "At least once. We re-send all events for March 2026 after the fix in ticket X." A duplicate is then expected, not a failed unique test |
| 2.10 | **Lifecycle:** how the entity ends (its own event, a status value, or nothing). Without this, a closed account looks active forever. Personal data deletion is different, see 4.5 | Should | Convention | `// A UserClosed event is sent when the account is closed. No events follow it.` |
| 2.11 | **Deprecation:** which events and fields are deprecated, why, and what replaces them | Should | Supported | `string name = 1 [deprecated = true];` with `// Deprecated: use full_name instead.` |
| 2.12 | **Volume and freshness:** rough events per day, and how quickly they should be available | Nice | Gap | "About 5,000 events a day, available within 5 minutes." |

---

## 3. Field level

Needed for **every field in the payload**, including nested messages.

| # | What we need | Priority | Status | Example |
|---|--------------|----------|--------|---------|
| 3.1 | **Description** in business terms, not just the name restated. Goes in the comment above the field, carried into the schema as `doc` | Must | Supported | `// Full name as entered by the user at sign-up.` |
| 3.2 | **Data type and format:** the type, and for money whether the amount is in minor or major units and where the currency is. For timestamps, the time zone | Must | Supported for the type, convention for the rest | `int64 balance_minor = 3;` with `// Amount in minor units (øre).` Timestamps as `google.protobuf.Timestamp`, in UTC |
| 3.3 | **Required or optional:** whether the field is always set. proto3 cannot express "required", and an empty string or `0` can be a real value or "not set" | Must | Convention | `// Required.` above `string user_id = 1;`. `// Optional.` above `string middle_name = 2;` |
| 3.4 | **Conditional presence:** a field that is only set in some cases | Should | Convention | `// Optional, only set when status is CLOSED.` above `string closed_reason = 6;`. Without this, an empty value looks like a failure |
| 3.5 | **Allowed values:** every closed set is a proto `enum`, with a comment per value, and whether new values can be added without notice | Must | Supported | `enum UserStatus { USER_STATUS_UNSPECIFIED = 0; USER_STATUS_ACTIVE = 1; USER_STATUS_CLOSED = 2; }` with `// New values may be added without notice.` on the enum |
| 3.6 | **Uniqueness:** whether the value is unique per event, per entity, or across everything | Should | Convention | `// Unique per order. One order emits many events, all with the same order_id.` |
| 3.7 | **References:** if the field holds the id of another entity, which one | Should | Convention | `// Reference: payment service, entity account.` above `string account_id = 4;` |
| 3.8 | **Value constraints:** range, length or format | Nice | Convention | `// ISO 3166-1 alpha-2, e.g. DK.` above `string country_code = 5;` |
| 3.9 | **Repeated fields and nested messages:** what identifies one element, and whether the list can be empty. We split lists into their own tables, and an empty list produces no rows. Nested messages that are not events start with a lowercase letter, so the tooling does not treat them as events | Must for lists | Convention | `// One item per order line. line_id identifies it. Can be empty for a cancelled order.` above `repeated orderLine lines = 7;` |

---

## 4. Sensitivity and personal data

This is where a wrong guess has the highest cost. The tooling already supports most of it, so this section is mostly "use what exists".

| # | What we need | Priority | Status | Example |
|---|--------------|----------|--------|---------|
| 4.1 | **Redact annotation** on every field that is, or may contain, personal data: names, addresses, emails, phone numbers, national ids (CPR, CVR), account numbers, birth dates, free text. Redacted fields are removed when the entity is off-boarded and the retention period has passed | Must | Supported | `string full_name = 2 [(lunar.metadata.pii.v1.redact) = true];`. Import `lunar/metadata/pii/v1/pii.proto` |
| 4.2 | **PII identifier:** the field that identifies the person, used to find their data for deletion. If not set, the event's entity id is used | Must when 4.1 is used | Supported | `string user_id = 1 [(lunar.metadata.pii.v1.id) = true];` |
| 4.3 | **Free text and nested payloads:** these can contain personal data even when the field name looks harmless. Annotate conservatively when in doubt | Must | Supported | `string note = 5 [(lunar.metadata.pii.v1.redact) = true];` on a note the user types in. On a nested `address` message, each personal field inside it is redacted |
| 4.4 | **Personal data that is not a string:** dates, numbers or lists. The redact option only works on strings today, so the producer flags them in the field comment until the tooling supports it | Must | Gap | `// Personal data. Date of birth.` above `google.protobuf.Timestamp date_of_birth = 8;` |
| 4.5 | **Retire event:** a message that says an entity must be off-boarded, and when it is published. After the agreed retention period, the data platform removes the personal data for that id | Must for events with personal data | Supported | `message UserDeleted { option (lunar.metadata.pii.v1.retire) = true; string user_id = 1 [(lunar.metadata.pii.v1.id) = true]; }` |

---

## Appendix: what we build from it

| Producer provides | Ends up as |
|-------------------|------------|
| Owning squad | `config.meta.producer` on the event model |
| Message comment | Model `description` |
| Field comment | Column `description` |
| Required / optional | `not_null` test |
| Enum or allowed values | `accepted_values` test |
| Entity key / uniqueness | `id` column and `unique` test |
| Reference to another entity | `relationships` test |
| `redact = true` | `meta.pii: true` and hash-out or removal of the column |
| Repeated field | Separate unnested model |

## Sources

This document was written against these repositories: `async-schema-tooling` (`docs/pii.md`, `docs/getting-started.md`, `docs/include-structs.md`, `schema.yaml` model) and `hubble-async-schema-ingestion` (`internal/convert`, which turns proto comments into schema `doc` fields).
