# Shared column documentation for event models

Each block below is the single definition of a column. Reference it from a yml with
`description: "{{ doc('<block name>') }}"`. Block names are the column names, and dbt
requires them to be unique across the project.

Only add a column to the identifier section when its meaning is identical in every model
that uses it. A column whose meaning depends on the role it plays in an event (for
example `userid` as the subject of a review versus the owner of an account) is described
in the model yml instead.

## Standard event columns

These columns are in every integration event model.

{% docs id %}
Surrogate key of _entityid and _sequence. Grain of the event models: one row per change to one entity. Duplicates are kept on purpose, so use row_number = 1 to pick one row per id.
{% enddocs %}

{% docs _entityid %}
ID of the entity the event is about. The same value is repeated in the entity's own id column in the event model, for example identity_id in identity events.
{% enddocs %}

{% docs _domain %}
Domain of the producing service, as sent in the event.
{% enddocs %}

{% docs _entitytype %}
Entity type of the event, as sent in the event.
{% enddocs %}

{% docs _eventname %}
Name of the event, as sent by the producer.
{% enddocs %}

{% docs _sequence %}
Sequence number of the change for the entity. Higher means newer.
{% enddocs %}

{% docs _timestamp %}
Time the change was emitted, as sent by the producer (UTC).
{% enddocs %}

{% docs most_recent_sequence %}
True only for the newest sequence of the entity.
{% enddocs %}

{% docs row_number %}
Row number per id. Duplicates are kept on purpose; use row_number = 1 to pick one row.
{% enddocs %}

{% docs happened_at %}
_timestamp converted to Europe/Copenhagen time.
{% enddocs %}

{% docs event_day %}
Event date (partition column) used to load the table incrementally.
{% enddocs %}

## Identifier columns

Primary keys that are also foreign keys in other event models. Reference these from a model yml with `{{ doc('<key>') }}` on the first line of the description, and add the event-specific text on a second line.

{% docs account_id %}
ID of the account. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs account_identification_id %}
ID of the account identification. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs aml_report_id %}
ID of the AML report. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs application_id %}
ID of the application. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs batch_id %}
ID of the batch. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs beneficiary_id %}
ID of the beneficiary. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs card_id %}
ID of the card. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs coin_id %}
ID of the coin. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs company_id %}
ID of the company. In the events of that entity this is the primary key, the same value as _entityid. Maps to organisation_id
{% enddocs %}

{% docs enrollment_id %}
ID of the enrollment. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs fee_id %}
ID of the fee. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs gatekeeper_id %}
ID of the gatekeeper. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs group_id %}
ID of the group. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs identity_id %}
ID of the identity in the identity service. In the events of that entity this is the primary key, the same value as _entityid. This id identifies a single person/individual. 
{% enddocs %}

{% docs invitation_id %}
ID of the invitation. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs invoice_id %}
ID of the invoice. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs loan_id %}
ID of the loan. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs onboarding_id %}
ID of the onboarding. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs organisation_id %}
ID of the organisation. In the events of that entity this is the primary key, the same value as _entityid. This identifies a single organisation.
{% enddocs %}

{% docs organisation_party_id %}
ID of the organisation party. In the events of that entity this is the primary key, the same value as _entityid. This is also a user_relation_id. An identity can have one or more organisation_party_ids. This id indicates that the identity has a business relation with Lunar.
{% enddocs %}

{% docs payment_id %}
ID of the payment. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs posting_id %}
ID of the posting. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs private_party_id %}
ID of the private party. In the events of that entity this is the primary key, the same value as _entityid. This is also a user_relation_id. An identity can have one or more private_party_ids. This id indicates that the identity has a private relation with Lunar.
{% enddocs %}

{% docs relation_id %}
ID of the relation. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs subscription_id %}
ID of the subscription. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs transaction_id %}
ID of the transaction. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs transfer_id %}
ID of the transfer. In the events of that entity this is the primary key, the same value as _entityid.
{% enddocs %}

{% docs user_id %}
ID of the user. Internal ID, not personal data. In the events of that entity this is the primary key, the same value as _entityid. This maps to either the organisation_id or the user_relation_id
{% enddocs %}

{% docs user_relation_id %}
ID of the user relation. In the events of that entity this is the primary key, the same value as _entityid. This is an umbrella which holds all private_party_id and organisation_party_id. This id indicates that the identity has or has attempted to create a private or business relation with Lunar.
{% enddocs %}

