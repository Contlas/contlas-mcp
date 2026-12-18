# Client setup

How to connect MCP clients to `https://mcp.contlas.com/mcp`, how to smoke test the connection, and how to fix common errors.

Authentication details: [authentication.md](authentication.md).

## Before you start

- Choose an authentication method. Clients that support MCP OAuth sign-in can use OAuth. Clients that can send custom headers can use a bearer token from the dashboard's **Connected agents** page.
- Give each agent its own credential. Provenance and history are recorded per credential, so sharing one token across agents makes their actions indistinguishable.
- Store bearer tokens in an environment variable or secret store, not in committed config files.

## Claude Code

Bearer token:

```bash
claude mcp add --transport http contlas https://mcp.contlas.com/mcp \
  --header "Authorization: Bearer $CONTLAS_TOKEN"
```

OAuth:

```bash
claude mcp add --transport http contlas https://mcp.contlas.com/mcp
```

Run `/mcp` inside Claude Code to check the connection or complete OAuth sign-in. `claude mcp list` shows configured servers.

## Claude Desktop

### mcp-remote bridge

Claude Desktop's config file launches local stdio servers. `mcp-remote` bridges a local stdio server to the remote Contlas endpoint.

OAuth (see [../configs/claude-desktop.json](../configs/claude-desktop.json)):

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

Bearer token:

```json
{
  "mcpServers": {
    "contlas": {
      "command": "npx",
      "args": [
        "-y",
        "mcp-remote",
        "https://mcp.contlas.com/mcp",
        "--header",
        "Authorization: Bearer ${CONTLAS_TOKEN}"
      ],
      "env": {
        "CONTLAS_TOKEN": "ct_live_..."
      }
    }
  }
}
```

Config file location:

| OS | Path |
| --- | --- |
| macOS | `~/Library/Application Support/Claude/claude_desktop_config.json` |
| Windows | `%APPDATA%\Claude\claude_desktop_config.json` |

The bridge needs Node.js for `npx`. Restart Claude Desktop after editing the file. With OAuth, `mcp-remote` opens the Contlas consent screen in your browser on first connection.

### Custom connectors

On Claude plans that support custom connectors, add a connector with URL `https://mcp.contlas.com/mcp` and sign in with OAuth. No local bridge is needed.

## ChatGPT

Add Contlas as a custom connector (developer mode):

- URL: `https://mcp.contlas.com/mcp`
- Authentication: OAuth

ChatGPT discovers the authorization server, registers through dynamic client registration, and opens the Contlas consent screen. Pick the workspace and approve the scopes.

## Grok Bot

Add a custom MCP connector:

- URL: `https://mcp.contlas.com/mcp`
- Authentication: OAuth, or a bearer token sent as `Authorization: Bearer ct_live_...`

## Codex

Add Contlas to `~/.codex/config.toml` (see [../configs/codex.toml](../configs/codex.toml)):

```toml
[mcp_servers.contlas]
url = "https://mcp.contlas.com/mcp"
bearer_token_env_var = "CONTLAS_CODEX_TOKEN"
```

`bearer_token_env_var` names the environment variable that holds the token, so the token itself is not written into the config:

```bash
export CONTLAS_CODEX_TOKEN=ct_live_...
codex
```

Run `/mcp` inside Codex to check the connection.

## Gemini

Gemini CLI reads MCP servers from `~/.gemini/settings.json`, or from `.gemini/settings.json` in a project (see [../configs/gemini-settings.json](../configs/gemini-settings.json)). `httpUrl` selects Streamable HTTP; `url` would select SSE.

Bearer token:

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

Merge the `mcpServers` object if the file already exists. Restart `gemini`, then run `/mcp` to check the connection.

## Grok Build (formerly Cursor)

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

To keep the token out of the file, use `"Authorization": "Bearer ${env:CONTLAS_TOKEN}"` and set `CONTLAS_TOKEN` in the environment Grok Build starts from.

OAuth: omit `headers`. Grok Build starts the OAuth flow when the server requires sign-in.

## VS Code

VS Code reads MCP servers from `mcp.json` (workspace `.vscode/mcp.json` or the user profile) under the `servers` key.

Bearer token, prompted on first use:

```json
{
  "inputs": [
    {
      "type": "promptString",
      "id": "contlas-token",
      "description": "Contlas agent token",
      "password": true
    }
  ],
  "servers": {
    "contlas": {
      "type": "http",
      "url": "https://mcp.contlas.com/mcp",
      "headers": {
        "Authorization": "Bearer ${input:contlas-token}"
      }
    }
  }
}
```

