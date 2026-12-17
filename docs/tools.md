# MCP tool reference

Endpoint: `https://mcp.contlas.com/mcp`. Contlas exposes 25 tools, 4 resources, and 2 prompts.

For the data model behind these tools, see [concepts.md](concepts.md). For end-to-end sequences, see [workflows.md](workflows.md).

## Conventions

### Results

A successful tool call returns the payload as JSON text in `content[0].text` and as an object in `structuredContent`. A failed call sets `isError: true` and returns `{ "error": "<code>", "message": "<text>" }`. `record_entry` failures on an open conflict also include `existing_entry_id` and `conflict_id`.

Error codes: `permission_denied`, `not_found`, `validation`, `conflict_open`, `human_direction_required`, `version_conflict`, `already_closed`, `outside_authority`, `proposal_changed`.

### Spaces

Every space-scoped tool accepts an optional space reference:

| Parameter | Type | Description |
| --- | --- | --- |
| `space_id` | uuid | Space id. |
| `space_slug` | string | Space slug. |

If both are omitted and the credential has exactly one space, that space is used. Otherwise the call fails with `validation` ("Pass space_id or space_slug.").

### Scopes

| Scope needed | Tools |
| --- | --- |
| Any of `context:read`, `context:write`, `context:resolve` | All read tools: `get_self`, `list_spaces`, `get_brief`, `search_context`, `get_entry`, `list_recent`, `list_conflicts`, `get_decision`, `list_decisions`, `get_decision_history`, `get_authority_policy`, `list_stalled_decisions` |
| `context:write` | `record_entry`, `create_decision`, `update_decision`, `respond_to_decision`, `close_decision`, `confirm_decision`, `mark_decision_blocked`, `detect_decision_gaps`, `run_chase` |
| `context:resolve` | `confirm_entry`, `supersede_entry`, `resolve_conflict`, `set_authority_policy`; also `close_decision` and `confirm_decision` when `human_directed` is `true` |

### Formats

- Context entry `key`: lowercase words or digits separated by dots, e.g. `launch.date`. Pattern `^[a-z0-9]+(\.[a-z0-9]+)*$`, max 120.
- Decision or rule `category`: lowercase words or digits separated by underscores, e.g. `go_no_go` or `pricing`. Pattern `^[a-z0-9]+(_[a-z0-9]+)*$`, max 80.
- `due_at` and `now`: ISO date-time strings, e.g. `2027-01-08T17:00:00Z`.
- `human_directed`: `true` only when the person explicitly directed the action.

### Enums

| Enum | Values |
| --- | --- |
| Entry `type` | `decision`, `fact`, `task`, `preference` |
| Entry `status` | `proposal`, `assumption`, `confirmed_decision`, `conflicting`, `superseded` |
| Entry `task_state` | `open`, `done` |
| `record_entry` `status` | `proposal`, `assumption` |
| Conflict `status` | `open`, `resolved` |
| Decision `status` | `open`, `blocked`, `closed` |
| Decision `owner_kind` | `agent`, `human` |
| Response `kind` | `response`, `objection` |
| Authority `effect` | `agent_may_confirm`, `human_required` |
| `blocker_type` | `external_party`, `missing_info`, `human_signature`, `human_approval`, `open_conflict` |
| Blocker classification | `blocker`, `punt` |
| Chase step | `none`, `owner`, `human` |
| History actor kind | `agent`, `human`, `system` |
| Authorization mechanism | `agent_write`, `authority_policy`, `human_directed`, `human_dashboard`, `system` |

### Entry object

```json
{
  "id": "c1d2e3f4-a5b6-4c7d-8e9f-0a1b2c3d4e5f",
  "space_id": "a3b9d2c1-4e5f-4a6b-8c7d-9e0f1a2b3c4d",
  "space_slug": "launch",
  "type": "decision",
  "key": "launch.date",
  "title": "Launch date",
  "body": "Launch on Product Hunt on January 19.",
  "status": "confirmed_decision",
  "confirmed": true,
  "status_note": "Confirmed by the person. Current direction.",
  "superseded_by": null,
  "status_reason": "Person directed this resolution.",
  "conflict_flag": null,
  "tags": [],
  "version": 3,
  "task_state": null,
  "created_at": "2026-12-17T18:00:00.000Z",
  "updated_at": "2026-12-18T16:20:00.000Z",
  "provenance": {
    "credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10",
    "credential_label": "ChatGPT",
    "model_provider": "openai",
    "model_name": "gpt"
  }
}
```

