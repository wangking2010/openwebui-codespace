#!/usr/bin/env bash
# 只在 Codespace 首次创建时运行一次：安装 Bun、写入号池配置、生成密钥。
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"
echo "[setup] workspace = $ROOT"

# 1) 安装 Bun（号池的推理车道需要它）
if [ ! -x "$HOME/.bun/bin/bun" ]; then
  echo "[setup] 安装 Bun..."
  curl -fsSL https://bun.sh/install | bash
else
  echo "[setup] Bun 已存在，跳过"
fi
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
bun --version

# 2) 拉取号池源码（固定到已验证的版本，不随上游变动）
if [ ! -f "$ROOT/ofm/packages/standalone/cli.mjs" ]; then
  echo "[setup] 拉取号池源码..."
  git clone --depth 1 https://github.com/Ebony-Vinyl/dsh-our-free-model.git "$ROOT/ofm" || {
    echo "[setup] 浅克隆失败，尝试完整克隆后切到固定版本..."
    rm -rf "$ROOT/ofm"
    git clone https://github.com/Ebony-Vinyl/dsh-our-free-model.git "$ROOT/ofm"
    git -C "$ROOT/ofm" checkout f0c9931fdcb121a7979aee99f8080b1902698d20
  }
else
  echo "[setup] 号池源码已存在，跳过"
fi

# 3) 写入号池配置（forwardKey 固定，便于 Open WebUI 连接）
mkdir -p "$ROOT/runtime/ofm-data"
cat > "$ROOT/runtime/ofm-data/settings.json" <<'JSON'
{
  "forwardKey": "ofm-codespace-2026",
  "managementKey": "ofm-mgmt-codespace-2026",
  "standaloneLanEnabled": true,
  "standaloneLanPort": 18901,
  "standaloneLanKey": "ofm-lan-cs-2026"
}
JSON
echo "[setup] 号池配置已写入（本机 18900 / LAN 18901）"

# 4) 生成固定的 WebUI 密钥（存 workspace， Codespace 重建后仍可复用）
if [ ! -f "$ROOT/runtime/webui-secret" ]; then
  openssl rand -hex 32 > "$ROOT/runtime/webui-secret"
fi
echo "[setup] WebUI 密钥就绪"

# 5) 确保启动脚本可执行
chmod +x "$ROOT/.devcontainer/start.sh" 2>/dev/null || true
echo "[setup] 完成。首次启动请看 .devcontainer/start.sh 的输出。"
