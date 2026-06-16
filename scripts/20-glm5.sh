#!/usr/bin/env bash
# 단계 2 — GLM-5 모델(바이너리/GGUF) pull + 에이전트용 64K 컨텍스트 Modelfile 재생성
#
# 왜 64K 재생성? hermes-agent 는 시스템 프롬프트 + 70개 스킬 툴 스키마로 토큰을 먼저
# 크게 소비한다. Ollama 기본 num_ctx(2K~)로는 에이전트가 즉시 깨지므로 num_ctx 를 키운
# 파생 모델(<model>-agent)을 만들어 그걸 hermes 가 쓰게 한다.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
. "$HERE/common.sh"

require_linux
have ollama || die "Ollama 미설치 — 먼저 10-ollama.sh 실행"
curl -fsS "$OLLAMA_HOST_URL/api/version" >/dev/null 2>&1 || die "Ollama 서비스 미응답 — 10-ollama.sh 재실행"

log "GLM-5 모델 pull: '$GLM_MODEL'  (대형 모델이면 수십 분 + 대용량 디스크 소요)"
warn "GLM-5 는 744B(MoE) 거대 모델 계열입니다. 풀모델은 고사양 필요 — 8GB GPU/일반 PC면"
warn "  GLM_MODEL 을 경량/양자화 변형으로 오버라이드하세요 (README '모델 선택' 표 참고)."
if ! ollama pull "$GLM_MODEL"; then
  warn "모델 pull 실패: '$GLM_MODEL'."
  warn "공식 레지스트리가 차단된 제한망이면 오프라인 반입 경로를 쓰세요:"
  warn "  1) 차단 없는 호스트: bash scripts/offline/fetch-model.sh   (HF_ENDPOINT 미러 지원)"
  warn "  2) 사내 호스트:     bash scripts/offline/import-gguf.sh <gguf>"
  die "태그 확인: 'ollama run glm5' / https://ollama.com/library/glm5 — 또는 위 오프라인 경로"
fi
ok "모델 pull 완료: $GLM_MODEL"

# 에이전트용 64K 파생 모델 생성 (idempotent)
AGENT_MODEL="$(printf '%s' "$GLM_MODEL" | tr -c 'a-zA-Z0-9._-' '_')-agent"
TMP_MF="$(mktemp)"
trap 'rm -f "$TMP_MF"' EXIT
cat > "$TMP_MF" <<EOF
FROM $GLM_MODEL
PARAMETER num_ctx $GLM_CTX
EOF

log "에이전트용 파생 모델 생성: $AGENT_MODEL (num_ctx=$GLM_CTX)"
if ollama create "$AGENT_MODEL" -f "$TMP_MF"; then
  ok "파생 모델 생성 완료: $AGENT_MODEL"
  printf '%s\n' "$AGENT_MODEL" > "$HERE/../.agent-model"   # 다음 단계가 읽음
else
  warn "파생 모델 생성 실패 — 원본 '$GLM_MODEL' 을 그대로 사용 (컨텍스트 부족 위험)"
  printf '%s\n' "$GLM_MODEL" > "$HERE/../.agent-model"
fi

ok "단계 2 (GLM-5) 완료"
