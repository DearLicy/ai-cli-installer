# AI 命令行工具安装器

一个面向中文用户的一键安装脚本，用来检测、安装和更新常用 AI 命令行工具：Codex、Claude Code、cc-switch。

脚本的交互提示、菜单、状态输出、错误提示都使用中文。安装过程会尽量隐藏 npm 自带的英文输出，只在失败时给出日志路径，方便排查。

## 功能

- 检测本机是否安装 Node.js 和 npm
- Node.js 缺失或版本过低时，提示安装长期支持版
- 检测 Codex、Claude Code、cc-switch 的本机安装状态和版本号
- 同时获取官方 npm 源与 npmmirror 镜像源的最新版本
- Codex 和 Claude Code 使用 npm 安装，cc-switch 使用 SaladDay 官方 Release 二进制安装
- 支持三种源策略：自动选择、官方源、大陆镜像源
- 默认安装到当前用户目录，不需要 sudo
- 提供 npm 缓存检查和清理入口

## 管理的工具

| 工具 | npm 安装包 | 命令 |
| --- | --- | --- |
| Codex | `@openai/codex` | `codex` |
| Claude Code | `@anthropic-ai/claude-code` | `claude` |
| cc-switch | `SaladDay/cc-switch-cli` Release | `cc-switch` |

> 注意：cc-switch 使用 [SaladDay/cc-switch-cli](https://github.com/SaladDay/cc-switch-cli) 的 Linux/macOS 发布二进制，不再安装 npm 包 `@hobeeliu/cc-switch`。可通过 `CC_SWITCH_INSTALL_DIR`、`CC_SWITCH_VERSION` 和 `CC_SWITCH_LINUX_LIBC` 调整安装目录、版本和 Linux libc 构建。

## 一键使用

```bash
curl -fsSL https://raw.githubusercontent.com/DearLicy/ai-cli-installer/main/install.sh -o ai-cli-installer.sh
chmod +x ai-cli-installer.sh
./ai-cli-installer.sh
```

中国大陆服务器可直接使用大陆镜像源：

```bash
SOURCE_MODE=china ./ai-cli-installer.sh
```

也可以进入脚本菜单后选择：

```text
5）切换源策略
3）大陆镜像源
```

## 源策略

| 策略 | 说明 |
| --- | --- |
| `auto` | 官方源可访问时使用官方源，否则回退到大陆镜像源 |
| `official` | 只使用官方 npm 源与 Node.js 源 |
| `china` | 只使用 npmmirror 镜像源 |

示例：

```bash
SOURCE_MODE=china NODE_MAJOR_LTS=24 ./install.sh

# 如需与 45.207.218.63 当前的 cc-switch 5.8.7 保持一致：
CC_SWITCH_VERSION=5.8.7 ./install.sh
```

可配置变量：

```bash
NODE_MAJOR_LTS=24
NPM_REGISTRY_OFFICIAL=https://registry.npmjs.org
NPM_REGISTRY_CHINA=https://registry.npmmirror.com
NODE_MIRROR_OFFICIAL=https://nodejs.org/dist
NODE_MIRROR_CHINA=https://npmmirror.com/mirrors/node
NODE_INSTALL_DIR=$HOME/.local/nodejs
NPM_GLOBAL_PREFIX=$HOME/.npm-global
SOURCE_MODE=auto
CC_SWITCH_REPOSITORY=https://github.com/SaladDay/cc-switch-cli
CC_SWITCH_INSTALL_DIR=$HOME/.npm-global/bin
CC_SWITCH_VERSION=latest
CC_SWITCH_LINUX_LIBC=auto
```

## 为什么不建议使用 sudo

脚本默认把 Node.js 安装到：

```text
~/.local/nodejs
```

npm 全局工具安装到：

```text
~/.npm-global
```

这样普通用户就可以安装和更新，不容易遇到全局 npm 权限混乱，也不会覆盖系统自带的 Node.js。

## 运行前建议

运行任何远程脚本前，都建议先查看内容：

```bash
curl -fsSL https://raw.githubusercontent.com/DearLicy/ai-cli-installer/main/install.sh | less
```

确认无误后再执行。

## 致谢

本项目的初始脚本设计、文档结构和开源仓库整理过程由 ChatGPT 协助完成。最终代码请以维护者审查和实际测试结果为准。

## 许可证

MIT
