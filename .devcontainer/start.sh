#!/usr/bin/env bash
# Codespace 每次启动（含唤醒）时运行：拉起号池 + Open WebUI。
# 幂等：已在跑的就不重复启动。日志写入 workspace，方便排查。
set -uo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"
LOG="$ROOT/runtime"
mkdir -p "$LOG"

export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
export OUR_FREE_MODEL_BUN="$HOME/.bun/bin/bun"

# Codespace 在境外，直连上游即可；若个别车道连不上可放开下面两行指向代理
# export HTTPS_PROXY="http://127.0.0.1:7890"
# export HTTP_PROXY="http://127.0.0.1:7890"

OFM_KEY="ofm-codespace-2026"      # 本机 API（18900），仅健康检查用
LAN_KEY="ofm-lan-cs-2026"         # LAN 中继（18901），给 Open WebUI 用

echo "[start] ===== $(date) ====="

# ---------- 1) 号池 standalone（监听 18900，仅本机可访问）----------
if curl -s --noproxy '*' -m 3 "http://127.0.0.1:18900/v1/models" -H "Authorization: Bearer $OFM_KEY" >/dev/null 2>&1; then
  echo "[start] 号池已在运行"
else
  echo "[start] 启动号池（本机 18900 + LAN 18901）..."
  cd "$ROOT/ofm"
  nohup node packages/standalone/cli.mjs --port 18900 \
    --data-dir "$ROOT/runtime/ofm-data" > "$LOG/ofm.log" 2>&1 &
  cd "$ROOT"
  # 等最多 60 秒（LAN 18901 也要起来）
  for i in $(seq 1 60); do
    if curl -s --noproxy '*' -m 2 "http://127.0.0.1:18901/v1/models" -H "Authorization: Bearer $LAN_KEY" >/dev/null 2>&1; then
      echo "[start] 号池已就绪（${i}s，LAN 18901 可连）"
      break
    fi
    sleep 1
  done
fi

# ---------- 2) Open WebUI（Docker，监听 8080 对外）----------
if docker ps --format '{{.Names}}' 2>/dev/null | grep -q '^open-webui$'; then
  echo "[start] Open WebUI 容器已在运行"
else
  echo "[start] 启动 Open WebUI 容器..."
  SECRET=$(cat "$ROOT/runtime/webui-secret" 2>/dev/null || openssl rand -hex 32)
  docker rm -f open-webui >/dev/null 2>&1 || true
  docker run -d --name open-webui \
    -p 8080:8080 \
    --add-host=host.docker.internal:host-gateway \
    -v "$ROOT/runtime/webui-data:/app/backend/data" \
    -e WEBUI_SECRET_KEY="$SECRET" \
    -e OPENAI_API_BASE_URL="http://host.docker.internal:18901/v1" \
    -e OPENAI_API_KEY="$LAN_KEY" \
    -e ENABLE_SIGNUP="true" \
    -e DEFAULT_USER_ROLE="pending" \
    -e WEBUI_NAME="椋羽 AI" \
    --restart unless-stopped \
    ghcr.io/open-webui/open-webui:slim
  echo "[start] 等待 Open WebUI 启动（首次拉镜像约 1-3 分钟）..."
  for i in $(seq 1 180); do
    if curl -s --noproxy '*' -m 2 -o /dev/null "http://127.0.0.1:8080/health" 2>/dev/null; then
      echo "[start] Open WebUI 已就绪（${i}s）"
      break
    fi
    sleep 1
  done
fi

echo "[start] 号池模型数: $(curl -s --noproxy '*' -m 5 http://127.0.0.1:18901/v1/models -H "Authorization: Bearer $LAN_KEY" | grep -o '"id"' | wc -l)"
echo "[start] 全部完成。Open WebUI → http://localhost:8080"
