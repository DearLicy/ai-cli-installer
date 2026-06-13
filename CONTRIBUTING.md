# Contributing

感谢你愿意改进 AI CLI Installer。

## 开发建议

1. 修改 `install.sh`。
2. 提交前至少运行：

```bash
bash -n install.sh
```

3. 如果本机安装了 ShellCheck，也建议运行：

```bash
shellcheck install.sh
```

## Issue 建议

提交问题时请尽量提供：

- 操作系统和架构，例如 Ubuntu 24.04 x86_64、macOS arm64
- Node.js / npm 版本
- `SOURCE_MODE` 设置
- 完整错误输出，注意隐藏 token、密钥等敏感信息

## Pull Request 建议

- 尽量保持脚本兼容 Bash 3.x，以便兼容 macOS 默认 Bash
- 不要默认使用 sudo
- 不要把用户全局 npm prefix 改到系统目录
- 涉及中国大陆镜像源时，请保留官方源可选项