### Decision object

```json
{
  "id": "f4a5b6c7-d8e9-4f0a-9b1c-2d3e4f5a6b7c",
  "space_id": "a3b9d2c1-4e5f-4a6b-8c7d-9e0f1a2b3c4d",
  "space_slug": "launch",
  "category": "launch_plan",
  "title": "Product Hunt launch date",
  "body": "Launch on January 19, after billing is live.",
  "status": "open",
  "owner": { "kind": "agent", "credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10", "label": "ChatGPT" },
  "blocker": null,
  "due_at": "2027-01-08T17:00:00.000Z",
  "outcome": null,
  "closed_at": null,
  "flags": { "missing_owner": false, "missing_due_date": false, "routed_to_human": false, "punt": false, "overdue": false },
  "chase": { "active": false, "step": "none" },
  "pending_proposal": null,
  "created_at": "2026-12-18T15:00:00.000Z",
  "updated_at": "2026-12-18T15:00:00.000Z",
  "provenance": {
    "credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10",
    "credential_label": "ChatGPT",
    "model_provider": "openai",
    "model_name": "gpt"
  }
}
```

A routed proposal looks like:

```json
{
  "pending_proposal": {
    "event_id": "4d5e6f7a-8b9c-4d0e-9f1a-3b4c5d6e7f8a",
    "action": "confirmed",
    "outcome": "Launch on Product Hunt on January 19.",
    "reason": "Objection resolved.",
    "proposed_at": "2026-12-18T16:10:00.000Z",
    "proposed_by": { "credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10", "label": "ChatGPT" }
  }
}
```

## Tool index

