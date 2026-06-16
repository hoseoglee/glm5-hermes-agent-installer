#!/usr/bin/env bash
# 단계 3 — NousResearch hermes-agent 설치 + 로컬 GLM-5(Ollama) 연결 config 배치
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
. "$HERE/common.sh"

require_linux

# 1) hermes-agent 설치 (공식 스크립트 — uv/python/node 등 추가 도구 자동 처리)
if have hermes; then
  ok "hermes 이미 설치됨: $(hermes --version 2>/dev/null | head -1 || echo '버전미상')"
else
  log "hermes-agent 공식 설치 스크립트 실행"
  curl -fsSL "$HERMES_INSTALL_URL" | bash
  # 설치 직후 PATH 반영 (~/.local/bin 등)
  export PATH="$HOME/.local/bin:$HOME/.hermes/bin:$PATH"
  have hermes || warn "hermes 명령이 PATH 에 아직 없음 — 새 셸에서 'source ~/.bashrc' 후 사용"
fi

# 2) 로컬 모델 연결 config 작성 (Ollama OpenAI 호환 endpoint)
AGENT_MODEL="$GLM_MODEL"
[ -r "$HERE/../.agent-model" ] && AGENT_MODEL="$(cat "$HERE/../.agent-model")"

CFG_DIR="$HOME/.hermes"
mkdir -p "$CFG_DIR"
CFG="$CFG_DIR/config.yaml"
TEMPLATE="$HERE/../config/config.yaml"

if [ -f "$CFG" ]; then
  cp -a "$CFG" "$CFG.bak.$(date +%s)"
  warn "기존 $CFG 발견 → 백업 후 갱신"
fi

# 템플릿의 플레이스홀더 치환
sed -e "s|__MODEL__|$AGENT_MODEL|g" \
    -e "s|__BASE_URL__|$OLLAMA_HOST_URL/v1|g" \
    "$TEMPLATE" > "$CFG"

ok "hermes 로컬 연결 config 작성: $CFG  (model=$AGENT_MODEL, base_url=$OLLAMA_HOST_URL/v1)"
ok "단계 3 (hermes-agent) 완료"
