#!/usr/bin/env bash
# Smoke test the Contlas MCP endpoint with a bearer token.
#
#   export CONTLAS_TOKEN=ct_live_...
#   ./examples/curl-quickstart.sh
#
# Requires curl. Uses jq to pretty-print responses when it is installed.

set -euo pipefail

MCP_URL="${CONTLAS_MCP_URL:-https://mcp.contlas.com/mcp}"
HEALTH_URL="${MCP_URL%/mcp}/health"

if [[ -z "${CONTLAS_TOKEN:-}" ]]; then
  echo "Set CONTLAS_TOKEN to a Contlas agent token (ct_live_...)." >&2
  exit 1
fi

pretty() {
  if command -v jq >/dev/null 2>&1; then
    jq .
  else
    cat
  fi
}

rpc() {
  curl -sS --fail-with-body -X POST "$MCP_URL" \
    -H "Authorization: Bearer ${CONTLAS_TOKEN}" \
    -H "Content-Type: application/json" \
    -H "Accept: application/json, text/event-stream" \
    -d "$1" | pretty
}

echo "== Health: $HEALTH_URL"
curl -sS --fail-with-body "$HEALTH_URL" | pretty
echo

echo "== initialize"
rpc '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"contlas-curl-quickstart","version":"0.1.0"}}}'
echo

echo "== tools/list"
rpc '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}'
echo

echo "== get_self"
rpc '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"get_self","arguments":{}}}'
echo

echo "== get_brief"
rpc '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"get_brief","arguments":{}}}'
echo
