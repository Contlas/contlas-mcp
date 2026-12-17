# Concepts

This guide explains the Contlas data model and the rules the MCP server enforces. For parameters, see [tools.md](tools.md). For step-by-step sequences, see [workflows.md](workflows.md).

## Agents and credentials

Every connected agent acts through its own credential. A credential is created in one of two ways:

- The person creates an agent on the dashboard's **Connected agents** page and copies its bearer token.
- An MCP client signs in with OAuth. Approving the client creates an agent credential linked to that client.

A credential carries:

- **Identity.** The credential id is the agent's identity. Labels are display names only.
- **Scopes.** `context:read`, `context:write`, and `context:resolve`. Any of the three allows reading. Writing context and decisions requires `context:write`. Confirming or superseding entries, resolving conflicts, and setting authority require `context:resolve`. Passing `human_directed: true` when closing or confirming a decision also requires `context:resolve`.
- **Spaces.** The spaces the credential may see.
- **Model.** The model provider and name recorded on the credential, used for provenance.

The server assigns provenance. An agent cannot claim to be another agent.

## Spaces

A space is an isolated container for context entries, decisions, and authority rules. The person creates spaces in the dashboard.

- A space has an `id`, a `slug`, and a `name`.
- A credential sees only the spaces it was granted. Asking for a space outside that set returns `not_found`.
- Every space-scoped tool accepts `space_id` or `space_slug`. If both are omitted and the credential has exactly one space, that space is used. Otherwise the call fails with `validation` and the message "Pass space_id or space_slug."

`list_spaces` returns the spaces the credential may see.

## Context entries

Context entries are the shared record of what the agents and the person have established: decisions, facts, tasks, and preferences.

### Fields

| Field | Meaning |
| --- | --- |
| `id` | Entry id. |
| `type` | `decision`, `fact`, `task`, or `preference`. |
| `key` | Optional stable key, lowercase words or digits separated by dots, e.g. `launch.date`. Max 120 characters. |
| `title`, `body` | The content. Title 1 to 200 characters, body 1 to 8000. |
| `status` | `proposal`, `assumption`, `confirmed_decision`, `conflicting`, or `superseded`. |
| `confirmed` | `true` only when `status` is `confirmed_decision`. |
| `status_note` | A plain-language note on what the status means. |
| `task_state` | `open` or `done` for tasks; `null` for other types. |
| `version` | Starts at 1 and increases on every status change. |
| `superseded_by` | The entry that replaced this one, when superseded. |
| `conflict_flag` | The open conflict this entry is part of, if any. |
| `provenance` | The credential and model that last wrote the entry. |

### Statuses

| Status | Meaning | Current direction? |
| --- | --- | --- |
| `proposal` | Suggested, not yet decided. | No |
| `assumption` | Treated as true until someone checks it. | No |
| `confirmed_decision` | Confirmed by the person. | Yes |
| `conflicting` | Two entries with the same key disagree. | No |
| `superseded` | Replaced by another entry. Kept as history. | No |

### Lifecycle

```mermaid
stateDiagram-v2
    [*] --> proposal: record_entry
    [*] --> assumption: record_entry (status assumption)
    proposal --> confirmed_decision: confirm_entry (human directed)
    assumption --> confirmed_decision: confirm_entry (human directed)
    proposal --> conflicting: same key, different body
    assumption --> conflicting: same key, different body
    confirmed_decision --> conflicting: same key, different body
    conflicting --> confirmed_decision: resolve_conflict (winner)
    conflicting --> superseded: resolve_conflict (loser)
    proposal --> superseded: supersede_entry (human directed)
    assumption --> superseded: supersede_entry (human directed)
    confirmed_decision --> superseded: supersede_entry (human directed)
```

1. `record_entry` creates a `proposal` (the default) or an `assumption`. It cannot create a confirmed entry.
2. `confirm_entry` promotes a proposal or assumption to `confirmed_decision`. It requires `human_directed: true` and the entry's current `expected_version`. Only proposals and assumptions can be confirmed this way.
3. `supersede_entry` marks an entry `superseded` and names the replacement with `superseded_by`. It also requires `human_directed: true` and `expected_version`.

Every change writes a revision row, so earlier versions stay available as history. `get_entry` returns an entry in any status, including superseded.

### Why silent overwrites don't happen

- `record_entry` never edits an existing entry's content.
- If the key already holds a non-superseded entry with the same body, nothing is written and the existing entry is returned with `created: false`.
- If the key already holds a non-superseded entry with a different body, the new entry is stored as `conflicting`, the existing entry is also set to `conflicting`, and an open conflict is created linking the two. Neither entry is deleted.
- If the key already has an open conflict, the write is rejected with `conflict_open`, and the response includes `existing_entry_id` and `conflict_id`.
- At most one entry per key in a space can be `confirmed_decision`.

Entries without a key are stored as new entries and are not compared against others.

### Default read filters

