#!/bin/bash
# One-command setup for Antigravity proxy launchers (CLI + Desktop App) on macOS.
set -euo pipefail

script_dir="$(CDPATH= cd -P -- "$(dirname -- "$0")" && pwd)"
bin_dir="$HOME/.local/bin"
zprofile="$HOME/.zprofile"
app_bundle="${AGY_APP_BUNDLE:-/Applications/Antigravity.app}"

/bin/chmod +x \
  "${script_dir}/agy.sh" \
  "${script_dir}/agy-app.sh" \
  "${script_dir}/install-desktop-launcher.sh" \
  "${script_dir}/setup.sh"

/bin/mkdir -p "$bin_dir"

link_cmd() {
  local name="$1"
  local target="$2"
  local dest="${bin_dir}/${name}"

  if [[ -e "$dest" && ! -L "$dest" ]]; then
    printf '跳过 %s：%s 已存在且不是软链（若之前用官网 curl 安装过 CLI，请先移除它并改用 brew install --cask antigravity-cli）。\n' "$name" "$dest" >&2
    return 1
  fi

  /bin/ln -sfn "$target" "$dest"
  printf '[✓] 已链接 %s -> %s\n' "$dest" "$target"
}

link_cmd "agy" "${script_dir}/agy.sh"
link_cmd "agy-app" "${script_dir}/agy-app.sh"

if [[ -f "$zprofile" ]] && /usr/bin/grep -qE '(\$HOME|~)/\.local/bin' "$zprofile"; then
  printf '[✓] %s 已包含 ~/.local/bin PATH 配置\n' "$zprofile"
else
  /usr/bin/touch "$zprofile"
  {
    printf '\n# User-local CLI tools (Antigravity proxy launchers)\n'
    printf 'export PATH="$HOME/.local/bin:$PATH"\n'
  } >>"$zprofile"
  printf '[✓] 已向 %s 追加 ~/.local/bin PATH 配置\n' "$zprofile"
fi

if [[ -d "$app_bundle" ]]; then
  "${script_dir}/install-desktop-launcher.sh"
else
  printf '[!] 未检测到桌面端 %s，暂未生成图形启动器；安装桌面端后可重新运行 ./setup.sh\n' "$app_bundle"
fi

if [[ ! -x /opt/homebrew/bin/agy && ! -x /usr/local/bin/agy ]]; then
  printf '[!] 未检测到 Homebrew 版 CLI（agy），如需 CLI 请先运行：brew install --cask antigravity-cli\n'
fi

cat <<'EOF'

下一步：
  1. 执行 source ~/.zprofile（或新开一个终端窗口）
  2. 确认本地代理（默认 127.0.0.1:7897）已启动
  3. 终端运行 agy（CLI）或 agy-app（桌面端），按提示完成 Google 登录
  4. 桌面端图形图标：执行 open -R "$HOME/Applications/Antigravity Proxy.app" 后拖到底部程序坞（Dock）
EOF
