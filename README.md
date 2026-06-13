# AI CLI Installer

一键检测、安装和更新常用 AI CLI 工具：OpenAI Codex CLI、Claude Code、cc-switch CLI。

这个脚本适合 macOS、Linux 和 WSL 用户，尤其适合需要在官方源和中国大陆镜像源之间自动切换的服务器环境。

## Features

- 检测本机是否安装 Node.js / npm，并在缺失或版本过低时提示安装 Node.js LTS
- 检测 Codex CLI、Claude Code、cc-switch CLI 的本机安装状态和版本号
- 同时获取官方 npm registry 与 npmmirror 的 `latest` 版本
- 安装和更新统一使用 `package@latest`，减少旧版本缓存或 semver 范围导致的卡版本问题
- 支持源策略切换：`auto`、`official`、`china`
- 默认安装到用户目录，不需要 sudo，不污染系统 Node.js
- 提供 npm 缓存检查/清理入口

## Managed tools

| Tool | npm package | command |
| --- | --- | --- |
| OpenAI Codex CLI | `@openai/codex` | `codex` |
| Claude Code | `@anthropic-ai/claude-code` | `claude` |
| cc-switch CLI | `@hobeeliu/cc-switch` | `cc-switch` |

> 注意：这里的 cc-switch 默认指 npm CLI 版 `@hobeeliu/cc-switch`。如果你要安装的是 farion1231 的桌面版 CC Switch，需要走 GitHub Release、Homebrew 或系统包管理器，不属于这个脚本的 npm 安装范围。

## Quick start

```bash
curl -fsSL https://raw.githubusercontent.com/DearLicy/ai-cli-installer/main/install.sh -o ai-cli-installer.sh
chmod +x ai-cli-installer.sh
./ai-cli-installer.sh
```

中国大陆服务器可以优先使用：

```bash
SOURCE_MODE=china ./ai-cli-installer.sh
```

或者进入菜单后选择：

```text
5) Switch source mode
3) china
```

## Source modes

| Mode | Behavior |
| --- | --- |
| `auto` | 官方源可访问时使用官方源，否则回退到 npmmirror |
| `official` | 只使用官方 npm / Node.js 源 |
| `china` | 只使用 npmmirror npm / Node.js 镜像源 |

环境变量示例：

```bash
SOURCE_MODE=china NODE_MAJOR_LTS=24 ./install.sh
```

可配置项：

```bash
NODE_MAJOR_LTS=24
NPM_REGISTRY_OFFICIAL=https://registry.npmjs.org
NPM_REGISTRY_CHINA=https://registry.npmmirror.com
NODE_MIRROR_OFFICIAL=https://nodejs.org/dist
NODE_MIRROR_CHINA=https://npmmirror.com/mirrors/node
NODE_INSTALL_DIR=$HOME/.local/nodejs
NPM_GLOBAL_PREFIX=$HOME/.npm-global
SOURCE_MODE=auto
```

## Why not sudo?

脚本默认把 Node.js 安装到：

```text
~/.local/nodejs
```

npm 全局包安装到：

```text
~/.npm-global
```

这样普通用户就能安装和更新 CLI，不容易遇到全局 npm 权限错乱，也不会覆盖系统自带 Node.js。

## Requirements

- Bash
- curl
- tar with xz support
- macOS / Linux / WSL

如果系统缺少 `curl` 或 `xz`，脚本会给出提示。

## Security note

运行任何远程 shell 脚本前，请先审查内容：

```bash
curl -fsSL https://raw.githubusercontent.com/DearLicy/ai-cli-installer/main/install.sh | less
```

确认无误后再执行。

## License

MIT
