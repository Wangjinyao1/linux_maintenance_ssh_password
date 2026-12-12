# 项目记忆与开发规范（AGENTS.md）

本文件用于持久化本项目的核心定位及 `AI编程的规范.md` 的全部工程约束，任何后续开发与运维迭代均须严格遵守。

## 一、项目定位

- **项目名称**：`linux_maintenance_ssh_password`
- **项目目的**：通过建立 Linux 最小权限运维账号，走**纯 SSH 极简路线**（零远程 Agent、无需额外 MCP 壳层），实现通过 Antigravity 等带终端能力的 AI Agent 直接安全运维 Linux 服务器。

## 二、通用工程规范（源自 `AI编程的规范.md`）

1. **README 与版本迭代**
   - 维护 `README.md`，严禁出现任何明文账号与密码。
   - 必须包含：项目架构与目录结构、项目原理，以及（如有数据库表时）所有数据表的作用与聚合关系。
   - **每次更新代码都必须同步更新 `README.md`**，并追加版本迭代记录（从 `1.00` 开始，小改 `+0.01`，中改 `+0.1`，大改 `+1`）。
2. **敏感信息管理**
   - 敏感凭据统一保存在 `.env` / `*.env` 文件中并加入 `.gitignore`。
   - 必须维护脱敏模板 `.env.example`（通过 `!.env.example` 纳入 Git）。
3. **版本控制忽略规则（`.gitignore`）**
   - 必须忽略敏感凭据（`*password*`、`*.env`、`*.key`、`*.pem`、私钥等）。
   - 手写需求文档（`Project_Require_*.md`）必须显式加入 `.gitignore`，禁止上传 Git。
   - 临时文件统一放在 `.temp/` 目录，文件名前缀为 `temp_`，并加入 `.gitignore`。
   - 本地运行日志 `run_log.log` 加入 `.gitignore`。
4. **开源协议**：根目录必须保留 `LICENSE` 文件。
5. **输出归档**：所有生成的输出文件（如 HTML 知识卡片、报告、导出物）统一存放在 `output/` 目录。
6. **后续扩展为 Python / 数据采集工具时须遵守的附加规范**：
   - **配置集中管理**：新增 `config.py` 集中存放所有可修改配置。
   - **运行日志**：本地生成单一日志文件 `run_log.log`，上限 3MB（轮转/截断）。
   - **MySQL 持久化**：业务数据表统一使用项目名前缀 `linux_maintenance_ssh_password_`，含自增 ID 或 UUID 主键、`created_at` / `updated_at`、中文注释与去重机制。
   - **大模型调用**：非必要不在成品中调用大模型；若涉及，优先使用 Python OpenAI SDK，按规范记录 token 与 cost 至通用表 `Code_Projects_token_usage`。
   - **IP 归属地**：若涉及，优先查 `Google_Antigravity.ip_address_location`，未命中再按规范脚本补录并去重。

## 三、纯 SSH 运维安全红线

- 禁止给 AI 免密 `root` 权限；统一使用专用普通账号 `ops` + 专用 `ed25519` 密钥。
- 禁止将 `ops` 加入 `docker` 用户组（等价于 root）；如需查看容器，仅在 `sudoers` 中放行只读子命令。
- `/etc/sudoers.d/` 规则必须先经 `visudo -cf` 语法校验，使用 `NOEXEC:` 防分页器逃逸，禁止放行 `cat`、`less`、`vim`、`find`、`bash`、`python` 等可提权命令。
