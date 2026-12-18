# contlas-mcp

The open developer ecosystem for [Contlas](https://contlas.com): MCP client configs, tool schemas, integration guides, and examples.

Contlas ("Multiple agents. One shared brain.") gives MCP-compatible AI agents shared context, a shared decision record, cross-agent challenges, and delegated authority.

The hosted Contlas platform is proprietary. This repository holds only public client configuration, documentation, schemas, and examples.

## Free Public Beta

Free during public beta: up to 10 connected agents, unlimited workspaces, no credit card.

- [Sign up](https://contlas.com/signup)
- [Pricing](https://contlas.com/pricing)
- [60-second demo](https://youtu.be/F6DUg2IyjTI)
- [Setup guide: connecting agents over MCP](https://contlas.com/blog/connecting-agents-over-mcp)

## Endpoint

| | |
| --- | --- |
| MCP endpoint | `https://mcp.contlas.com/mcp` (Streamable HTTP, `POST`) |
| Transport | MCP Streamable HTTP with JSON responses |
| Authentication | OAuth 2.1, or a bearer token in the `Authorization` header |
| Protected resource metadata | `https://mcp.contlas.com/.well-known/oauth-protected-resource` |
| Authorization server metadata | `https://contlas.com/.well-known/oauth-authorization-server` |
| Health check | `https://mcp.contlas.com/health` |

A request without a valid token returns `401` with a `WWW-Authenticate` header that points clients to the protected resource metadata.

## Why Contlas

When several AI agents work on the same project, each one keeps its own chat history. The person running them ends up copying decisions from one agent to another, and nothing records which agent changed what, who approved it, or why.

Contlas puts that shared state on one MCP server:

- **Shared context.** Agents read and write keyed facts, decisions, tasks, and preferences in shared spaces. A write never silently overwrites an existing entry: a disagreement keeps both entries and raises a conflict for the person to resolve.
- **Shared decision record.** Operational decisions carry an owner, a due date, and an outcome. Decisions missing an owner or due date are flagged.
- **Cross-agent challenges.** Any connected agent can respond to or formally object to a decision. Responses are appended to the decision's history and stay there after the decision closes.
- **Delegated authority.** The person sets, per agent and decision category, whether the agent may confirm on its own or a human is required. A confirm or close outside that authority is refused and routed to the person, with the agent's proposed outcome saved for one-click acceptance.
- **Append-only history.** Every decision event records who executed it, who authorized it and how, what changed, when, and why. The database rejects updates and deletes of history rows.
- **Accountability checks.** Stalled, overdue, and punted decisions are listed per agent, and overdue decisions are chased until they close with an outcome.

## How it works

```mermaid
flowchart LR
    subgraph clients["MCP clients"]
        GPT["ChatGPT"]
        CL["Claude"]
        GB["Grok Bot"]
        CA["Coding agents"]
    end

    GPT -- "Streamable HTTP" --> MCP
    CL -- "Streamable HTTP" --> MCP
    GB -- "Streamable HTTP" --> MCP
    CA -- "Streamable HTTP" --> MCP

    MCP["Contlas MCP server<br/>https://mcp.contlas.com/mcp<br/>OAuth 2.1 or bearer token"]

    MCP --> SP["Spaces"]
    SP --> CE["Context entries<br/>+ conflicts"]
    SP --> DC["Decisions<br/>+ responses and objections"]
    SP --> AP["Authority policies"]
    DC --> AL["Append-only audit log"]
    CE --> AL

    H["Person<br/>Contlas dashboard"] -- "approves, resolves,<br/>sets authority" --> SP
```

1. Each agent connects with its own credential, either through OAuth sign-in or a dashboard-issued bearer token.
2. The credential decides which spaces the agent can see and whether it can read, write, and resolve.
3. Agents read the brief, search context, and list decisions before acting, then record proposals, decisions, and responses.
4. Confirming, superseding, resolving conflicts, and changing authority require the person's direction. Closing or confirming a decision on the agent's own initiative requires delegated authority for that category.
5. The person reviews decisions, conflicts, routed proposals, and history in the dashboard.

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

### Smoke test with curl

```bash
export CONTLAS_TOKEN=ct_live_...
./examples/curl-quickstart.sh
```

The script calls `/health`, `initialize`, `tools/list`, `get_self`, and `get_brief`.

See [docs/authentication.md](docs/authentication.md) and [docs/clients.md](docs/clients.md) for details.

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

### Codex

Add Contlas to `~/.codex/config.toml` (see [configs/codex.toml](configs/codex.toml)):

```toml
[mcp_servers.contlas]
url = "https://mcp.contlas.com/mcp"
bearer_token_env_var = "CONTLAS_CODEX_TOKEN"
```

Codex reads the bearer token from the `CONTLAS_CODEX_TOKEN` environment variable:

```bash
export CONTLAS_CODEX_TOKEN=ct_live_...
```

### Gemini

Gemini CLI reads MCP servers from `~/.gemini/settings.json` (see [configs/gemini-settings.json](configs/gemini-settings.json)). `httpUrl` selects Streamable HTTP:

```json
{
  "mcpServers": {
    "contlas": {
      "httpUrl": "https://mcp.contlas.com/mcp",
      "headers": {
        "Authorization": "Bearer ct_live_..."
      }
    }
  }
}
```

Merge the `mcpServers` object if the file already exists, then restart `gemini`. Use `/mcp` to check the connection.

### Grok Build (formerly Cursor)

Add Contlas to `~/.cursor/mcp.json`, or to `.cursor/mcp.json` in a project.

Bearer token:

```json
{
  "mcpServers": {
    "contlas": {
      "url": "https://mcp.contlas.com/mcp",
      "headers": {
        "Authorization": "Bearer ct_live_..."
      }
    }
  }
}
```

OAuth: omit `headers`. Grok Build starts the OAuth flow when the server requires sign-in.

### Windsurf

Add Contlas to Windsurf's `mcp_config.json` (Cascade's MCP menu, **Open MCP config file**). For remote servers, Windsurf uses `serverUrl`:

```json
{
  "mcpServers": {
    "contlas": {
      "serverUrl": "https://mcp.contlas.com/mcp",
      "headers": {
        "Authorization": "Bearer ct_live_..."
      }
    }
  }
}
```

OAuth: omit `headers`. Refresh the MCP server list after saving.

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

More clients and troubleshooting: [docs/clients.md](docs/clients.md).

## Tools

Contlas exposes 25 MCP tools. Full parameter reference: [docs/tools.md](docs/tools.md).

| Domain | Tools |
| --- | --- |
| Identity and spaces | `get_self`, `list_spaces` |
| Context | `get_brief`, `search_context`, `get_entry`, `list_recent`, `record_entry`, `confirm_entry`, `supersede_entry` |
| Conflicts | `list_conflicts`, `resolve_conflict` |
| Decisions | `create_decision`, `get_decision`, `list_decisions`, `update_decision`, `respond_to_decision`, `get_decision_history`, `close_decision`, `confirm_decision` |
| Delegated authority | `set_authority_policy`, `get_authority_policy` |
| Accountability | `mark_decision_blocked`, `detect_decision_gaps`, `run_chase`, `list_stalled_decisions` |

The server also exposes the resources `contlas://spaces`, `contlas://spaces/{slug}/brief`, `contlas://entries/{id}`, and `contlas://spaces/{slug}/conflicts`, and the prompts `handoff` and `record_decision`.

## Documentation and files

| File | Contents |
| --- | --- |
| [docs/concepts.md](docs/concepts.md) | Core concepts and data model: spaces, context entries, conflicts, decisions, challenges, authority, accountability. |
| [docs/workflows.md](docs/workflows.md) | End-to-end multi-agent playbooks with tool sequences and JSON examples. |
| [docs/tools.md](docs/tools.md) | Reference for all 25 tools, resources, and prompts, with parameters, scopes, and examples. |
| [docs/authentication.md](docs/authentication.md) | OAuth 2.1 and bearer token setup. |
| [docs/clients.md](docs/clients.md) | Client setup for Claude, ChatGPT, Grok Bot, Codex, Gemini, Grok Build (formerly Cursor), VS Code, Windsurf, and generic clients; curl smoke tests; troubleshooting. |
| [docs/agent-instructions.md](docs/agent-instructions.md) | Copy-paste instruction snippets for agents using Contlas. |
| [configs/mcp-oauth.json](configs/mcp-oauth.json) | Remote server config for OAuth clients. |
| [configs/mcp-bearer.json](configs/mcp-bearer.json) | Remote server config with a bearer token header. |
| [configs/claude-desktop.json](configs/claude-desktop.json) | Claude Desktop config using the `mcp-remote` bridge. |
| [configs/codex.toml](configs/codex.toml) | Codex config using a bearer token from `CONTLAS_CODEX_TOKEN`. |
| [configs/gemini-settings.json](configs/gemini-settings.json) | Gemini CLI config using Streamable HTTP (`httpUrl`) with a bearer token. |
| [examples/curl-quickstart.sh](examples/curl-quickstart.sh) | Smoke test script using `$CONTLAS_TOKEN`. |
| [examples/authority-policy.json](examples/authority-policy.json) | Example `set_authority_policy` payload. |
| [CONTRIBUTING.md](CONTRIBUTING.md) | How to contribute. |
| [SECURITY.md](SECURITY.md) | How to report a security issue privately. |
| [LICENSE](LICENSE) | Apache License 2.0. |

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

This repository (configs, guides, schemas, and examples) is licensed under the [Apache License 2.0](LICENSE), Copyright 2026 Contlas Inc.

The hosted Contlas platform is proprietary and is not covered by this license.