OAuth: omit `headers`. VS Code starts the OAuth flow when the server requires sign-in.

## Windsurf

Add Contlas to Windsurf's `mcp_config.json`. In Cascade's MCP menu, **Open MCP config file** opens it. For remote servers, Windsurf uses `serverUrl` (or `url`).

Bearer token:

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

Windsurf interpolates `${env:VAR}` in `serverUrl`, `url`, and `headers`, so `"Authorization": "Bearer ${env:CONTLAS_TOKEN}"` keeps the token out of the file.

OAuth: omit `headers`. Cascade supports OAuth for remote Streamable HTTP servers. Refresh the MCP server list after saving.

## Generic Streamable HTTP clients

Clients that use `mcpServers`:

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

See [../configs/mcp-bearer.json](../configs/mcp-bearer.json) and [../configs/mcp-oauth.json](../configs/mcp-oauth.json).

For stdio-only clients, use the `mcp-remote` bridge shown for Claude Desktop.

Any HTTP client can call the endpoint directly. Requirements:

- `POST` only. `GET /mcp` returns `405`.
- `Content-Type: application/json`.
- `Accept: application/json, text/event-stream`.
- `Authorization: Bearer <token>`.
- The server is stateless: it does not issue an `Mcp-Session-Id`, and each request is handled on its own.

## Smoke testing with curl

### Health

```bash
curl -s https://mcp.contlas.com/health
# {"ok":true}
```

### Unauthenticated request

```bash
curl -si -X POST https://mcp.contlas.com/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"curl","version":"0.1.0"}}}'
```

Expected: `HTTP/2 401`, `www-authenticate: Bearer resource_metadata="https://mcp.contlas.com/.well-known/oauth-protected-resource/mcp"`, body `{"error":"invalid_token"}`.

### Initialize

```bash
curl -s -X POST https://mcp.contlas.com/mcp \
  -H "Authorization: Bearer $CONTLAS_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"curl","version":"0.1.0"}}}'
```

### List tools

```bash
curl -s -X POST https://mcp.contlas.com/mcp \
  -H "Authorization: Bearer $CONTLAS_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}'
```

### Call a tool

```bash
curl -s -X POST https://mcp.contlas.com/mcp \
  -H "Authorization: Bearer $CONTLAS_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"get_self","arguments":{}}}'
```

[../examples/curl-quickstart.sh](../examples/curl-quickstart.sh) runs all of these in order.

## Troubleshooting

| Symptom | Cause | Fix |
| --- | --- | --- |
| `401` with `{"error":"invalid_token"}` and no token sent | Missing `Authorization` header. | Send `Authorization: Bearer <token>`. Check the header name and the `Bearer ` prefix. |
| `401` with a token sent | Token is wrong, revoked, or an expired OAuth access token. | Copy a new token from **Connected agents**, or let the OAuth client refresh. Check the agent was not revoked. |
| OAuth client keeps asking to sign in | Access token expired (1 hour) and refresh failed, or the refresh token was rotated or revoked. | Reconnect the connector and approve it again on the consent screen. |
| `403` | The request's `Origin` header is not allowed by the server. | Browser-based clients must be served from an allowed origin. Server-side and desktop clients normally send no `Origin` and are not affected. |
| `404` | Wrong path. | Use `https://mcp.contlas.com/mcp`. |
| `405` | `GET` request to `/mcp`. | Use `POST`. The server does not offer a server-to-client SSE stream. |
| `400` | Request body is not valid JSON. | Send a JSON-RPC object with `Content-Type: application/json`. |
| Client reports an unsupported content type | `Accept` header missing. | Send `Accept: application/json, text/event-stream`. |
| Tool result has `isError: true` and `permission_denied` | The credential lacks the scope the tool needs. | Check scopes with `get_self`. Reconnect the OAuth client and approve the missing scope, or use a dashboard-issued token. |
| Tool result has `human_direction_required` | Confirming, superseding, resolving, or setting authority without `human_directed: true`. | Ask the person. Pass `human_directed: true` only when they explicitly direct it. |
| Tool result has `outside_authority` | The agent tried to confirm or close a decision outside its delegated authority. | Expected behavior. The proposal is saved for the person. Report it and wait. |
| Tool result has `validation` "Pass space_id or space_slug." | The credential can see more than one space and none was named. | Call `list_spaces` and pass `space_slug`. |
| Tool result has `version_conflict` | The entry changed after you read it. | Call `get_entry` and retry with the current `version`. |
| Claude Desktop shows no Contlas tools | `npx` not found, or the app was not restarted. | Install Node.js, check the config JSON is valid, restart Claude Desktop, and check its MCP logs. |
