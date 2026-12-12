# 纯 SSH 极简 Linux 运维方案（Pure SSH Minimalist Linux Ops）

面向个人 VPS 与自带终端能力的 AI Agent（如 Antigravity / Cursor / Claude Code）的极简安全运维初始化方案：零远程 Agent、无需额外端口，仅依赖 **Ed25519 专用密钥 + 最小权限 `ops` 账号 + 只读 `sudo` 白名单**。

## 文件说明

- `init_ops_user.sh`：跨发行版（Debian / Ubuntu / RHEL / Rocky / CentOS）幂等初始化脚本。自动创建 `ops` 账号、加入 `systemd-journal` / `adm` 只读日志组、部署 SSH 公钥并收紧权限、通过 `visudo -cf` 校验并写入最小化只读 `/etc/sudoers.d/ops-readonly`。
- `ssh-ops-knowledge-card.html`：离线单文件可视化知识卡片，包含架构图、安全底线、一键复制脚本、4 步快速落地命令与权限验收/日常巡检速查。

## 快速使用（Windows PowerShell）

1. 生成专用 SSH 密钥（只需执行一次）：

```powershell
ssh-keygen -t ed25519 -f "$HOME\.ssh\id_ed25519_ops" -C "ai-ops-ssh"
```

2. 推送脚本并初始化目标 VPS（将 `1.2.3.4` 替换为目标主机地址）：

```powershell
$pub = (Get-Content "$HOME\.ssh\id_ed25519_ops.pub" -Raw).Trim()
Get-Content .\init_ops_user.sh -Raw | ssh root@1.2.3.4 "tr -d '\r' | bash -s -- '$pub'"
```

3. 更多配置（`~/.ssh/config` 别名、权限边界 3 条验收命令与单行健康巡检）请直接在浏览器中打开 `ssh-ops-knowledge-card.html` 查看。
