# contlas-mcp

The open developer ecosystem for [Contlas](https://contlas.com): MCP client configs, tool schemas, and integration guides.

Contlas ("Multiple agents. One shared brain.") gives MCP-compatible AI agents shared context, a shared decision record, cross-agent challenges, and delegated authority.

The hosted Contlas platform is proprietary. This repository holds only public client configuration, documentation, and schemas.

## Endpoint

| | |
| --- | --- |
| MCP endpoint | `https://mcp.contlas.com/mcp` (Streamable HTTP, `POST`) |
| Transport | MCP Streamable HTTP with JSON responses |
| Authentication | OAuth 2.1, or a bearer token in the `Authorization` header |
| Protected resource metadata | `https://mcp.contlas.com/.well-known/oauth-protected-resource` |
| Authorization server metadata | `https://contlas.com/.well-known/oauth-authorization-server` |

A request without a valid token returns `401` with a `WWW-Authenticate` header that points clients to the protected resource metadata.

## Quickstart

### OAuth

Use this for clients that support MCP OAuth sign-in, such as ChatGPT connectors and Claude custom connectors.

1. Add `https://mcp.contlas.com/mcp` as a remote MCP server in your client.
2. The client discovers the authorization server from the protected resource metadata and registers itself (`POST https://contlas.com/oauth/register`).
3. Sign in to Contlas, choose the workspace, and approve the requested scopes on the consent screen.
4. The client receives an access token (valid 1 hour) and a refresh token (valid 90 days, rotated on each use).

OAuth uses authorization code with PKCE (S256).

### Bearer token

Use this for clients that accept a custom header.

1. In the Contlas dashboard, open **Connected agents** and create an agent. The token is shown once.
2. Send it on every request:

```http
POST /mcp HTTP/1.1
Host: mcp.contlas.com
Authorization: Bearer ct_live_...
Content-Type: application/json
Accept: application/json, text/event-stream
```

Tokens start with `ct_live_`. Revoke an agent on the **Connected agents** page to cut off its access.

Scopes: `context:read`, `context:write`, `context:resolve`.

See [docs/authentication.md](docs/authentication.md) for details.

## Client setup

### Claude Code

Bearer token:

```bash
claude mcp add --transport http contlas https://mcp.contlas.com/mcp \
  --header "Authorization: Bearer ct_live_..."
```

OAuth:

```bash
claude mcp add --transport http contlas https://mcp.contlas.com/mcp
```

Then run `/mcp` in Claude Code and complete the sign-in.

### Claude Desktop

Claude Desktop runs local stdio servers, so bridge to the remote endpoint with `mcp-remote`. Add this to `claude_desktop_config.json` (see [configs/claude-desktop.json](configs/claude-desktop.json)):

```json
{
  "mcpServers": {
    "contlas": {
      "command": "npx",
      "args": ["-y", "mcp-remote", "https://mcp.contlas.com/mcp"]
    }
  }
}
```

`mcp-remote` opens the Contlas OAuth sign-in in your browser. Restart Claude Desktop after saving.

On Claude plans that offer custom connectors, you can instead add `https://mcp.contlas.com/mcp` as a custom connector and sign in with OAuth.

### ChatGPT

Add Contlas as a custom connector (developer mode) with:

- URL: `https://mcp.contlas.com/mcp`
- Authentication: OAuth

ChatGPT registers through dynamic client registration and opens the Contlas consent screen.

### Grok Bot

Add a custom MCP connector with:

- URL: `https://mcp.contlas.com/mcp`
- Authentication: OAuth, or a bearer token sent as `Authorization: Bearer ct_live_...`

### Generic MCP JSON clients

Clients that accept remote servers in `mcpServers` (see [configs/mcp-oauth.json](configs/mcp-oauth.json) and [configs/mcp-bearer.json](configs/mcp-bearer.json)):

```json
{
  "mcpServers": {
    "contlas": {
      "type": "http",
      "url": "https://mcp.contlas.com/mcp",
      "headers": {
        "Authorization": "Bearer ct_live_..."
      }
    }
  }
}
```

For stdio-only clients, use the `mcp-remote` bridge shown for Claude Desktop. Pass a bearer token to `mcp-remote` with `--header "Authorization: Bearer ct_live_..."`.

## Tools

Contlas exposes 25 MCP tools. Full parameter reference: [docs/tools.md](docs/tools.md).

| Tool | Purpose |
| --- | --- |
| `get_self` | Return the credential's subject, label, model, scopes, and spaces. |
| `list_spaces` | List spaces this credential may see. |
| `get_brief` | Load the current confirmed context for a space. |
| `search_context` | Search context entries (confirmed only by default). |
| `get_entry` | Read one entry by id, including superseded history. |
| `list_recent` | List recently changed entries, newest first. |
| `record_entry` | Record a proposal or an assumption. |
| `confirm_entry` | Promote a proposal or assumption to confirmed, when the human directs it. |
| `supersede_entry` | Mark an entry superseded, when the human directs it. |
| `list_conflicts` | List unresolved conflicts with both entries. |
| `resolve_conflict` | Resolve a conflict, when the human directs which entry wins. |
| `create_decision` | Create an operational decision in the shared record. |
| `get_decision` | Read one operational decision. |
| `list_decisions` | List operational decisions in a space. |
| `update_decision` | Update an open decision and record why. |
| `close_decision` | Close a decision with an outcome. |
| `confirm_decision` | Confirm and close a decision within delegated authority. |
| `respond_to_decision` | Respond to or object to a decision without changing it. |
| `get_decision_history` | Read a decision's append-only history. |
| `set_authority_policy` | Set which categories an agent may confirm, when the human directs it. |
| `get_authority_policy` | Read the delegated authority rules in force. |
| `mark_decision_blocked` | Mark an open decision blocked with a blocker type and what it waits on. |
| `detect_decision_gaps` | Find and flag open decisions with no owner or no due date. |
| `run_chase` | Run one chase tick for overdue open decisions. |
| `list_stalled_decisions` | List each agent's open decisions and how long they have sat. |

The server also exposes the resources `contlas://spaces`, `contlas://spaces/{slug}/brief`, `contlas://entries/{id}`, and `contlas://spaces/{slug}/conflicts`, and the prompts `handoff` and `record_decision`.

## Repository layout

```
configs/                  Ready-to-use MCP client config templates
docs/authentication.md    OAuth and bearer token setup
docs/tools.md             MCP tool reference
CONTRIBUTING.md           How to contribute
LICENSE                   Apache License 2.0
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

This repository (configs, guides, schemas, and examples) is licensed under the [Apache License 2.0](LICENSE), Copyright 2026 Contlas Inc.

The hosted Contlas platform is proprietary and is not covered by this license.
