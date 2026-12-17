# MCP tool reference

Endpoint: `https://mcp.contlas.com/mcp`. All tools return JSON.

Every space-scoped tool accepts an optional space reference. If you omit both, the credential's default space is used.

| Parameter | Type | Description |
| --- | --- | --- |
| `space_id` | uuid | Space id. |
| `space_slug` | string | Space slug. |

Shared value formats:

- Context entry `key`: lowercase words or digits separated by dots, e.g. `contlas.pricing.launch`. Pattern `^[a-z0-9]+(\.[a-z0-9]+)*$`, max 120.
- Decision `category`: lowercase words or digits separated by underscores, e.g. `go_no_go` or `pricing`. Pattern `^[a-z0-9]+(_[a-z0-9]+)*$`, max 80.
- Context entry statuses: `confirmed_decision`, `proposal`, `assumption`, `conflicting`, `superseded`.
- Context entry types: `decision`, `fact`, `task`, `preference`.

`human_directed` means the person in the conversation explicitly told the agent to take that action. Pass `true` only then.

## Identity and spaces

### get_self

Return the subject, label, model, scopes, and spaces on this MCP credential. Does not return a secret.

No parameters.

### list_spaces

List spaces this credential may see.

No parameters.

## Context

### get_brief

Load the current confirmed context for a space. Proposals and assumptions are in separate labeled lists and are not the current direction. Conflicts include both entries. Superseded entries are omitted.

| Parameter | Type | Required |
| --- | --- | --- |
| `space_id` | uuid | No |
| `space_slug` | string | No |

### search_context

Search context entries. The default status filter is `["confirmed_decision"]`, so proposals, assumptions, conflicting, and superseded entries are not returned unless you pass `statuses`. When the default filter hides matches, the result includes `hidden_by_status_filter` counts and a `hint`. Every entry carries `confirmed` and `status_note`.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `space_id` | uuid | No | |
| `space_slug` | string | No | |
| `query` | string | No | Max 500 characters. |
| `types` | array of enum | No | `decision`, `fact`, `task`, `preference`. |
| `tags` | array of string | No | |
| `statuses` | array of enum | No | Statuses to include. Add `proposal` and `assumption` to see unconfirmed entries. |
| `limit` | integer | No | 1 to 50. |

```json
{
  "name": "search_context",
  "arguments": { "query": "launch date", "statuses": ["confirmed_decision", "proposal"] }
}
```

### get_entry

Read one entry by id, including superseded history.

| Parameter | Type | Required |
| --- | --- | --- |
| `id` | uuid | Yes |

### list_recent

List recently changed entries, newest first. The default status filter is `["confirmed_decision", "conflicting"]`. When the default hides entries, the result includes `hidden_by_status_filter` counts and a `hint`.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `space_id` | uuid | No | |
| `space_slug` | string | No | |
| `statuses` | array of enum | No | Statuses to include. |
| `since` | datetime string | No | Only entries changed after this time. |
| `limit` | integer | No | 1 to 50. |

### record_entry

Record a proposal or an assumption. Cannot confirm a decision. If the key already has a different body, both entries are kept and a conflict is flagged. New entries are unconfirmed and excluded from default `search_context` and `list_recent` results.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `space_id` | uuid | No | |
| `space_slug` | string | No | |
| `type` | enum | Yes | `decision`, `fact`, `task`, `preference`. |
| `key` | string | No | Dot-separated lowercase key. |
| `title` | string | Yes | 1 to 200 characters. |
| `body` | string | Yes | 1 to 8000 characters. |
| `tags` | array of string | No | Up to 10 tags, each 1 to 40 characters. |
| `task_state` | enum | No | `open`, `done`. |
| `status` | enum | No | `proposal`, `assumption`. |
| `status_reason` | string | No | Max 500 characters. |

