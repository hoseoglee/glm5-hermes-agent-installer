#!/usr/bin/env bash
# [차단 없는 호스트에서 실행] GLM-5 GGUF 를 다운로드해 오프라인 반입용으로 모은다.
#
# 공식 경로(ollama.com / huggingface.co)가 사내에서 막힌 경우의 우회:
#   - 집/외부의 차단 없는 머신에서 이 스크립트로 받아 외장하드·승인 전송채널로 옮긴 뒤
#     사내에서 import-gguf.sh 로 Ollama 에 적재한다 (air-gap 표준).
#   - HF 가 막히고 미러만 열린 환경이면 HF_ENDPOINT 로 미러 라우팅.
#
# 사용:
#   bash fetch-model.sh                                  # 기본: unsloth/GLM-5-GGUF 2-bit
#   HF_REPO=unsloth/GLM-5.1-GGUF QUANT='*UD-Q2_K_XL*' bash fetch-model.sh
#   HF_ENDPOINT=https://hf-mirror.com bash fetch-model.sh   # HF 미러 경유
#   OUT=/mnt/usb/glm5 bash fetch-model.sh                # 외장하드로 바로
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../common.sh
. "$HERE/../common.sh"

: "${HF_REPO:=unsloth/GLM-5-GGUF}"      # GGUF 양자화 배포처 (unsloth/ubergarm 등)
: "${QUANT:=*UD-Q2_K_XL*}"             # 받을 quant 패턴. 더 작게: '*IQ1_*' / 더 정확: '*Q4_K_M*'
: "${OUT:=./GLM-5-GGUF}"               # 저장 디렉토리
: "${HF_ENDPOINT:=}"                   # 비우면 공식, 설정 시 미러(예: https://hf-mirror.com)

log "다운로드 도구(huggingface_hub + hf_transfer) 확인/설치"
if ! have hf && ! python3 -c 'import huggingface_hub' 2>/dev/null; then
  python3 -m pip install -U --quiet huggingface_hub hf_transfer || \
    die "huggingface_hub 설치 실패 — python3-pip 필요 (sudo apt-get install -y python3-pip)"
fi

export HF_HUB_ENABLE_HF_TRANSFER=1     # 대용량 가속(중단 시 resume 지원)
[ -n "$HF_ENDPOINT" ] && { export HF_ENDPOINT; ok "HF 미러 사용: $HF_ENDPOINT"; }

mkdir -p "$OUT"
log "다운로드: repo=$HF_REPO quant='$QUANT' → $OUT  (대용량·재개 가능)"
# hf CLI 우선, 없으면 python 모듈
if have hf; then
  hf download "$HF_REPO" --include "$QUANT" --local-dir "$OUT"
else
  python3 - "$HF_REPO" "$QUANT" "$OUT" <<'PY'
import sys
from huggingface_hub import snapshot_download
repo, pat, out = sys.argv[1], sys.argv[2], sys.argv[3]
snapshot_download(repo_id=repo, allow_patterns=[pat], local_dir=out, resume_download=True)
print("done:", out)
PY
fi

echo
ok "다운로드 완료 → $OUT"
log "받은 GGUF 파일:"
find "$OUT" -name '*.gguf' -printf '  %p  (%s bytes)\n' 2>/dev/null | head -20 || true
log "무결성용 체크섬 생성(권장): (cd '$OUT' && sha256sum *.gguf > SHA256SUMS)"
log "다음: 이 디렉토리를 사내로 옮긴 뒤 → bash scripts/offline/import-gguf.sh <gguf경로>"
