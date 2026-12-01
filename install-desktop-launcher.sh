#!/bin/bash
# Build a clickable macOS .app launcher for Antigravity with local proxy support.
set -euo pipefail

script_dir="$(CDPATH= cd -P -- "$(dirname -- "$0")" && pwd)"
agy_app_script="${script_dir}/agy-app.sh"
target_dir="${1:-$HOME/Applications}"
launcher_name="Antigravity Proxy"
launcher_app="${target_dir}/${launcher_name}.app"
source_app="/Applications/Antigravity.app"
source_icon="${source_app}/Contents/Resources/icon.icns"

if [[ ! -x "$agy_app_script" ]]; then
  printf '找不到可执行脚本：%s\n' "$agy_app_script" >&2
  exit 1
fi

/bin/mkdir -p "${launcher_app}/Contents/MacOS" "${launcher_app}/Contents/Resources"

if [[ -f "$source_icon" ]]; then
  /bin/cp -f "$source_icon" "${launcher_app}/Contents/Resources/icon.icns"
fi

/bin/cat >"${launcher_app}/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>zh_CN</string>
  <key>CFBundleDisplayName</key>
  <string>Antigravity Proxy</string>
  <key>CFBundleExecutable</key>
  <string>AntigravityProxy</string>
  <key>CFBundleIconFile</key>
  <string>icon.icns</string>
  <key>CFBundleIdentifier</key>
  <string>local.haxianhe.antigravity-proxy</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>Antigravity Proxy</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>1.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>LSMinimumSystemVersion</key>
  <string>13.0</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
PLIST

/bin/cat >"${launcher_app}/Contents/MacOS/AntigravityProxy" <<LAUNCHER
#!/bin/bash
set -u

script_path="${agy_app_script}"
app_bundle="\${AGY_APP_BUNDLE:-/Applications/Antigravity.app}"

show_error() {
  local msg="\$1"
  /usr/bin/osascript - "\$msg" <<'APPLESCRIPT' >/dev/null 2>&1 || true
on run argv
  display alert "Antigravity Proxy 启动失败" message (item 1 of argv) as critical
end run
APPLESCRIPT
}

output="\$("\$script_path" --activate-if-proxied 2>&1)"
status=\$?

if (( status == 0 )); then
  exit 0
fi

if (( status == 10 )); then
  choice="\$(/usr/bin/osascript <<'APPLESCRIPT' 2>/dev/null || true
set res to display dialog "Antigravity 桌面端当前已在运行（可能未通过代理启动）。" with title "Antigravity Proxy" buttons {"取消", "仅切换窗口", "带代理重启"} default button "带代理重启" cancel button "取消"
return button returned of res
APPLESCRIPT
)"
  case "\$choice" in
    "带代理重启")
      restart_output="\$("\$script_path" --restart 2>&1)"
      restart_status=\$?
      if (( restart_status != 0 )); then
        show_error "\$restart_output"
        exit "\$restart_status"
      fi
      ;;
    "仅切换窗口")
      /usr/bin/open -a "\$app_bundle"
      ;;
    *)
      exit 0
      ;;
  esac
  exit 0
fi

show_error "\$output"
exit "\$status"
LAUNCHER

/bin/chmod +x "${launcher_app}/Contents/MacOS/AntigravityProxy"
/usr/bin/xattr -cr "$launcher_app" 2>/dev/null || true
/usr/bin/codesign --force --deep --sign - "$launcher_app" >/dev/null 2>&1

lsregister="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
if [[ -x "$lsregister" ]]; then
  "$lsregister" -f "$launcher_app" >/dev/null 2>&1 || true
fi

printf '已生成桌面启动器：%s\n' "$launcher_app"
