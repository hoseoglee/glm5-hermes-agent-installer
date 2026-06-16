#!/usr/bin/env bash
# [사내(차단망) 호스트에서 실행] 오프라인 반입한 GGUF 를 Ollama 에 적재 — 인터넷 불필요.
#
# 사용:
#   bash import-gguf.sh /path/to/GLM-5-...-00001-of-0000X.gguf [모델이름]
#   GLM_CTX=32768 bash import-gguf.sh ./GLM-5-GGUF/...gguf glm5-agent
#
# 샤딩된 GGUF 는 '...-00001-of-0000X.gguf'(첫 조각)을 지정하면 Ollama 가 나머지를 자동 인식한다.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../common.sh
. "$HERE/../common.sh"

GGUF="${1:-}"
NAME="${2:-glm5-agent}"
[ -n "$GGUF" ] || die "사용법: import-gguf.sh <gguf파일경로> [모델이름]"
[ -f "$GGUF" ] || die "GGUF 파일 없음: $GGUF"
have ollama || die "Ollama 미설치 — 먼저 'bash scripts/10-ollama.sh' (오프라인이면 Ollama 바이너리도 반입 필요)"
curl -fsS "$OLLAMA_HOST_URL/api/version" >/dev/null 2>&1 || die "Ollama 서비스 미응답 — 10-ollama.sh 로 기동"

GGUF_ABS="$(cd "$(dirname "$GGUF")" && pwd)/$(basename "$GGUF")"
TMP_MF="$(mktemp)"
trap 'rm -f "$TMP_MF"' EXIT
cat > "$TMP_MF" <<EOF
FROM $GGUF_ABS
PARAMETER num_ctx $GLM_CTX
EOF

log "Ollama 모델 생성: $NAME (FROM $GGUF_ABS, num_ctx=$GLM_CTX)"
warn "GLM 계열 GGUF 는 chat template 이 기본 추론과 안 맞을 수 있음 — 툴콜이 이상하면"
warn "  Modelfile 에 TEMPLATE/PARAMETER(stop 등) 를 모델카드 기준으로 보강하세요."
if ollama create "$NAME" -f "$TMP_MF"; then
  ok "import 완료: $NAME"
  printf '%s\n' "$NAME" > "$HERE/../../.agent-model"   # 30-hermes-agent.sh 가 읽어 config 연결
  log "확인: ollama run $NAME 'Reply with OK'"
  log "다음: bash scripts/30-hermes-agent.sh  (이 모델로 hermes config 자동 연결)"
else
  die "import 실패 — 경로/샤드 첫조각 여부 확인"
fi