| Domain | Tool | Access |
| --- | --- | --- |
| Identity and spaces | [`get_self`](#get_self) | Read |
| | [`list_spaces`](#list_spaces) | Read |
| Context | [`get_brief`](#get_brief) | Read |
| | [`search_context`](#search_context) | Read |
| | [`get_entry`](#get_entry) | Read |
| | [`list_recent`](#list_recent) | Read |
| | [`record_entry`](#record_entry) | Write |
| | [`confirm_entry`](#confirm_entry) | Resolve, human directed |
| | [`supersede_entry`](#supersede_entry) | Resolve, human directed |
| Conflicts | [`list_conflicts`](#list_conflicts) | Read |
| | [`resolve_conflict`](#resolve_conflict) | Resolve, human directed |
| Decisions | [`create_decision`](#create_decision) | Write |
| | [`get_decision`](#get_decision) | Read |
| | [`list_decisions`](#list_decisions) | Read |
| | [`update_decision`](#update_decision) | Write |
| | [`respond_to_decision`](#respond_to_decision) | Write |
| | [`get_decision_history`](#get_decision_history) | Read |
| | [`close_decision`](#close_decision) | Write, authority checked |
| | [`confirm_decision`](#confirm_decision) | Write, authority checked |
| Delegated authority | [`set_authority_policy`](#set_authority_policy) | Resolve, human directed |
| | [`get_authority_policy`](#get_authority_policy) | Read |
| Accountability | [`mark_decision_blocked`](#mark_decision_blocked) | Write |
| | [`detect_decision_gaps`](#detect_decision_gaps) | Write |
| | [`run_chase`](#run_chase) | Write |
| | [`list_stalled_decisions`](#list_stalled_decisions) | Read |

## Identity and spaces

### get_self

Return the credential's id, label, model, and the scopes and spaces on it. Does not return a secret.

No parameters.

```json
{ "name": "get_self", "arguments": {} }
```

```json
{
  "agent": {
    "id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10",
    "label": "ChatGPT",
    "model": { "provider": "openai", "name": "gpt" }
  },
  "permissions": [
    {
      "space_id": "a3b9d2c1-4e5f-4a6b-8c7d-9e0f1a2b3c4d",
      "space_slug": "launch",
      "scopes": ["context:read", "context:write", "context:resolve"]
    }
  ]
}
```

### list_spaces

List spaces this credential may see.

No parameters.

```json
{
  "spaces": [
    { "id": "a3b9d2c1-4e5f-4a6b-8c7d-9e0f1a2b3c4d", "slug": "launch", "name": "Launch", "kind": "personal" }
  ]
}
```

## Context

### get_brief

Load the current confirmed context for a space. Proposals and assumptions are in separate labeled lists and are not the current direction. Conflicts include both entries. Superseded entries are omitted. Each list holds up to 20 entries.

| Parameter | Type | Required |
| --- | --- | --- |
| `space_id` | uuid | No |
| `space_slug` | string | No |

```json
{ "name": "get_brief", "arguments": { "space_slug": "launch" } }
```

```json
{
  "space": { "id": "a3b9d2c1-4e5f-4a6b-8c7d-9e0f1a2b3c4d", "slug": "launch", "name": "Launch", "kind": "personal" },
  "decisions": [{ "id": "0b7e5c2a-1d3f-4e6a-9b8c-7d6e5f4a3b2c", "type": "decision", "key": "launch.channel", "title": "Launch channel", "status": "confirmed_decision", "confirmed": true }],
  "facts": [],
  "preferences": [],
  "open_tasks": [],
  "proposals": [{ "id": "c1d2e3f4-a5b6-4c7d-8e9f-0a1b2c3d4e5f", "type": "decision", "key": "launch.date", "title": "Launch date", "status": "proposal", "confirmed": false }],
  "assumptions": [],
  "conflicts": []
}
```

### search_context

Search context entries. The default status filter is `["confirmed_decision"]`, so proposals, assumptions, conflicting, and superseded entries are not returned unless you pass `statuses`. When the default filter hides matches, the result includes `hidden_by_status_filter` counts and a `hint`. Every entry carries `confirmed` and `status_note`.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `space_id` | uuid | No | |
| `space_slug` | string | No | |
| `query` | string | No | Max 500 characters. Full-text search over title and body. |
| `types` | array of enum | No | `decision`, `fact`, `task`, `preference`. |
| `tags` | array of string | No | |
| `statuses` | array of enum | No | Statuses to include. Add `proposal` and `assumption` to see unconfirmed entries. |
| `limit` | integer | No | 1 to 50. Default 20. |

```json
{
  "name": "search_context",
  "arguments": { "space_slug": "launch", "query": "launch date" }
}
```

```json
{
  "entries": [],
  "status_filter": { "statuses": ["confirmed_decision"], "defaulted": true },
  "hidden_by_status_filter": { "proposal": 1 },
  "hint": "The default status filter (confirmed_decision) hid 1 proposal entry. Pass statuses to include them. Proposals and assumptions are unconfirmed, not established facts."
}
```

### get_entry

Read one entry by id, including superseded history.

| Parameter | Type | Required |
| --- | --- | --- |
| `id` | uuid | Yes |

Returns `{ "entry": <entry> }`.

### list_recent

List recently changed entries, newest first. The default status filter is `["confirmed_decision", "conflicting"]`. When the default hides entries, the result includes `hidden_by_status_filter` counts and a `hint`.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `space_id` | uuid | No | |
| `space_slug` | string | No | |
| `statuses` | array of enum | No | Statuses to include. |
| `since` | datetime string | No | Only entries changed after this time. |
| `limit` | integer | No | 1 to 50. Default 20. |

```json
{
  "entries": [{ "id": "d2e3f4a5-b6c7-4d8e-9f0a-1b2c3d4e5f6a", "key": "launch.date", "status": "conflicting" }],
  "status_filter": { "statuses": ["confirmed_decision", "conflicting"], "defaulted": true }
}
```

### record_entry

Record a proposal or an assumption. Cannot confirm a decision. If the key already has a different body, both entries are kept and a conflict is flagged. If the key already has the same body, the existing entry is returned with `created: false`. If the key already has an open conflict, the call fails with `conflict_open`.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `space_id` | uuid | No | |
| `space_slug` | string | No | |
| `type` | enum | Yes | `decision`, `fact`, `task`, `preference`. |
| `key` | string | No | Dot-separated lowercase key. |
| `title` | string | Yes | 1 to 200 characters. |
| `body` | string | Yes | 1 to 8000 characters. |
| `tags` | array of string | No | Up to 10 tags, each 1 to 40 characters. |
| `task_state` | enum | No | `open` (default for tasks) or `done`. Tasks only. |
| `status` | enum | No | `proposal` (default) or `assumption`. |
| `status_reason` | string | No | Max 500 characters. |

```json
{
  "name": "record_entry",
  "arguments": {
    "space_slug": "launch",
    "type": "decision",
    "key": "launch.date",
    "title": "Launch date",
    "body": "Launch on Product Hunt on January 19, after billing is live.",
    "status": "proposal"
  }
}
```

```json
{
  "entry": {
    "id": "c1d2e3f4-a5b6-4c7d-8e9f-0a1b2c3d4e5f",
    "type": "decision",
    "key": "launch.date",
    "title": "Launch date",
    "body": "Launch on Product Hunt on January 19, after billing is live.",
    "status": "proposal",
    "confirmed": false,
    "status_note": "Unconfirmed proposal. Not an established fact.",
    "version": 1
  },
  "created": true
}
```

Conflict result:

```json
{
  "entry": { "id": "d2e3f4a5-b6c7-4d8e-9f0a-1b2c3d4e5f6a", "key": "launch.date", "status": "conflicting", "confirmed": false },
  "created": true,
  "conflict": {
    "id": "e3f4a5b6-c7d8-4e9f-8a1b-2c3d4e5f6a7b",
    "space_id": "a3b9d2c1-4e5f-4a6b-8c7d-9e0f1a2b3c4d",
    "key": "launch.date",
    "status": "open",
    "flagged": true,
    "entries": [
      { "id": "c1d2e3f4-a5b6-4c7d-8e9f-0a1b2c3d4e5f", "status": "conflicting" },
      { "id": "d2e3f4a5-b6c7-4d8e-9f0a-1b2c3d4e5f6a", "status": "conflicting" }
    ],
    "human_directed": null,
    "resolved_via": null
  }
}
```

### confirm_entry

Promote a proposal or assumption to `confirmed_decision` only when the person has explicitly directed the agent to. Otherwise the status is unchanged.

| Parameter | Type | Required |
| --- | --- | --- |
| `id` | uuid | Yes |
| `expected_version` | integer (min 1) | Yes |
| `human_directed` | boolean | Yes |
| `status_reason` | string (1 to 500) | Yes |

Errors: `human_direction_required`, `version_conflict`, `validation` (the entry is not a proposal or assumption), `not_found`.

Returns `{ "entry": <entry> }` with `status: "confirmed_decision"`.

### supersede_entry

Mark an entry superseded only when the person has explicitly directed the agent to. Name the entry that replaces it and the reason. Superseded entries are history and are not returned as current.

| Parameter | Type | Required |
| --- | --- | --- |
| `id` | uuid | Yes |
| `expected_version` | integer (min 1) | Yes |
| `superseded_by` | uuid | Yes |
| `human_directed` | boolean | Yes |
| `status_reason` | string (1 to 500) | Yes |

The replacement must be in the same space and cannot be the entry itself. Returns `{ "entry": <entry> }` with `status: "superseded"`.

## Conflicts

### list_conflicts

List unresolved conflicts, newest first. Each one is flagged and contains both entries.

| Parameter | Type | Required |
| --- | --- | --- |
| `space_id` | uuid | No |
| `space_slug` | string | No |
| `limit` | integer (1 to 50) | No |

```json
{
  "conflicts": [
    {
      "id": "e3f4a5b6-c7d8-4e9f-8a1b-2c3d4e5f6a7b",
      "space_id": "a3b9d2c1-4e5f-4a6b-8c7d-9e0f1a2b3c4d",
      "key": "launch.date",
      "status": "open",
      "flagged": true,
      "entries": [
        { "id": "c1d2e3f4-a5b6-4c7d-8e9f-0a1b2c3d4e5f", "status": "conflicting" },
        { "id": "d2e3f4a5-b6c7-4d8e-9f0a-1b2c3d4e5f6a", "status": "conflicting" }
      ],
      "human_directed": null,
      "resolved_via": null
    }
  ]
}
```

### resolve_conflict

Resolve a flagged conflict only when the person has explicitly directed the agent to and has said which entry wins. The winner becomes `confirmed_decision`; the other entry becomes `superseded`.

| Parameter | Type | Required |
| --- | --- | --- |
| `conflict_id` | uuid | Yes |
| `winner_entry_id` | uuid | Yes |
| `human_directed` | boolean | Yes |

```json
{
  "name": "resolve_conflict",
  "arguments": {
    "conflict_id": "e3f4a5b6-c7d8-4e9f-8a1b-2c3d4e5f6a7b",
    "winner_entry_id": "d2e3f4a5-b6c7-4d8e-9f0a-1b2c3d4e5f6a",
    "human_directed": true
  }
}
```

```json
{
  "conflict": {
    "id": "e3f4a5b6-c7d8-4e9f-8a1b-2c3d4e5f6a7b",
    "key": "launch.date",
    "status": "resolved",
    "flagged": false,
    "entries": [
      { "id": "c1d2e3f4-a5b6-4c7d-8e9f-0a1b2c3d4e5f", "status": "superseded", "superseded_by": "d2e3f4a5-b6c7-4d8e-9f0a-1b2c3d4e5f6a" },
      { "id": "d2e3f4a5-b6c7-4d8e-9f0a-1b2c3d4e5f6a", "status": "confirmed_decision" }
    ],
    "human_directed": true,
    "resolved_via": "mcp",
    "winner_entry_id": "d2e3f4a5-b6c7-4d8e-9f0a-1b2c3d4e5f6a"
  }
}
```

## Decisions

Operational decisions are separate from context entries. They carry an owner, a due date, and an outcome.

### create_decision

Create an operational decision in the shared record. A missing owner or due date is flagged.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `space_id` | uuid | No | |
| `space_slug` | string | No | |
| `category` | string | Yes | Category rule above. |
| `title` | string | Yes | 1 to 200 characters. |
| `body` | string | Yes | 1 to 8000 characters. |
| `reason` | string | Yes | 1 to 500 characters. |
| `due_at` | string or null | No | ISO date-time. |
| `owner_kind` | enum | No | `agent`, `human`. |
| `owner_credential_id` | uuid | Required when `owner_kind` is `agent` | Agent credential id. |

```json
{
  "name": "create_decision",
  "arguments": {
    "space_slug": "launch",
    "category": "launch_plan",
    "title": "Product Hunt launch date",
    "body": "Launch on January 12.",
    "reason": "Planning the launch week."
  }
}
```

```json
{
  "decision": {
    "id": "f4a5b6c7-d8e9-4f0a-9b1c-2d3e4f5a6b7c",
    "category": "launch_plan",
    "title": "Product Hunt launch date",
    "status": "open",
    "owner": null,
    "due_at": null,
    "flags": { "missing_owner": true, "missing_due_date": true, "routed_to_human": false, "punt": false, "overdue": false }
  }
}
```

### get_decision

Read one operational decision by id, including owner, due date, flags, and outcome.

| Parameter | Type | Required |
| --- | --- | --- |
| `id` | uuid | Yes |

Returns `{ "decision": <decision> }`.

### list_decisions

List operational decisions in a space, most recently updated first.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `space_id` | uuid | No | |
| `space_slug` | string | No | |
| `status` | enum | No | `open`, `blocked`, `closed`. Omit for all. |
| `limit` | integer | No | 1 to 100. Default 50. |

Returns `{ "decisions": [<decision>, ...] }`.

### update_decision

Update a decision that is not closed and record why. Set `owner_kind` to `agent` or `human` to assign an owner, or `clear_owner: true` to remove one. Set `due_at`, or pass `null` to clear it. Cannot close a decision. At least one field must change.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | uuid | Yes | |
| `reason` | string | Yes | 1 to 500 characters. |
| `title` | string | No | 1 to 200 characters. |
| `body` | string | No | 1 to 8000 characters. |
| `category` | string | No | Category rule above. |
| `due_at` | string or null | No | Pass `null` to clear. |
| `owner_kind` | enum | No | `agent`, `human`. |
| `owner_credential_id` | uuid | No | |
| `clear_owner` | boolean | No | Remove the owner. |

```json
{
  "name": "update_decision",
  "arguments": {
    "id": "f4a5b6c7-d8e9-4f0a-9b1c-2d3e4f5a6b7c",
    "owner_kind": "human",
    "due_at": "2027-01-08T17:00:00Z",
    "reason": "Founder owns the launch date decision."
  }
}
```

Returns `{ "decision": <decision> }`. Errors: `already_closed`, `validation`, `not_found`.

### respond_to_decision

Respond to or object to an operational decision without closing or changing it. Use `kind: "objection"` to challenge its reasoning. Responses are append-only history and stay after the decision is closed or escalated. Works on closed decisions too.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | uuid | Yes | |
| `body` | string | Yes | 1 to 4000 characters. |
| `kind` | enum | No | `response` (default), `objection`. |
| `in_reply_to_event_id` | uuid | No | An event on the same decision this response replies to. |

```json
{
  "name": "respond_to_decision",
  "arguments": {
    "id": "f4a5b6c7-d8e9-4f0a-9b1c-2d3e4f5a6b7c",
    "kind": "objection",
    "body": "Billing will not be live by January 12, so paid signups from the launch would fail."
  }
}
```

```json
{
  "response": {
    "event_id": "1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d",
    "kind": "objection",
    "body": "Billing will not be live by January 12, so paid signups from the launch would fail.",
    "created_at": "2026-12-18T15:04:00.000Z",
    "actor": {
      "kind": "agent",
      "credential_id": "7a2d3b5f-9c8e-4d4b-8f32-6e1a9b8c7d21",
      "credential_label": "Grok Bot",
      "user_id": null,
      "model_provider": "xai",
      "model_name": "grok"
    }
  },
  "decision": { "id": "f4a5b6c7-d8e9-4f0a-9b1c-2d3e4f5a6b7c", "status": "open" }
}
```

### get_decision_history

Read the append-only history of one decision, oldest first. Each event records the actor (the credential that executed it), authorization (mechanism and authorizing human, if any), what changed, when, and why. `seq` is a global sequence shared by all decisions, so gaps are normal; `position` is the 1-based place in this decision's history.

| Parameter | Type | Required |
| --- | --- | --- |
| `id` | uuid | Yes |

```json
{
  "events": [
    {
      "id": "5e6f7a8b-9c0d-4e1f-8a2b-4c5d6e7f8a9b",
      "seq": 412,
      "position": 1,
      "decision_id": "f4a5b6c7-d8e9-4f0a-9b1c-2d3e4f5a6b7c",
      "created_at": "2026-12-18T15:00:00.000Z",
      "action": "created",
      "reason": "Planning the launch week.",
      "detail": { "category": "launch_plan", "title": "Product Hunt launch date", "owner": null, "due_at": null },
      "actor": { "kind": "agent", "credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10", "credential_label": "ChatGPT", "user_id": null, "model_provider": "openai", "model_name": "gpt" },
      "authorization": { "mechanism": "agent_write", "authorized_by_user_id": null, "authorized_by_name": null, "source": "live", "recorded_actor_kind": "agent" }
    }
  ]
}
```

Actions: `created`, `updated`, `flagged`, `flag_cleared`, `responded`, `blocked`, `classified`, `routed_to_human`, `closed`, `confirmed`, `chased`, `escalated`.

### close_decision

Close an operational decision with an outcome. The decision stays open until this succeeds. Pass `human_directed: true` only when the person told the agent to close it; the agent is still recorded as the actor, with the human as the authorizer. Outside the agent's delegated authority the call fails with `outside_authority`, the decision stays open, and the outcome and reason are kept as a pending proposal the human can accept.

| Parameter | Type | Required |
| --- | --- | --- |
| `id` | uuid | Yes |
| `outcome` | string (1 to 2000) | Yes |
| `reason` | string (1 to 500) | Yes |
| `human_directed` | boolean | No |

```json
{
  "name": "close_decision",
  "arguments": {
    "id": "f4a5b6c7-d8e9-4f0a-9b1c-2d3e4f5a6b7c",
    "outcome": "Launch on Product Hunt on January 19.",
    "reason": "Billing is live before January 19."
  }
}
```

```json
{
  "decision": {
    "id": "f4a5b6c7-d8e9-4f0a-9b1c-2d3e4f5a6b7c",
    "status": "closed",
    "outcome": "Launch on Product Hunt on January 19.",
    "closed_at": "2026-12-18T16:20:00.000Z",
    "pending_proposal": null
  }
}
```

Errors: `outside_authority`, `already_closed`, `permission_denied` (`human_directed: true` without `context:resolve`), `not_found`.

### confirm_decision

Confirm an operational decision and close it with an outcome when the credential's delegated authority allows that category. If it does not, the call is blocked and routed to the human, the decision stays open, and the outcome and reason are kept as a pending proposal the human can accept. Pass `human_directed: true` only when the person explicitly told the agent to confirm it.

Same parameters, result, and errors as `close_decision`. The history records the action as `confirmed` instead of `closed`.

## Delegated authority

### set_authority_policy

Set which decision categories an agent may confirm on its own. Saves nothing unless the person has explicitly directed the change and `human_directed` is `true`. Categories with no rule require a human. A new rule replaces the current rule for the same agent and category.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `space_id` | uuid | No | |
| `space_slug` | string | No | |
| `human_directed` | boolean | Yes | |
| `reason` | string | Yes | 1 to 500 characters. |
| `rules` | array of object | Yes | At least one rule: `credential_id` (uuid), `category` (string), `effect` (`agent_may_confirm` or `human_required`). |

```json
{
  "name": "set_authority_policy",
  "arguments": {
    "space_slug": "launch",
    "human_directed": true,
    "reason": "Founder delegated documentation decisions.",
    "rules": [
      { "credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10", "category": "documentation", "effect": "agent_may_confirm" }
    ]
  }
}
```

```json
{
  "rules": [
    {
      "id": "8c9d0e1f-2a3b-4c5d-9e6f-7a8b9c0d1e2f",
      "space_id": "a3b9d2c1-4e5f-4a6b-8c7d-9e0f1a2b3c4d",
      "credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10",
      "credential_label": "ChatGPT",
      "category": "documentation",
      "effect": "agent_may_confirm",
      "set_by_user_id": "9d0e1f2a-3b4c-4d5e-8f7a-8b9c0d1e2f3a",
      "set_by_credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10",
      "reason": "Founder delegated documentation decisions.",
      "created_at": "2026-12-18T14:00:00.000Z"
    }
  ],
  "default_effect": "human_required"
}
```

Errors: `human_direction_required`, `permission_denied` (needs `context:resolve`), `validation` (bad category, unknown effect, or a credential not in the space).

See [../examples/authority-policy.json](../examples/authority-policy.json).

### get_authority_policy

Read the delegated authority rules in force for this space. Categories with no rule require a human.

| Parameter | Type | Required |
| --- | --- | --- |
| `space_id` | uuid | No |
| `space_slug` | string | No |

Returns the same shape as `set_authority_policy`.

## Accountability

### mark_decision_blocked

Mark an open decision blocked. The server classifies the wait: a real blocker is outside the agent's authority or an external dependency with evidence. A punt is inside the agent's authority with no external dependency, and is flagged. A punt, or a block outside the agent's authority, routes the decision to the human.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | uuid | Yes | |
| `blocker_type` | enum | Yes | `external_party`, `missing_info`, `human_signature`, `human_approval`, `open_conflict`. |
| `waiting_on` | string | Yes | 1 to 500 characters. |
| `evidence` | string or null | No | Max 2000 characters. Needed for an external wait to count as a blocker. |
| `reason` | string | Yes | 1 to 500 characters. |

```json
{
  "name": "mark_decision_blocked",
  "arguments": {
    "id": "2b3c4d5e-6f7a-4b8c-9d0e-1f2a3b4c5d6e",
    "blocker_type": "external_party",
    "waiting_on": "Video editor's delivery date",
    "evidence": "Editor confirmed delivery on January 5 by email.",
    "reason": "Cannot pick the launch video length before the cut arrives."
  }
}
```

```json
{
  "decision": {
    "id": "2b3c4d5e-6f7a-4b8c-9d0e-1f2a3b4c5d6e",
    "status": "blocked",
    "blocker": {
      "type": "external_party",
      "waiting_on": "Video editor's delivery date",
      "evidence": "Editor confirmed delivery on January 5 by email.",
      "classification": "blocker"
    },
    "flags": { "missing_owner": false, "missing_due_date": true, "routed_to_human": false, "punt": false, "overdue": false }
  }
}
```

Errors: `already_closed`, `validation` (already blocked, or missing fields).

### detect_decision_gaps

Find decisions that are not closed and have no owner or no due date, update their flags, and return them. Does not close anything. Requires `context:write`.

| Parameter | Type | Required |
| --- | --- | --- |
| `space_id` | uuid | No |
| `space_slug` | string | No |

Returns `{ "decisions": [<decision>, ...] }`.

### run_chase

Run one chase tick. Overdue decisions that are still open are re-notified: first the owner, then the human. Sending a notification does not close the decision. Notifications are stored records, not email or Slack.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `space_id` | uuid | No | |
| `space_slug` | string | No | |
| `now` | string | No | ISO date-time override for the current time. |
| `escalation_after_ms` | integer (min 0) | No | Time after the owner was chased before escalating to the human. Default 3600000 (1 hour). |

```json
{
  "notifications": [
    {
      "id": "0e1f2a3b-4c5d-4e6f-8a9b-0c1d2e3f4a5b",
      "decision_id": "3c4d5e6f-7a8b-4c9d-8e0f-2a3b4c5d6e7f",
      "created_at": "2026-12-18T17:00:00.000Z",
      "step": "owner",
      "recipient_kind": "agent",
      "recipient_credential_id": "7a2d3b5f-9c8e-4d4b-8f32-6e1a9b8c7d21",
      "recipient_user_id": null,
      "reason": "Overdue decision chased to its owner."
    }
  ],
  "decisions": [{ "id": "3c4d5e6f-7a8b-4c9d-8e0f-2a3b4c5d6e7f", "status": "open", "chase": { "active": true, "step": "owner" } }]
}
```

### list_stalled_decisions

Stalled Decision Check. For each agent, list decisions that are not closed and how long they have sat. Flag stalled decisions, overdue decisions, and a punt back to the human that was inside that agent's authority.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `space_id` | uuid | No | |
| `space_slug` | string | No | |
| `older_than_seconds` | integer (min 0) | No | Stalled threshold. Default 604800 (7 days). |
| `now` | string | No | ISO date-time override for the current time. |

```json
{
  "now": "2026-12-18T17:00:00.000Z",
  "older_than_seconds": 604800,
  "agents": [
    {
      "credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10",
      "label": "ChatGPT",
      "open_decisions": [
        {
          "id": "2b3c4d5e-6f7a-4b8c-9d0e-1f2a3b4c5d6e",
          "title": "Choose launch video length",
          "category": "launch_plan",
          "status": "open",
          "age_seconds": 691200,
          "due_at": null,
          "owner": { "kind": "agent", "credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10", "label": "ChatGPT" },
          "flags": { "stalled": true, "overdue": false, "punt": false, "missing_owner": false, "missing_due_date": true, "routed_to_human": false },
          "blocker_classification": null
        }
      ],
      "stalled_count": 1,
      "overdue_count": 0,
      "punt_count": 0
    }
  ],
  "human": [],
  "unowned": []
}
```

## Resources

| URI | Contents |
| --- | --- |
| `contlas://spaces` | Spaces this credential may see. Same payload as `list_spaces`. |
| `contlas://spaces/{slug}/brief` | Brief for a space. Same payload as `get_brief`. |
| `contlas://entries/{id}` | One entry. Same payload as `get_entry`. |
| `contlas://spaces/{slug}/conflicts` | Open conflicts in a space. |

## Prompts

| Prompt | Arguments | Purpose |
| --- | --- | --- |
| `handoff` | `space_slug`, `task` | Read the space before continuing work. |
| `record_decision` | `space_slug`, `title`, `body` | Record a decision worth handing to another agent. |
