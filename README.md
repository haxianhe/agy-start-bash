# agy-start-bash

适用于 **macOS** 的 Google Antigravity（CLI 与桌面端）代理一键启动脚本与程序坞（Dock）启动器，默认通过本地代理 `http://127.0.0.1:7897`（如 Clash 混合端口）启动。

## 新 Mac 从零安装与启用（共 5 步）

> 如果你在 Clash 中直接开启了 **TUN 模式（虚拟网卡）**，可只做第 1–3 步后直接使用原版；如果不常开 TUN 模式，按下面 5 步即可彻底解决 CLI 与桌面端 `context deadline exceeded` 超时问题。

### 第 1 步：启动本地代理

先在 Mac 上启动代理软件（如 Clash），确认本地 HTTP/混合端口可用（本仓库默认 `127.0.0.1:7897`，其他端口可在下文通过 `AGY_PROXY_PORT` 覆盖）。

### 第 2 步：安装 Homebrew（已装可跳过）

打开终端，先临时指定代理再安装 Homebrew：

```bash
export http_proxy=http://127.0.0.1:7897 https_proxy=http://127.0.0.1:7897
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

安装结束后，按终端提示将 `eval "$(/opt/homebrew/bin/brew shellenv)"` 写入 `~/.zprofile` 并执行 `source ~/.zprofile`。

### 第 3 步：安装 Antigravity（按需安装 CLI / 桌面端）

在带上述代理变量的终端中执行：

```bash
# 安装 CLI 版（/opt/homebrew/bin/agy）
brew install --cask antigravity-cli

# 安装桌面端（/Applications/Antigravity.app，也可从官网 https://antigravity.google/download 下载 DMG）
brew install --cask antigravity
```

> **注意**：CLI 请使用 Homebrew 安装，不要使用官网 `curl` 脚本直接装到 `~/.local/bin/agy`，否则会与下一步的代理软链路径冲突。

### 第 4 步：克隆本仓库并一键初始化

```bash
git clone https://github.com/haxianhe/agy-start-bash.git ~/github/agy-start-bash
cd ~/github/agy-start-bash
./setup.sh
source ~/.zprofile
```

`./setup.sh` 会自动完成：
- 创建软链 `~/.local/bin/agy` 与 `~/.local/bin/agy-app`
- 检查并写入 `export PATH="$HOME/.local/bin:$PATH"` 到 `~/.zprofile`（保证 `~/.local/bin` 优先于 Homebrew）
- 检测到桌面端时，自动生成可放入程序坞的图形启动器 `~/Applications/Antigravity Proxy.app`

### 第 5 步：固定图标并首次登录

1. **CLI**：终端运行 `agy`，按提示通过浏览器完成 Google 账号登录。
2. **桌面端**：把图形启动器固定到底部程序坞（Dock），点击图标启动并完成 Google 账号登录：
   ```bash
   open -R "$HOME/Applications/Antigravity Proxy.app"
   ```
   在访达中将 **`Antigravity Proxy.app`** 拖到底部程序坞即可（建议将原版 Antigravity 图标移出程序坞，避免误点）。

---

## 日常使用方式

### 1. 终端 CLI

```bash
agy                 # 直接启动，所有参数原样透传
agy --version
```

### 2. 终端启动桌面端

```bash
agy-app                         # 带代理启动桌面端
agy-app /path/to/your-project   # 带代理启动并打开指定目录
agy-app --restart               # 若桌面端此前无代理运行，先优雅退出再带代理重启（简写 -r）
agy-app --help                  # 查看帮助
```

### 3. 程序坞图标 / Spotlight 启动桌面端

直接点击 Dock 中的 **`Antigravity Proxy`**（或 Spotlight 搜索 `Antigravity Proxy`）：

- **未运行时**：不弹终端黑框，检测代理端口通过后直接带代理拉起桌面端。
- **已带代理运行时**：再次点击直接切回窗口，不弹窗、不重启。
- **误从原版图标启动（未带代理）**：弹出原生对话框，可一键选择 **「带代理重启」** 或 **「仅切换窗口」**。
- **代理未开启**：弹出原生错误提示框，不会静默无反应。

---

## 为什么需要这个仓库

- Antigravity CLI 与桌面端底层 Go 服务默认只认进程环境变量（`HTTP_PROXY` / `HTTPS_PROXY` 等），不读取 macOS 系统代理。
- 在终端里 `export http_proxy=... && open -a "Antigravity"` 时，macOS `open` 经由 LaunchServices 启动，**会丢弃终端环境变量**；本仓库改用 `open --env` 将 8 个大小写代理变量完整注入应用进程。

## 文件与环境变量说明

| 文件 | 作用 |
| --- | --- |
| `setup.sh` | 新机一键初始化（软链、`~/.zprofile` PATH、生成桌面图形启动器） |
| `agy.sh` | CLI 代理启动脚本（自动适配 Apple Silicon `/opt/homebrew/bin/agy` 与 Intel `/usr/local/bin/agy`） |
| `agy-app.sh` | 桌面端代理启动脚本（使用 `open --env`，支持 `--restart`） |
| `install-desktop-launcher.sh` | 单独生成/刷新 `~/Applications/Antigravity Proxy.app` 图形启动器 |

| 环境变量 | 默认值 | 说明 |
| --- | --- | --- |
| `AGY_PROXY_HOST` | `127.0.0.1` | 本地代理主机 |
| `AGY_PROXY_PORT` | `7897` | 本地代理端口（`1–65535`），如 `AGY_PROXY_PORT=7890 agy` |
| `AGY_APP_BUNDLE` | `/Applications/Antigravity.app` | 桌面端 `.app` 路径 |
| `AGY_BINARY` | 自动探测 Homebrew 路径 | 自定义 `agy` 真实二进制路径 |
| `NO_PROXY` / `no_proxy` | `localhost,127.0.0.1,::1` | 直连白名单 |

## 常用维护

- **升级 CLI**：`brew upgrade --cask antigravity-cli`（桌面端支持应用内自动更新）
- **升级桌面端后刷新启动器图标**：重新执行 `~/github/agy-start-bash/install-desktop-launcher.sh`
- **卸载本仓库配置**：
  ```bash
  rm -f ~/.local/bin/agy ~/.local/bin/agy-app
  rm -rf ~/Applications/"Antigravity Proxy.app" ~/.cache/agy-start-bash
  ```
