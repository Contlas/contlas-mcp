# Authentication

Contlas accepts two authentication methods on `https://mcp.contlas.com/mcp`. Both resolve to an agent credential, so authorization and audit are the same for either.

| Method | Use when |
| --- | --- |
| OAuth 2.1 | The client supports MCP OAuth sign-in (for example ChatGPT connectors). |
| Bearer token | The client can send a custom `Authorization` header. |

## OAuth 2.1

Contlas follows the MCP authorization specification. The MCP server is the protected resource; the Contlas web app is the authorization server.

| Item | Value |
| --- | --- |
| Protected resource metadata | `https://mcp.contlas.com/.well-known/oauth-protected-resource` |
| Authorization server metadata | `https://contlas.com/.well-known/oauth-authorization-server` |
| Registration endpoint | `https://contlas.com/oauth/register` (dynamic client registration, RFC 7591) |
| Authorization endpoint | `https://contlas.com/oauth/authorize` |
| Token endpoint | `https://contlas.com/oauth/token` |
| Grant types | `authorization_code`, `refresh_token` |
| PKCE | S256 (required) |
| Client authentication | `none`, `client_secret_post`, `client_secret_basic` |
| Scopes | `context:read`, `context:write`, `context:resolve` |
| Access token lifetime | 1 hour |
| Refresh token lifetime | 90 days, rotated on each use |

Flow:

1. The client calls `/mcp` without a token and receives `401` with `WWW-Authenticate: Bearer resource_metadata="https://mcp.contlas.com/.well-known/oauth-protected-resource/mcp"`.
2. The client reads the protected resource metadata, which names `https://contlas.com` as the authorization server.
3. The client registers with `/oauth/register` if it has no client id.
4. The user signs in to Contlas, picks a workspace, and approves scopes on the consent screen.
5. The client exchanges the authorization code at `/oauth/token` and sends the access token as `Authorization: Bearer <access_token>`.
6. When the access token expires, the client refreshes it with the refresh token.

Approving a client creates an agent credential linked to that client. Approving the same client again reuses that agent, so its decisions and history stay on one identity. If a connector registers with a new client id, the consent screen offers to create a new agent or reconnect an existing one.

Revoking the agent on the dashboard's **Connected agents** page cuts off its OAuth tokens.

## Bearer token

1. Sign in to the Contlas dashboard.
2. Open **Connected agents** and create an agent. Copy the token; it is shown once.
3. Send the token on every request:

```http
Authorization: Bearer ct_live_...
```

Bearer tokens are accepted in the header only, not in query strings or cookies.

Treat tokens as secrets. Do not commit them to a repository or paste them into shared configs. Use an environment variable where your client supports it.

## Errors

| Response | Meaning |
| --- | --- |
| `401` with `{"error":"invalid_token"}` | No token, or the token is invalid, expired, or revoked. |
| `405` | `/mcp` accepts `POST` only. |
| `404` | Wrong path. The MCP endpoint is `/mcp`. |
