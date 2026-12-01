#!/bin/bash
# Launch the macOS Antigravity desktop app with Clash's local HTTP/mixed proxy.
set -euo pipefail

proxy_host="${AGY_PROXY_HOST:-127.0.0.1}"
proxy_port="${AGY_PROXY_PORT:-7897}"
app_bundle="${AGY_APP_BUNDLE:-/Applications/Antigravity.app}"
state_dir="${XDG_CACHE_HOME:-$HOME/.cache}/agy-start-bash"
pid_file="${state_dir}/desktop-proxy.pid"
restart_if_running=0
activate_if_proxied=0

usage() {
  cat <<'EOF'
用法: agy-app [选项] [项目路径...]

通过本地代理（默认 http://127.0.0.1:7897）启动 Antigravity 桌面端。

选项:
  -r, --restart              如果桌面端已在运行，先优雅退出再带代理重新启动
  --activate-if-proxied      若当前运行的实例已由本脚本带代理启动，则直接切回前台
  -h, --help                 显示此帮助信息

环境变量覆盖:
  AGY_PROXY_HOST   代理主机（默认 127.0.0.1）
  AGY_PROXY_PORT   代理端口（默认 7897）
  AGY_APP_BUNDLE   App 路径（默认 /Applications/Antigravity.app）
EOF
}

args=()
while (($# > 0)); do
  case "$1" in
    -r|--restart)
      restart_if_running=1
      shift
      ;;
    --activate-if-proxied)
      activate_if_proxied=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      args+=("$@")
      break
      ;;
    *)
      args+=("$1")
      shift
      ;;
  esac
done

if [[ ! "$proxy_port" =~ ^[0-9]+$ ]] || (( ${#proxy_port} > 5 )) || (( 10#$proxy_port < 1 || 10#$proxy_port > 65535 )); then
  printf 'AGY_PROXY_PORT 必须是 1–65535 的端口号。\n' >&2
  exit 1
fi

if [[ ! -d "$app_bundle" ]]; then
  printf '找不到 Antigravity 桌面端：%s\n' "$app_bundle" >&2
  exit 1
fi

if ! /usr/bin/nc -z -G 2 "$proxy_host" "$proxy_port" >/dev/null 2>&1; then
  printf '无法连接代理 %s:%s，请先启动 Clash 并检查代理端口。\n' "$proxy_host" "$proxy_port" >&2
  exit 1
fi

app_exec="${app_bundle%/}/Contents/MacOS/Antigravity"
app_exec_regex="$(printf '%s' "$app_exec" | /usr/bin/sed -e 's/[.[\*^$()+?{|]/\\&/g')"

get_app_pid() {
  /usr/bin/pgrep -f "^${app_exec_regex}([[:space:]]|$)" | /usr/bin/head -n 1 || true
}

recorded_pid=""
if [[ -f "$pid_file" ]]; then
  recorded_pid="$(/bin/cat "$pid_file" 2>/dev/null || true)"
fi

running_pid="$(get_app_pid)"
if [[ -n "$running_pid" ]]; then
  if (( activate_if_proxied == 1 )) && [[ -n "$recorded_pid" && "$running_pid" == "$recorded_pid" ]]; then
    if (( ${#args[@]} > 0 )); then
      /usr/bin/open -a "$app_bundle" "${args[@]}"
    else
      /usr/bin/open -a "$app_bundle"
    fi
    exit 0
  fi

  if (( restart_if_running == 1 )); then
    printf '检测到 Antigravity 桌面端正在运行（PID %s），正在优雅退出后重启...\n' "$running_pid"
    /bin/kill -TERM "$running_pid" >/dev/null 2>&1 || true
    for _ in $(/usr/bin/seq 1 20); do
      if [[ -z "$(get_app_pid)" ]]; then
        break
      fi
      /bin/sleep 0.5
    done
    if [[ -n "$(get_app_pid)" ]]; then
      printf 'Antigravity 桌面端未能在 10 秒内退出，请手动 Cmd+Q 彻底退出后再试。\n' >&2
      exit 1
    fi
  else
    printf 'Antigravity 桌面端当前已在运行；直接启动不会更新已有进程的代理环境变量。\n' >&2
    printf '请先 Cmd+Q 退出桌面端，或直接运行：agy-app --restart\n' >&2
    exit 10
  fi
fi

proxy_url="http://${proxy_host}:${proxy_port}"
no_proxy_value="${NO_PROXY:-${no_proxy:-localhost,127.0.0.1,::1}}"

open_cmd=(
  /usr/bin/open
  -a "$app_bundle"
  --env "HTTP_PROXY=${proxy_url}"
  --env "HTTPS_PROXY=${proxy_url}"
  --env "ALL_PROXY=${proxy_url}"
  --env "http_proxy=${proxy_url}"
  --env "https_proxy=${proxy_url}"
  --env "all_proxy=${proxy_url}"
  --env "NO_PROXY=${no_proxy_value}"
  --env "no_proxy=${no_proxy_value}"
)

if (( ${#args[@]} > 0 )); then
  open_cmd+=("${args[@]}")
fi

"${open_cmd[@]}"

/bin/mkdir -p "$state_dir"
new_pid=""
for _ in $(/usr/bin/seq 1 20); do
  new_pid="$(get_app_pid)"
  if [[ -n "$new_pid" ]]; then
    break
  fi
  /bin/sleep 0.25
done
if [[ -n "$new_pid" ]]; then
  printf '%s\n' "$new_pid" >"$pid_file"
fi

printf '已通过代理 %s 启动 Antigravity 桌面端。\n' "$proxy_url"
