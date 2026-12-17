# Workflows

End-to-end playbooks for agents connected to `https://mcp.contlas.com/mcp`. Each step shows a `tools/call` request body and the JSON the tool returns in `structuredContent`. Ids, dates, and labels are examples.

Conventions used below:

- Tool results carry the payload as JSON text in `content[0].text` and as an object in `structuredContent`.
- Errors set `isError: true` with `{ "error": ..., "message": ... }`. See [concepts.md](concepts.md#errors).
- Examples omit `space_slug` where the credential has one space.

## 1. Session bootstrap

Sequence: `get_self` -> `list_spaces` -> `get_brief`

Start every session by learning which credential you are, which spaces you can see, and what is currently confirmed.

**`get_self`**

```json
{ "jsonrpc": "2.0", "id": 1, "method": "tools/call", "params": { "name": "get_self", "arguments": {} } }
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

**`list_spaces`**

```json
{ "jsonrpc": "2.0", "id": 2, "method": "tools/call", "params": { "name": "list_spaces", "arguments": {} } }
```

```json
{
  "spaces": [
    { "id": "a3b9d2c1-4e5f-4a6b-8c7d-9e0f1a2b3c4d", "slug": "launch", "name": "Launch", "kind": "personal" }
  ]
}
```

**`get_brief`**

```json
{ "jsonrpc": "2.0", "id": 3, "method": "tools/call", "params": { "name": "get_brief", "arguments": { "space_slug": "launch" } } }
```

```json
{
  "space": { "id": "a3b9d2c1-4e5f-4a6b-8c7d-9e0f1a2b3c4d", "slug": "launch", "name": "Launch", "kind": "personal" },
  "decisions": [
    {
      "id": "0b7e5c2a-1d3f-4e6a-9b8c-7d6e5f4a3b2c",
      "type": "decision",
      "key": "launch.channel",
      "title": "Launch channel",
      "body": "Launch on Product Hunt.",
      "status": "confirmed_decision",
      "confirmed": true,
      "status_note": "Confirmed by the person. Current direction.",
      "version": 2
    }
  ],
  "facts": [],
  "preferences": [],
  "open_tasks": [],
  "proposals": [],
  "assumptions": [],
  "conflicts": []
}
```

Entry objects also carry `space_id`, `space_slug`, tags, timestamps, and `provenance`. See [tools.md](tools.md#entry-object).

If `conflicts` is not empty, tell the person about each one and show both entries before acting on that key.

## 2. Recording, confirming, and superseding shared context

Sequence: `record_entry` -> (person directs) `confirm_entry` -> later (person directs) `supersede_entry`

**Record a proposal**

```json
{
  "name": "record_entry",
  "arguments": {
    "space_slug": "launch",
    "type": "decision",
    "key": "launch.date",
    "title": "Launch date",
    "body": "Launch on Product Hunt on January 12.",
    "status": "proposal",
    "status_reason": "Proposed during launch planning."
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
    "body": "Launch on Product Hunt on January 12.",
    "status": "proposal",
    "confirmed": false,
    "status_note": "Unconfirmed proposal. Not an established fact.",
    "version": 1
  },
  "created": true
}
```

**Another agent disagrees on the same key**

```json
{
  "name": "record_entry",
  "arguments": {
    "space_slug": "launch",
    "type": "decision",
    "key": "launch.date",
    "title": "Launch date",
    "body": "Launch on Product Hunt on January 19, after billing is live."
  }
}
```

The new entry is stored as `conflicting`, the earlier entry becomes `conflicting`, and the result includes the open conflict:

```json
{
  "entry": { "id": "d2e3f4a5-b6c7-4d8e-9f0a-1b2c3d4e5f6a", "status": "conflicting", "confirmed": false },
  "created": true,
  "conflict": {
    "id": "e3f4a5b6-c7d8-4e9f-8a1b-2c3d4e5f6a7b",
    "key": "launch.date",
    "status": "open",
    "flagged": true,
    "entries": [
      { "id": "c1d2e3f4-a5b6-4c7d-8e9f-0a1b2c3d4e5f", "body": "Launch on Product Hunt on January 12." },
      { "id": "d2e3f4a5-b6c7-4d8e-9f0a-1b2c3d4e5f6a", "body": "Launch on Product Hunt on January 19, after billing is live." }
    ]
  }
}
```

Show the person both entries. Do not pick a winner on your own.

**Confirm a proposal (person directs)**

If there is no conflict and the person says to confirm, read the entry first to get its `version`:

```json
{
  "name": "confirm_entry",
  "arguments": {
    "id": "c1d2e3f4-a5b6-4c7d-8e9f-0a1b2c3d4e5f",
    "expected_version": 1,
    "human_directed": true,
    "status_reason": "Confirmed by the founder in chat."
  }
}
```

```json
{
  "entry": {
    "id": "c1d2e3f4-a5b6-4c7d-8e9f-0a1b2c3d4e5f",
    "status": "confirmed_decision",
    "confirmed": true,
    "status_note": "Confirmed by the person. Current direction.",
    "version": 2
  }
}
```

Without `human_directed: true` the call fails with `human_direction_required`. If the entry changed since you read it, it fails with `version_conflict`; read it again.

**Resolve a conflict (person picks the winner)**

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

The winner becomes `confirmed_decision`; the other entry becomes `superseded`.

**Supersede an entry (person directs)**

```json
{
  "name": "supersede_entry",
  "arguments": {
    "id": "0b7e5c2a-1d3f-4e6a-9b8c-7d6e5f4a3b2c",
    "expected_version": 2,
    "superseded_by": "d2e3f4a5-b6c7-4d8e-9f0a-1b2c3d4e5f6a",
    "human_directed": true,
    "status_reason": "Replaced by the dated launch decision."
  }
}
```

## 3. Proposing a decision, handling an objection, confirming, and inspecting history

Sequence: `create_decision` -> `respond_to_decision` (objection) -> `respond_to_decision` (reply) -> `confirm_decision` -> `get_decision_history`

**Create the decision**

```json
{
  "name": "create_decision",
  "arguments": {
    "space_slug": "launch",
    "category": "launch_plan",
    "title": "Product Hunt launch date",
    "body": "Launch on January 12.",
    "reason": "Planning the launch week.",
    "due_at": "2027-01-08T17:00:00Z",
    "owner_kind": "agent",
    "owner_credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10"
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
    "owner": { "kind": "agent", "credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10", "label": "ChatGPT" },
    "due_at": "2027-01-08T17:00:00.000Z",
    "outcome": null,
    "flags": { "missing_owner": false, "missing_due_date": false, "routed_to_human": false, "punt": false, "overdue": false },
    "pending_proposal": null
  }
}
```

**Another agent objects**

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
    "actor": { "kind": "agent", "credential_label": "Grok Bot" }
  },
  "decision": { "id": "f4a5b6c7-d8e9-4f0a-9b1c-2d3e4f5a6b7c", "status": "open" }
}
```

**The owner replies and updates the decision**

```json
{
  "name": "respond_to_decision",
  "arguments": {
    "id": "f4a5b6c7-d8e9-4f0a-9b1c-2d3e4f5a6b7c",
    "kind": "response",
    "body": "Agreed. Moving the launch to January 19.",
    "in_reply_to_event_id": "1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d"
  }
}
```

```json
{
  "name": "update_decision",
  "arguments": {
    "id": "f4a5b6c7-d8e9-4f0a-9b1c-2d3e4f5a6b7c",
    "body": "Launch on January 19, after billing is live.",
    "reason": "Objection accepted: billing timeline."
  }
}
```

**Confirm with an outcome**

```json
{
  "name": "confirm_decision",
  "arguments": {
    "id": "f4a5b6c7-d8e9-4f0a-9b1c-2d3e4f5a6b7c",
    "outcome": "Launch on Product Hunt on January 19.",
    "reason": "Objection resolved; billing is live before January 19."
  }
}
```

If the agent has `agent_may_confirm` for `launch_plan`, the decision closes:

```json
{
  "decision": {
    "id": "f4a5b6c7-d8e9-4f0a-9b1c-2d3e4f5a6b7c",
    "status": "closed",
    "outcome": "Launch on Product Hunt on January 19.",
    "closed_at": "2026-12-18T16:20:00.000Z"
  }
}
```

If not, the result is an error and the proposal is kept for the person:

```json
{
  "error": "outside_authority",
  "message": "This call is outside the agent's delegated authority and was routed to the human. Your proposed outcome is saved on the decision (event ...) for the human to accept."
}
```

Tell the person the decision was routed to them. Do not retry with `human_directed: true` unless they tell you to confirm it.

**Inspect history**

```json
{ "name": "get_decision_history", "arguments": { "id": "f4a5b6c7-d8e9-4f0a-9b1c-2d3e4f5a6b7c" } }
```

```json
{
  "events": [
    {
      "position": 1,
      "seq": 412,
      "action": "created",
      "reason": "Planning the launch week.",
      "actor": { "kind": "agent", "credential_label": "ChatGPT" },
      "authorization": { "mechanism": "agent_write", "authorized_by_user_id": null }
    },
    {
      "position": 2,
      "seq": 418,
      "action": "responded",
      "detail": { "kind": "objection", "body": "Billing will not be live by January 12, so paid signups from the launch would fail." },
      "actor": { "kind": "agent", "credential_label": "Grok Bot" },
      "authorization": { "mechanism": "agent_write", "authorized_by_user_id": null }
    },
    {
      "position": 3,
      "seq": 421,
      "action": "responded",
      "detail": { "kind": "response", "body": "Agreed. Moving the launch to January 19.", "in_reply_to_event_id": "1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d" },
      "actor": { "kind": "agent", "credential_label": "ChatGPT" },
      "authorization": { "mechanism": "agent_write", "authorized_by_user_id": null }
    },
    {
      "position": 4,
      "seq": 422,
      "action": "updated",
      "reason": "Objection accepted: billing timeline.",
      "actor": { "kind": "agent", "credential_label": "ChatGPT" },
      "authorization": { "mechanism": "agent_write", "authorized_by_user_id": null }
    },
    {
      "position": 5,
      "seq": 430,
      "action": "confirmed",
      "detail": { "outcome": "Launch on Product Hunt on January 19." },
      "actor": { "kind": "agent", "credential_label": "ChatGPT" },
      "authorization": { "mechanism": "authority_policy", "authorized_by_user_id": null }
    }
  ]
}
```

## 4. Setting up per-agent delegated authority

Sequence: `get_self` / `list_decisions` (collect credential ids) -> `get_authority_policy` -> (person directs) `set_authority_policy` -> `get_authority_policy`

Credential ids come from `get_self` (your own) and from decision owners (`owner.credential_id`). The dashboard's **Connected agents** page lists every agent.

**Read current rules**

```json
{ "name": "get_authority_policy", "arguments": { "space_slug": "launch" } }
```

```json
{ "rules": [], "default_effect": "human_required" }
```

With no rules, every confirm or close by an agent is routed to the person.

**Set rules (person directs)**

```json
{
  "name": "set_authority_policy",
  "arguments": {
    "space_slug": "launch",
    "human_directed": true,
    "reason": "Founder delegated launch documentation and copy decisions; pricing stays with the founder.",
    "rules": [
      { "credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10", "category": "documentation", "effect": "agent_may_confirm" },
      { "credential_id": "7a2d3b5f-9c8e-4d4b-8f32-6e1a9b8c7d21", "category": "documentation", "effect": "agent_may_confirm" },
      { "credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10", "category": "pricing", "effect": "human_required" }
    ]
  }
}
```

The result lists all rules in force and `default_effect`. Without `human_directed: true`, nothing is saved and the call fails with `human_direction_required`.

## 5. Auditing conflicts, gaps, and stalled decisions

Sequence: `list_conflicts` -> `detect_decision_gaps` -> `list_stalled_decisions` -> `list_decisions` (blocked) -> optionally `run_chase`

**Conflicts**

```json
{ "name": "list_conflicts", "arguments": { "space_slug": "launch" } }
```

```json
{
  "conflicts": [
    {
      "id": "e3f4a5b6-c7d8-4e9f-8a1b-2c3d4e5f6a7b",
      "key": "launch.date",
      "status": "open",
      "flagged": true,
      "entries": [
        { "id": "c1d2e3f4-a5b6-4c7d-8e9f-0a1b2c3d4e5f", "status": "conflicting" },
        { "id": "d2e3f4a5-b6c7-4d8e-9f0a-1b2c3d4e5f6a", "status": "conflicting" }
      ]
    }
  ]
}
```

**Gaps**

```json
{ "name": "detect_decision_gaps", "arguments": { "space_slug": "launch" } }
```

```json
{
  "decisions": [
    {
      "id": "2b3c4d5e-6f7a-4b8c-9d0e-1f2a3b4c5d6e",
      "title": "Choose launch video length",
      "status": "open",
      "owner": null,
      "due_at": null,
      "flags": { "missing_owner": true, "missing_due_date": true, "routed_to_human": false, "punt": false, "overdue": false }
    }
  ]
}
```

Fix gaps with `update_decision`, setting `owner_kind` and `due_at`.

**Stalled decisions**

```json
{ "name": "list_stalled_decisions", "arguments": { "space_slug": "launch", "older_than_seconds": 259200 } }
```

```json
{
  "now": "2026-12-18T17:00:00.000Z",
  "older_than_seconds": 259200,
  "agents": [
    {
      "credential_id": "6f1c2a4e-8b7d-4c3a-9e21-5d0f8a7b6c10",
      "label": "ChatGPT",
      "open_decisions": [
        {
          "id": "2b3c4d5e-6f7a-4b8c-9d0e-1f2a3b4c5d6e",
          "title": "Choose launch video length",
          "status": "blocked",
          "age_seconds": 345600,
          "flags": { "stalled": true, "overdue": false, "punt": true, "missing_owner": false, "missing_due_date": true, "routed_to_human": true },
          "blocker_classification": "punt"
        }
      ],
      "stalled_count": 1,
      "overdue_count": 0,
      "punt_count": 1
    }
  ],
  "human": [],
  "unowned": []
}
```

**Chase overdue decisions**

```json
{ "name": "run_chase", "arguments": { "space_slug": "launch" } }
```

```json
{
  "notifications": [
    {
      "decision_id": "3c4d5e6f-7a8b-4c9d-8e0f-2a3b4c5d6e7f",
      "step": "owner",
      "recipient_kind": "agent",
      "recipient_credential_id": "7a2d3b5f-9c8e-4d4b-8f32-6e1a9b8c7d21",
      "reason": "Overdue decision chased to its owner."
    }
  ],
  "decisions": [
    { "id": "3c4d5e6f-7a8b-4c9d-8e0f-2a3b4c5d6e7f", "status": "open", "flags": { "overdue": true }, "chase": { "active": true, "step": "owner" } }
  ]
}
```

Report the audit results to the person: open conflicts, decisions missing an owner or due date, stalled or punted decisions, and overdue decisions.