```json
{
  "name": "record_entry",
  "arguments": {
    "type": "decision",
    "key": "contlas.launch.date",
    "title": "Product Hunt launch date",
    "body": "Launch on Product Hunt once billing is live.",
    "status": "proposal"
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

### supersede_entry

Mark an entry superseded only when the person has explicitly directed the agent to. Name the entry that replaces it and the reason. Superseded entries are history and are not returned as current.

| Parameter | Type | Required |
| --- | --- | --- |
| `id` | uuid | Yes |
| `expected_version` | integer (min 1) | Yes |
| `superseded_by` | uuid | Yes |
| `human_directed` | boolean | Yes |
| `status_reason` | string (1 to 500) | Yes |

## Conflicts

### list_conflicts

List unresolved conflicts. Each one is flagged and contains both entries.

| Parameter | Type | Required |
| --- | --- | --- |
| `space_id` | uuid | No |
| `space_slug` | string | No |
| `limit` | integer (1 to 50) | No |

### resolve_conflict

Resolve a flagged conflict only when the person has explicitly directed the agent to and has said which entry wins.

| Parameter | Type | Required |
| --- | --- | --- |
| `conflict_id` | uuid | Yes |
| `winner_entry_id` | uuid | Yes |
| `human_directed` | boolean | Yes |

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
| `due_at` | string or null | No | Due date. |
| `owner_kind` | enum | No | `agent`, `human`. |
| `owner_credential_id` | uuid | No | Agent credential id when `owner_kind` is `agent`. |

### get_decision

Read one operational decision by id, including owner, due date, flags, and outcome.

| Parameter | Type | Required |
| --- | --- | --- |
| `id` | uuid | Yes |

### list_decisions

List operational decisions in a space.

| Parameter | Type | Required |
| --- | --- | --- |
| `space_id` | uuid | No |
| `space_slug` | string | No |
| `status` | enum | No | `open`, `blocked`, `closed`. |
| `limit` | integer (1 to 100) | No |

### update_decision

Update an open operational decision and record why. Cannot close a decision.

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

### respond_to_decision

Respond to or object to an operational decision without closing or changing it. Use `kind: "objection"` to challenge its reasoning. Responses are append-only history and stay after the decision is closed or escalated.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | uuid | Yes | |
| `body` | string | Yes | 1 to 4000 characters. |
| `kind` | enum | No | `response`, `objection`. |
| `in_reply_to_event_id` | uuid | No | Event this response replies to. |

```json
{
  "name": "respond_to_decision",
  "arguments": {
    "id": "00000000-0000-0000-0000-000000000000",
    "kind": "objection",
    "body": "The due date is before the dependency it waits on."
  }
}
```

### get_decision_history

Read the append-only history of one decision, oldest first. Each event records the actor (the credential that executed it), authorization (mechanism and authorizing human, if any), what changed, when, and why. `seq` is a global sequence shared by all decisions, so gaps are normal; `position` is the 1-based place in this decision's history.

| Parameter | Type | Required |
| --- | --- | --- |
| `id` | uuid | Yes |

### close_decision

Close an operational decision with an outcome. The decision stays open until this succeeds. Pass `human_directed: true` only when the person told the agent to close it; the agent is still recorded as the actor, with the human as the authorizer. Outside the agent's delegated authority the call fails with `outside_authority`, the decision stays open, and the outcome and reason are kept as a pending proposal the human can accept.

| Parameter | Type | Required |
| --- | --- | --- |
| `id` | uuid | Yes |
| `outcome` | string (1 to 2000) | Yes |
| `reason` | string (1 to 500) | Yes |
| `human_directed` | boolean | No |

### confirm_decision

Confirm an operational decision and close it with an outcome when the credential's delegated authority allows that category. If it does not, the call is blocked and routed to the human, the decision stays open, and the outcome and reason are kept as a pending proposal the human can accept.

| Parameter | Type | Required |
| --- | --- | --- |
| `id` | uuid | Yes |
| `outcome` | string (1 to 2000) | Yes |
| `reason` | string (1 to 500) | Yes |
| `human_directed` | boolean | No |

## Delegated authority

### set_authority_policy

Set which decision categories an agent may confirm on its own. Saves nothing unless the person has explicitly directed the change and `human_directed` is `true`. Categories with no rule require a human.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `space_id` | uuid | No | |
| `space_slug` | string | No | |
| `human_directed` | boolean | Yes | |
| `reason` | string | Yes | 1 to 500 characters. |
| `rules` | array of object | Yes | At least one rule: `credential_id` (uuid), `category` (string), `effect` (`agent_may_confirm` or `human_required`). |

### get_authority_policy

Read the delegated authority rules in force for this space. Categories with no rule require a human.

| Parameter | Type | Required |
| --- | --- | --- |
| `space_id` | uuid | No |
| `space_slug` | string | No |

## Accountability

### mark_decision_blocked

Mark an open decision blocked. The server classifies the wait: a real blocker is outside the agent's authority or an external dependency with evidence. A punt is inside the agent's authority with no external dependency, and is flagged.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `id` | uuid | Yes | |
| `blocker_type` | enum | Yes | `external_party`, `missing_info`, `human_signature`, `human_approval`, `open_conflict`. |
| `waiting_on` | string | Yes | 1 to 500 characters. |
| `evidence` | string or null | No | Max 2000 characters. Required for external waits. |
| `reason` | string | Yes | 1 to 500 characters. |

### detect_decision_gaps

Find open decisions with no owner or no due date and flag them. Does not close anything.

| Parameter | Type | Required |
| --- | --- | --- |
| `space_id` | uuid | No |
| `space_slug` | string | No |

### run_chase

Run one chase tick. Overdue decisions that are still open are re-notified: first the owner, then the human. A notification does not close the decision.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `space_id` | uuid | No | |
| `space_slug` | string | No | |
| `now` | string | No | Override the current time. |
| `escalation_after_ms` | integer (min 0) | No | Delay before escalating to the human. |

### list_stalled_decisions

Stalled Decision Check. For each agent, list open decisions and how long they have sat. Flags stalled decisions, overdue decisions, and a punt back to the human that was inside that agent's authority.

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `space_id` | uuid | No | |
| `space_slug` | string | No | |
| `older_than_seconds` | integer (min 0) | No | Stalled threshold. |
| `now` | string | No | Override the current time. |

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
