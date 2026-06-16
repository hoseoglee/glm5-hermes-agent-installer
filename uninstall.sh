#!/usr/bin/env bash
# 제거 — 파생 모델/이 스크립트가 만든 config 우선 정리. Ollama/hermes 본체 제거는 옵션.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/common.sh
. "$HERE/scripts/common.sh"

PURGE=0
[ "${1:-}" = "--purge" ] && PURGE=1

# 파생 에이전트 모델 제거
if [ -r "$HERE/.agent-model" ] && have ollama; then
  AM="$(cat "$HERE/.agent-model")"
  log "파생 모델 제거: $AM"
  ollama rm "$AM" 2>/dev/null || warn "모델 제거 실패(이미 없음?)"
fi

# hermes config (이 스크립트가 만든 것) — 백업본은 남김
if [ -f "$HOME/.hermes/config.yaml" ]; then
  warn "$HOME/.hermes/config.yaml 은 보존합니다 (수동 삭제하세요). 백업: $HOME/.hermes/config.yaml.bak.*"
fi

if [ "$PURGE" -eq 1 ]; then
  warn "--purge: Ollama 본체 + 모든 모델 제거 시도"
  $SUDO systemctl disable --now ollama 2>/dev/null || true
  $SUDO rm -f /usr/local/bin/ollama /usr/bin/ollama 2>/dev/null || true
  $SUDO rm -rf /usr/share/ollama 2>/dev/null || true
  warn "GLM-5 모델 데이터(~/.ollama)는 용량이 크니 직접 확인 후 삭제: rm -rf ~/.ollama/models"
  warn "hermes-agent 제거는 공식 안내 참고: ~/.hermes 디렉토리 삭제"
fi

ok "제거 루틴 완료"
