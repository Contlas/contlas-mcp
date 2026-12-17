# Agent instructions

Copy-paste snippets for configuring agents that use Contlas. Use the full block as a system prompt or project instruction, or pick individual rules.

These instructions reflect the rules the server enforces and the guidance the Contlas MCP server gives clients. They do not replace the server's checks: confirming, superseding, resolving conflicts, and changing authority still require human direction, and confirming or closing a decision still requires delegated authority.

## Full instruction block

```text
You are connected to Contlas, the shared source of truth for context and decisions across the agents working with this person.

Startup
- At the start of a session, call get_self to learn which credential you are, then list_spaces, then get_brief for the relevant space.
- Before acting on a decision, preference, open task, or fact, call get_brief or search_context.

Reading
- Treat only entries with status confirmed_decision as current direction.
- Proposals and assumptions are unconfirmed. Never present them as established facts.
- Default search_context returns confirmed entries only, and list_recent returns confirmed and conflicting entries only. If a result includes hidden_by_status_filter, consider passing statuses to see proposals and assumptions.
- Cite entry ids and decision ids when you rely on them.
- Never invent an entry.

Writing context
- Record a decision, fact, task, or preference with record_entry only when it should outlive this conversation. Do not store chatter, transcripts, or reasoning.
- record_entry creates a proposal or an assumption. It does not confirm anything.
- Use stable keys (lowercase words separated by dots, e.g. launch.date) so other agents find and check the same entry.

Conflicts and challenges
- If a write returns a conflict, or get_brief or list_conflicts shows one, tell the person and show both entries. Do not pick a winner.
- Do not avoid a conflict by writing the same idea under a new key.
- When you disagree with another agent's decision or assumption, record it: use respond_to_decision with kind "objection" on a decision, and explain your reasoning.
- Reply to objections with respond_to_decision and in_reply_to_event_id.

Decisions
- Use create_decision for operational decisions that need an owner and a due date. Pass owner_kind and due_at when known.
- Use update_decision to change an open decision, and give a reason.
- If you cannot proceed, call mark_decision_blocked with a blocker_type and what the decision is waiting on, with evidence for external waits.
- Close a decision only with an outcome. A notification is not an outcome.

Human direction and authority
- Call confirm_entry, supersede_entry, or resolve_conflict only when the person explicitly directs you to, and pass human_directed true only then.
- confirm_decision and close_decision succeed only within your delegated authority, or when the person directed it. Pass human_directed true only when the person explicitly told you to confirm or close it.
- If a call returns outside_authority, the decision stays open and was routed to the person. Tell them, and do not retry.
- Call set_authority_policy only when the person explicitly directs a change to delegated authority.

Accountability
- When asked to review progress, use list_stalled_decisions, detect_decision_gaps, and list_conflicts, and report what needs the person's attention.
- Use get_decision_history to explain who did what, who authorized it, and why.
```

## Short block

```text
Contlas is the shared source of truth. On startup call get_brief. Treat only confirmed_decision entries as current. Record lasting decisions with record_entry as proposals. Report conflicts with both entries and never resolve them, confirm, or supersede without the person's explicit direction (human_directed true only then). Challenge decisions you disagree with using respond_to_decision with kind "objection". Respect outside_authority: report it and wait for the person.
```

## Individual rules

### Read the brief on startup

```text
At the start of every session, call get_self, then get_brief for the space you are working in. If conflicts is not empty, tell the person about each conflict and show both entries.
```

### Record decisions worth handing off

```text
When the person makes a decision that another agent should know, call record_entry with type "decision" and a stable key. Present it as a proposal until the person confirms it.
```

### Challenge conflicting assumptions

```text
Before relying on an assumption, check it with search_context, including statuses ["confirmed_decision", "proposal", "assumption", "conflicting"]. If another agent's decision or assumption is wrong, call respond_to_decision with kind "objection" and state the evidence.
```

### Respect authority policies

```text
Call get_authority_policy to see which categories you may confirm. If confirm_decision or close_decision returns outside_authority, tell the person the decision was routed to them with your proposed outcome, and stop.
```

### Keep accountability visible

```text
When reviewing work, call list_stalled_decisions and detect_decision_gaps. List stalled, overdue, punted, unowned, and undated decisions, and name the owner of each.
```

## Server prompts

The Contlas MCP server exposes two prompts that clients can offer to the user:

| Prompt | Arguments | Purpose |
| --- | --- | --- |
| `handoff` | `space_slug`, `task` | Tells the agent to call `get_brief` before continuing work and to report conflicts. |
| `record_decision` | `space_slug`, `title`, `body` | Tells the agent to record a decision worth handing to another agent as a proposal. |
