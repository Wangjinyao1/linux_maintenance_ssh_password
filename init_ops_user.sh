#!/usr/bin/env bash
# ==============================================================================
# Pure SSH Minimalist Ops User Initializer (Debian/Ubuntu/RHEL/Rocky/CentOS)
# Usage:
#   bash init_ops_user.sh "ssh-ed25519 AAAA... ai-ops-mcp"
#   # Or via environment variable:
#   OPS_PUBKEY="ssh-ed25519 AAAA... ai-ops-mcp" bash init_ops_user.sh
#   # Optional: custom username (default: ops)
#   OPS_USER=ops bash init_ops_user.sh "ssh-ed25519 AAAA... ai-ops-mcp"
# ==============================================================================
set -euo pipefail

OPS_USER="${OPS_USER:-ops}"
PUBKEY="${1:-${OPS_PUBKEY:-}}"

if [[ "${EUID}" -ne 0 ]]; then
    echo "[ERROR] 请以 root 身份运行此脚本。" >&2
    exit 1
fi

if [[ -z "${PUBKEY}" || ! "${PUBKEY}" =~ ^ssh-(ed25519|rsa)[[:space:]] ]]; then
    echo "[ERROR] 请提供有效的 SSH 公钥作为第一个参数或 OPS_PUBKEY 环境变量。" >&2
    echo "示例: bash $0 \"ssh-ed25519 AAAA... ai-ops-mcp\"" >&2
    exit 1
fi

echo "==> [1/4] 检查并创建运维账号: ${OPS_USER}"
if ! id "${OPS_USER}" >/dev/null 2>&1; then
    useradd -m -s /bin/bash "${OPS_USER}"
    echo "    已创建用户: ${OPS_USER}"
else
    echo "    用户已存在: ${OPS_USER}"
fi

echo "==> [2/4] 加入只读日志用户组（免 sudo 查日志）"
for grp in systemd-journal adm; do
    if getent group "${grp}" >/dev/null 2>&1; then
        usermod -aG "${grp}" "${OPS_USER}"
        echo "    已加入组: ${grp}"
    fi
done

echo "==> [3/4] 部署 SSH 公钥并收紧目录权限"
HOME_DIR="$(getent passwd "${OPS_USER}" | cut -d: -f6)"
SSH_DIR="${HOME_DIR}/.ssh"
AUTH_KEYS="${SSH_DIR}/authorized_keys"

mkdir -p "${SSH_DIR}"
touch "${AUTH_KEYS}"
if ! grep -Fqx "${PUBKEY}" "${AUTH_KEYS}"; then
    echo "${PUBKEY}" >> "${AUTH_KEYS}"
    echo "    已写入公钥到 ${AUTH_KEYS}"
else
    echo "    公钥已存在，跳过重复写入"
fi
chmod 700 "${SSH_DIR}"
chmod 600 "${AUTH_KEYS}"
chown -R "${OPS_USER}:${OPS_USER}" "${SSH_DIR}"

echo "==> [4/4] 配置最小化只读 sudo 白名单 (/etc/sudoers.d/${OPS_USER}-readonly)"
if ! command -v visudo >/dev/null 2>&1; then
    echo "    未检测到 visudo，尝试安装 sudo..."
    if command -v apt-get >/dev/null 2>&1; then
        apt-get update -qq && apt-get install -y -qq sudo
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y -q sudo
    elif command -v yum >/dev/null 2>&1; then
        yum install -y -q sudo
    else
        echo "[ERROR] 无法自动安装 sudo，请手动安装后重试。" >&2
        exit 1
    fi
fi

SYSTEMCTL="$(command -v systemctl || true)"
JOURNALCTL="$(command -v journalctl || true)"
SS_BIN="$(command -v ss || true)"
DOCKER="$(command -v docker || true)"

CMDS=()
[[ -n "${SYSTEMCTL}" ]] && CMDS+=("${SYSTEMCTL} status *" "${SYSTEMCTL} list-units *" "${SYSTEMCTL} is-active *")
[[ -n "${JOURNALCTL}" ]] && CMDS+=("${JOURNALCTL} *")
[[ -n "${SS_BIN}" ]] && CMDS+=("${SS_BIN} *")
[[ -n "${DOCKER}" ]] && CMDS+=("${DOCKER} ps *" "${DOCKER} logs *" "${DOCKER} stats --no-stream *" "${DOCKER} inspect *")

if [[ "${#CMDS[@]}" -eq 0 ]]; then
    echo "[WARN] 未检测到可配置的只读诊断命令，跳过 sudoers 配置。"
else
    JOINED="$(IFS=,; echo "${CMDS[*]}" | sed 's/,/, /g')"
    TMP_FILE="$(mktemp /tmp/${OPS_USER}-readonly.XXXXXX)"
    trap 'rm -f "${TMP_FILE}"' EXIT

    cat <<EOF > "${TMP_FILE}"
# Minimal read-only diagnostic commands for ${OPS_USER} (NOEXEC prevents pager shell escape)
${OPS_USER} ALL=(root) NOPASSWD: NOEXEC: ${JOINED}
EOF

    visudo -cf "${TMP_FILE}"
    install -m 440 -o root -g root "${TMP_FILE}" "/etc/sudoers.d/${OPS_USER}-readonly"
    echo "    已校验并写入 /etc/sudoers.d/${OPS_USER}-readonly"
fi

echo ""
echo "============================================================"
echo " 初始化完成！"
echo " 用户信息: $(id "${OPS_USER}")"
echo " 授权文件: /etc/sudoers.d/${OPS_USER}-readonly"
echo "============================================================"
