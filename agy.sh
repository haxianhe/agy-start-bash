#!/bin/bash
# Launch the Homebrew AGY CLI with Clash's local HTTP/mixed proxy.
set -euo pipefail

proxy_host="${AGY_PROXY_HOST:-127.0.0.1}"
proxy_port="${AGY_PROXY_PORT:-7897}"
if [[ -n "${AGY_BINARY:-}" ]]; then
  agy_binary="$AGY_BINARY"
elif [[ -x /opt/homebrew/bin/agy ]]; then
  agy_binary="/opt/homebrew/bin/agy"
elif [[ -x /usr/local/bin/agy ]]; then
  agy_binary="/usr/local/bin/agy"
else
  agy_binary="/opt/homebrew/bin/agy"
fi

if [[ ! "$proxy_port" =~ ^[0-9]+$ ]] || (( ${#proxy_port} > 5 )) || (( 10#$proxy_port < 1 || 10#$proxy_port > 65535 )); then
  printf 'AGY_PROXY_PORT 必须是 1–65535 的端口号。\n' >&2
  exit 1
fi
if [[ ! -x "$agy_binary" ]]; then
  printf '找不到 AGY CLI：%s\n' "$agy_binary" >&2
  exit 1
fi
if ! /usr/bin/nc -z -G 2 "$proxy_host" "$proxy_port" >/dev/null 2>&1; then
  printf '无法连接代理 %s:%s，请先启动 Clash 并检查代理端口。\n' "$proxy_host" "$proxy_port" >&2
  exit 1
fi

export HTTP_PROXY="http://${proxy_host}:${proxy_port}"
export HTTPS_PROXY="$HTTP_PROXY"
export ALL_PROXY="$HTTP_PROXY"
export http_proxy="$HTTP_PROXY"
export https_proxy="$HTTPS_PROXY"
export all_proxy="$ALL_PROXY"
export NO_PROXY="${NO_PROXY:-${no_proxy:-localhost,127.0.0.1,::1}}"
export no_proxy="$NO_PROXY"

exec "$agy_binary" "$@"
