# 纯 SSH 极简 Linux 运维方案（linux_maintenance_ssh_password）

面向个人 VPS 与自带终端能力的 AI Agent（如 Antigravity / Cursor / Claude Code）的极简安全运维初始化方案：零远程 Agent、无需额外端口，仅依赖 **Ed25519 专用密钥 + 最小权限 `ops` 账号 + `NOEXEC` 只读 `sudo` 白名单** 实现秒级安全运维。

---

## 一、项目架构与目录结构

### 1. 运行架构

```text
[本地控制端 / Antigravity AI Agent]
   ├── 专用私钥：~/.ssh/id_ed25519_ops
   ├── 主机别名：~/.ssh/config (vps-1 / vps-2 / vps-3)
   └── 直接执行：ssh vps-1 "<诊断或运维命令>"
          │
          ▼  (SSH Ed25519 公钥免密，零额外端口、零远程 Agent)
[目标 Linux VPS]
   ├── 独立普通用户：ops（加入 adm / systemd-journal 日志只读组）
   └── 最小化授权：/etc/sudoers.d/ops-readonly（NOPASSWD: NOEXEC: 仅放行只读诊断命令）
```

### 2. 目录结构

```text
linux_maintenance_ssh_password/
├── AGENTS.md                        # 项目记忆文件（持久化开发与安全规范）
├── LICENSE                          # MIT 开源协议
├── README.md                        # 项目说明与版本迭代记录
├── .env.example                     # 脱敏配置模板（真实凭据放 .env，已忽略）
├── .gitattributes                   # 强制 *.sh 使用 Unix LF 换行符
├── .gitignore                       # 忽略凭据、需求文档、.temp/ 与 run_log.log
├── init_ops_user.sh                 # 跨发行版最小权限 ops 账号一键初始化脚本
└── output/
    └── ssh-ops-knowledge-card.html  # 离线单文件可视化知识卡片（含架构、脚本与速查）
```

---

## 二、项目原理

1. **身份隔离**：在每台 VPS 上创建独立的普通运维账号 `ops`，避免将免密 `root` 暴露给 AI 终端。
2. **日志只读授权**：将 `ops` 加入 `systemd-journal` 与 `adm` 用户组，无需 `sudo` 即可读取系统日志。
3. **密钥认证**：本地生成专用 `ed25519` 密钥对，仅向远程部署公钥并强制收紧权限（`.ssh` 为 `700`，`authorized_keys` 为 `600`）。
4. **最小化 `sudo` 白名单 + `NOEXEC` 防逃逸**：`init_ops_user.sh` 自动探测服务器实际存在的诊断命令绝对路径（`systemctl`、`journalctl`、`ss`、`docker` 只读子命令），生成 `NOPASSWD: NOEXEC:` 规则，经 `visudo -cf` 校验通过后以 `440` 权限原子写入 `/etc/sudoers.d/ops-readonly`，严禁放行 `cat`/`less`/`vim`/`find`/`bash`/`python` 等可提权命令。
5. **纯 SSH 直连**：Antigravity 等具备本地终端的 AI Agent 直接通过 `~/.ssh/config` 别名调用 `ssh`，无需在 VPS 安装 Python 或维护额外 MCP Server 进程。

> 注：本项目当前为纯 Shell 运维脚手架，不涉及业务数据库表存储与大模型 API 调用。

---

## 三、快速使用（Windows PowerShell）

### 1. 新建 SSH 公钥与私钥（只需执行一次）

SSH 免密登录依赖成对的**公钥**（`.pub`，相当于“锁”，部署到 VPS）与**私钥**（无后缀，相当于“钥匙”，**仅保存在本机，切勿泄露或上传**）。

在本地终端执行以下命令生成专用的 Ed25519 密钥对（提示输入 passphrase 时直接回车留空，以便 AI 终端免密巡检）：

```powershell
# Windows PowerShell
ssh-keygen -t ed25519 -f "$HOME\.ssh\id_ed25519_ops" -C "ai-ops-ssh"
```

```bash
# macOS / Linux（可选）
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_ops -C "ai-ops-ssh"
```

生成后会在 `~/.ssh/` 目录下得到两个文件：
- `id_ed25519_ops`：私钥（仅留本机，严禁外泄）
- `id_ed25519_ops.pub`：公钥（一整行以 `ssh-ed25519` 开头的文本，用于下方脚本参数）

### 2. 获取 SSH 公钥

在本地终端查看或直接复制公钥（3 台个人 VPS 共用同一份公钥即可）：

```powershell
# Windows PowerShell：在终端打印公钥
Get-Content "$HOME\.ssh\id_ed25519_ops.pub"

# Windows PowerShell：一键复制到剪贴板（推荐）
Get-Content "$HOME\.ssh\id_ed25519_ops.pub" | Set-Clipboard
```

```bash
# macOS / Linux：打印公钥
cat ~/.ssh/id_ed25519_ops.pub
```

### 3. 初始化目标 VPS（二选一）

- **方式一（推荐）：从本地 Windows 一键推送并初始化目标 VPS**（将 `1.2.3.4` 替换为目标主机地址）：

```powershell
$pub = (Get-Content "$HOME\.ssh\id_ed25519_ops.pub" -Raw).Trim()
Get-Content .\init_ops_user.sh -Raw | ssh root@1.2.3.4 "tr -d '\r' | bash -s -- '$pub'"
```

- **方式二：登录目标 VPS（`root`）后直接执行一键初始化脚本**：

  - 一键脚本地址：`https://raw.githubusercontent.com/Wangjinyao1/linux_maintenance_ssh_password/main/init_ops_user.sh`
  - 直接运行（将 `<你的SSH公钥>` 替换为第 2 步复制的整行内容，保留双引号）：

```bash
curl -LsSf https://raw.githubusercontent.com/Wangjinyao1/linux_maintenance_ssh_password/main/init_ops_user.sh | bash -s -- "<你的SSH公钥>"
```

  - 或先下载审查后再执行：

```bash
curl -LsSf -o init_ops_user.sh https://raw.githubusercontent.com/Wangjinyao1/linux_maintenance_ssh_password/main/init_ops_user.sh
bash init_ops_user.sh "<你的SSH公钥>"
```

### 4. 配置与验收

在浏览器中打开 `output/ssh-ops-knowledge-card.html`，可一键复制 `~/.ssh/config` 模板、3 条权限边界验收命令及单行健康巡检命令。

---

## 四、版本迭代记录

| 版本 | 日期 | 变更说明 |
| :--- | :--- | :--- |
| **v1.02** | 2026-12-12 | 完善 `README.md`：补充“新建 SSH 公钥与私钥”说明（含公私钥区别、Windows/macOS/Linux 生成命令）与“获取 SSH 公钥”命令（打印与一键复制到剪贴板）。 |
| **v1.01** | 2026-12-12 | 规范化整改与安全加固：补充 `.env.example`、`LICENSE`、`AGENTS.md` 记忆文件；补齐 `.gitignore`（显式忽略 `Project_Require_*.md`、`.temp/`、`temp_*`、`run_log.log` 及放行 `!.env.example`）；将知识卡片归档至 `output/`；`init_ops_user.sh` 增加 `NOEXEC:` 防逃逸加固；完善 `README.md` 架构、原理、VPS 内一键脚本执行地址与版本记录。 |
| **v1.00** | 2026-12-12 | 初始版本：发布跨发行版最小权限 `ops` 初始化脚本 `init_ops_user.sh`、离线 HTML 知识卡片、`.gitattributes` 与基础 `.gitignore`。 |
