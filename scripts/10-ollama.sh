#!/usr/bin/env bash
# 단계 1 — Ollama 런타임(바이너리) 설치 + 서비스 기동 + GPU 감지
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
. "$HERE/common.sh"

require_linux

if have ollama; then
  ok "Ollama 이미 설치됨: $(ollama --version 2>/dev/null | head -1)"
else
  log "Ollama 공식 설치 스크립트 실행 (런타임 바이너리 + systemd 서비스)"
  curl -fsSL https://ollama.com/install.sh | sh
  have ollama || die "Ollama 설치 실패 — https://ollama.com/download 수동 확인"
  ok "Ollama 설치 완료: $(ollama --version 2>/dev/null | head -1)"
fi

# 서비스 기동 보장 (systemd 있으면 enable+start, 없으면 백그라운드 serve)
ensure_ollama_up() {
  for _ in $(seq 1 30); do
    if curl -fsS "$OLLAMA_HOST_URL/api/version" >/dev/null 2>&1; then return 0; fi
    sleep 1
  done
  return 1
}

if curl -fsS "$OLLAMA_HOST_URL/api/version" >/dev/null 2>&1; then
  ok "Ollama 서비스 응답 중 ($OLLAMA_HOST_URL)"
elif have systemctl && systemctl list-unit-files 2>/dev/null | grep -q '^ollama\.service'; then
  log "systemd 로 ollama 서비스 활성화"
  $SUDO systemctl enable --now ollama || true
  ensure_ollama_up && ok "Ollama 서비스 기동됨" || die "Ollama 서비스 응답 없음"
else
  warn "systemd ollama.service 없음 → 백그라운드 serve 기동"
  nohup ollama serve >/tmp/ollama-serve.log 2>&1 &
  ensure_ollama_up && ok "Ollama serve 기동됨 (로그: /tmp/ollama-serve.log)" || die "Ollama serve 응답 없음"
fi

# GPU 감지 (정보성)
if have nvidia-smi; then
  VRAM="$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>/dev/null | head -1 || echo '?')"
  ok "NVIDIA GPU 감지 — VRAM ${VRAM}MB. (GLM-5 풀모델엔 한참 부족할 수 있음 — README 하드웨어 표 참고)"
else
  warn "NVIDIA GPU 미감지 — CPU 추론. 대형 모델은 매우 느림(응답당 수십 초~분)"
fi

ok "단계 1 (Ollama) 완료"