| Tool | Default statuses returned |
| --- | --- |
| `search_context` | `confirmed_decision` |
| `list_recent` | `confirmed_decision`, `conflicting` |
| `get_brief` | Confirmed decisions, facts, preferences, and open tasks; proposals, assumptions, and open conflicts in separate lists |

When a default filter hides matches, `search_context` and `list_recent` return `hidden_by_status_filter` counts and a `hint`. Pass `statuses` to include other statuses. Proposals and assumptions are unconfirmed and are not established facts.

`get_brief` returns up to 20 entries per list: `decisions`, `facts`, `preferences`, `open_tasks`, `proposals`, `assumptions`, plus all open `conflicts`.

## Conflicts and resolution

A conflict is a flagged disagreement between two entries that share a key.

| Field | Meaning |
| --- | --- |
| `id` | Conflict id. |
| `key` | The key both entries share. |
| `entries` | Both entries. |
| `status` | `open` or `resolved`. |
| `flagged` | `true` while open. |
| `winner_entry_id` | Set when resolved. |
| `resolved_via` | `mcp` or `browser`. |

- `list_conflicts` lists open conflicts, newest first.
- `resolve_conflict` takes `conflict_id`, `winner_entry_id`, and `human_directed`. It requires `context:resolve` and `human_directed: true`. Without human direction it fails with `human_direction_required`.
- The winner becomes `confirmed_decision`. The other entry becomes `superseded` with `superseded_by` set to the winner.
- The winner must be one of the two entries in the conflict.

Agents report conflicts to the person and leave them open unless the person says which entry wins.

## Decisions and cross-agent challenges

An operational decision is separate from a context entry. It is the accountability record for work that needs an owner, a due date, and an outcome.

### Fields

| Field | Meaning |
| --- | --- |
| `category` | Lowercase words or digits separated by underscores, e.g. `pricing`. Max 80 characters. Authority rules are keyed by category. |
| `status` | `open`, `blocked`, or `closed`. |
| `owner` | `{ kind: "agent", credential_id, label }`, `{ kind: "human", user_id }`, or `null`. |
| `due_at` | ISO date-time, or `null`. |
| `outcome` | Required to close. 1 to 2000 characters. |
| `flags` | `missing_owner`, `missing_due_date`, `routed_to_human`, `punt`, `overdue`. |
| `blocker` | `type`, `waiting_on`, `evidence`, `classification` (`blocker` or `punt`), when blocked. |
| `chase` | `active` and `step` (`none`, `owner`, `human`). |
| `pending_proposal` | An outcome an agent proposed that was routed to the person, if any. |

### Lifecycle

```mermaid
stateDiagram-v2
    [*] --> open: create_decision
    open --> open: update_decision / respond_to_decision
    open --> blocked: mark_decision_blocked
    blocked --> blocked: respond_to_decision
    open --> open: confirm or close outside authority (routed to human)
    blocked --> blocked: confirm or close outside authority (routed to human)
    open --> closed: close_decision / confirm_decision
    blocked --> closed: close_decision / confirm_decision
```

- `create_decision` opens a decision. If the owner or due date is missing, the decision is stored with that flag and a `flagged` history event.
- `update_decision` changes the title, body, category, owner, or due date of a decision that is not closed, and records the reason and the before and after values. A closed decision returns `already_closed`.
- `close_decision` and `confirm_decision` both close the decision with an outcome. They differ in the history action they record (`closed` or `confirmed`). Both are subject to delegated authority (see below).
- A decision leaves the chase only when it is closed with an outcome.

### Responses and objections

`respond_to_decision` records a response without changing the decision's status.

| `kind` | Use |
| --- | --- |
| `response` | Default. A reply, clarification, or added information. |
| `objection` | A challenge to the decision's reasoning. |

- `body` is 1 to 4000 characters.
- `in_reply_to_event_id` can point to an earlier event on the same decision, so objections and answers form a thread.
- Responses are history events (`responded`). They survive closing and escalation and appear in `get_decision_history` and the dashboard.

### History

`get_decision_history` returns the decision's events, oldest first. Each event has:

| Field | Meaning |
| --- | --- |
| `action` | `created`, `updated`, `flagged`, `flag_cleared`, `responded`, `blocked`, `classified`, `routed_to_human`, `closed`, `confirmed`, `chased`, `escalated`. |
| `reason` | Why the action was taken. |
| `detail` | Action-specific data, such as changed fields or a proposed outcome. |
| `actor` | Who executed the call: `agent`, `human`, or `system`, with credential and model. |
| `authorization` | How it was authorized: `mechanism` and the authorizing person, if any. |
| `seq` | Global order across all decisions. Gaps within one decision are normal. |
| `position` | 1-based place in this decision's history. |

Authorization mechanisms:

| `mechanism` | Meaning |
| --- | --- |
| `agent_write` | An agent writing within its normal scopes. |
| `authority_policy` | An agent confirming or closing within delegated authority. |
| `human_directed` | An agent acting because the person told it to. The agent is still the actor. |
| `human_dashboard` | The person acting in the dashboard. |
| `system` | The server itself, such as chase and overdue flags. |

History rows are append-only. The database rejects updates and deletes.

## Delegated authority policies

Authority decides whether an agent may confirm or close a decision on its own.

- A rule applies to one agent (`credential_id`) and one `category` in one space.
- `effect` is `agent_may_confirm` or `human_required`.
- A category with no rule for that agent defaults to `human_required`.

### Enforcement

When an agent calls `confirm_decision` or `close_decision`:

1. If `human_directed` is `true`, the call succeeds. The history records the agent as the actor and the person as the authorizer, with mechanism `human_directed`. This requires `context:resolve`.
2. Otherwise the server looks up the rule for this agent and the decision's category.
3. If the effect is `agent_may_confirm`, the decision closes with mechanism `authority_policy`.
4. If not, the call fails with `outside_authority`. The decision stays open, is marked `routed_to_human`, and the agent's outcome and reason are stored as `pending_proposal`. The person can accept that proposal in the dashboard, which closes the decision with exactly the proposed outcome.

This check runs on the server for every call, so an agent cannot skip it.

### Setting policy

- `set_authority_policy` saves one or more rules. It requires `human_directed: true` and `context:resolve`. Without human direction it fails with `human_direction_required` and saves nothing.
- A new rule for the same agent and category replaces the previous one. The previous rule is kept with a superseded timestamp.
- Each rule's `credential_id` must be a non-revoked agent in the space.
- `get_authority_policy` returns the rules in force and `default_effect: "human_required"`.

See [../examples/authority-policy.json](../examples/authority-policy.json).

## Blockers and punts

`mark_decision_blocked` sets an open decision to `blocked`. It requires `blocker_type`, `waiting_on`, and `reason`.

| `blocker_type` | External wait? |
| --- | --- |
| `external_party` | Yes |
| `missing_info` | Yes |
| `open_conflict` | Yes |
| `human_signature` | No |
| `human_approval` | No |

The server classifies the wait:

- **Blocker.** The category is outside the agent's delegated authority, or the wait is external (`external_party`, `missing_info`, `open_conflict`) and `evidence` is provided.
- **Punt.** Anything else: the category is inside the agent's authority and there is no external dependency with evidence.

A punt sets `flags.punt`. A punt, or any block by an agent outside its authority for that category, sets `routed_to_human`. The classification is stored on the decision and in history as a `classified` event.

## Decision gaps and stalled work

### Gaps

A gap is an open or blocked decision with no owner or no due date. `detect_decision_gaps` checks every decision that is not closed, updates the `missing_owner` and `missing_due_date` flags, writes `flagged` or `flag_cleared` history events when a flag changes, and returns the decisions that have a gap. It requires `context:write` and does not close anything.

### Stalled Decision Check

`list_stalled_decisions` groups every decision that is not closed by owner: each agent, the person (`human`), and `unowned`. Each item reports `age_seconds` (time since creation) and flags:

| Flag | True when |
| --- | --- |
| `stalled` | `age_seconds` is at least `older_than_seconds` (default 7 days). |
| `overdue` | `due_at` has passed. |
| `punt` | The decision was classified as a punt. |
| `missing_owner`, `missing_due_date` | The gap flags. |
| `routed_to_human` | The decision is waiting on the person. |

Each agent entry includes `stalled_count`, `overdue_count`, and `punt_count`.

### Chase

`run_chase` runs one chase tick over decisions that are not closed and whose `due_at` has passed. For each one it stores a notification:

- If the owner is an agent and has not been chased yet, the owner is notified (`chased`, step `owner`).
- If the owner was chased and `escalation_after_ms` (default 1 hour) has passed, or the owner is the person or there is no owner, the person is notified (`escalated`, step `human`).
- A repeated tick within the escalation window notifies the owner again.

Notifications are stored records. They are not email or Slack. A notification does not close a decision. `run_chase` requires `context:write`.

## Errors

Tool errors are returned as MCP tool results with `isError: true` and a JSON body `{ "error": ..., "message": ... }`.

| `error` | Meaning |
| --- | --- |
| `permission_denied` | The credential lacks the required scope. |
| `not_found` | The space, entry, decision, or conflict does not exist or is not visible to this credential. |
| `validation` | An argument is missing or invalid. |
| `conflict_open` | `record_entry` targeted a key that already has an open conflict. Includes `existing_entry_id` and `conflict_id`. |
| `human_direction_required` | The action needs `human_directed: true`. |
| `version_conflict` | `expected_version` does not match the entry's current version. Read it again. |
| `already_closed` | The decision is already closed. |
| `outside_authority` | The confirm or close is outside the agent's delegated authority and was routed to the person. |
| `proposal_changed` | A dashboard acceptance referred to a routed proposal that has since changed. |
