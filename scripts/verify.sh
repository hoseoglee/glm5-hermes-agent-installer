#!/usr/bin/env bash
# 단계 4 — e2e 점검: Ollama 응답 + GLM-5 추론 1회 + hermes 설치 확인
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
. "$HERE/common.sh"

fail=0

log "1) Ollama 서비스 응답 확인"
if curl -fsS "$OLLAMA_HOST_URL/api/version" >/dev/null 2>&1; then ok "Ollama up"; else warn "Ollama 미응답"; fail=1; fi

AGENT_MODEL="$GLM_MODEL"
[ -r "$HERE/../.agent-model" ] && AGENT_MODEL="$(cat "$HERE/../.agent-model")"

log "2) 모델 존재 확인: $AGENT_MODEL"
if ollama list 2>/dev/null | awk '{print $1}' | grep -qx "$AGENT_MODEL"; then
  ok "모델 적재됨: $AGENT_MODEL"
else
  warn "모델 목록에 $AGENT_MODEL 없음 (pull/create 미완?)"; fail=1
fi

log "3) GLM-5 추론 1회 (간단 프롬프트)"
if RESP="$(ollama run "$AGENT_MODEL" 'Reply with exactly: OK' 2>/dev/null | head -c 200)"; then
  if [ -n "$RESP" ]; then ok "추론 응답 수신: $(printf '%s' "$RESP" | tr '\n' ' ')"; else warn "빈 응답"; fail=1; fi
else
  warn "추론 실행 실패"; fail=1
fi

log "4) hermes CLI 설치 확인"
if have hermes || [ -x "$HOME/.local/bin/hermes" ]; then ok "hermes 설치됨"; else warn "hermes 미발견 (새 셸에서 PATH 반영 필요할 수 있음)"; fi

log "5) hermes config 확인"
if [ -f "$HOME/.hermes/config.yaml" ]; then ok "config 존재: ~/.hermes/config.yaml"; else warn "config 없음"; fail=1; fi

echo
if [ "$fail" -eq 0 ]; then
  ok "검증 통과 — 'hermes' 실행 후 로컬 GLM-5 에이전트 사용 가능"
else
  warn "일부 항목 실패 — 위 경고 확인. 모델 미pull 이면 'bash scripts/20-glm5.sh' 재실행"
  exit 1
fi
