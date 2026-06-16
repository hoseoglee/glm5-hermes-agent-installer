#!/usr/bin/env bash
# 공통 헬퍼 — 모든 단계 스크립트가 source 한다.
# 색 로그, sudo 래퍼, 명령 존재 확인, 배포판/아키텍처 가드.
set -euo pipefail

# ── 로그 ───────────────────────────────────────────────
_c() { printf '\033[%sm' "$1"; }
log()  { printf '%s[glm5-hermes]%s %s\n' "$(_c '1;36')" "$(_c 0)" "$*"; }
ok()   { printf '%s[ok]%s %s\n'  "$(_c '1;32')" "$(_c 0)" "$*"; }
warn() { printf '%s[warn]%s %s\n' "$(_c '1;33')" "$(_c 0)" "$*" >&2; }
die()  { printf '%s[err]%s %s\n'  "$(_c '1;31')" "$(_c 0)" "$*" >&2; exit 1; }

have() { command -v "$1" >/dev/null 2>&1; }

# ── sudo: root 면 그대로, 아니면 sudo, sudo 없으면 실패 안내 ──
# (SUDO 는 이 파일을 source 하는 단계 스크립트들이 사용 — export 로 공유)
SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  if have sudo; then SUDO="sudo"; else die "root 아님 + sudo 없음 — root 로 실행하거나 sudo 설치 필요"; fi
fi
export SUDO

# ── 환경 가드 ──────────────────────────────────────────
require_linux() {
  [ "$(uname -s)" = "Linux" ] || die "Linux 전용 스크립트입니다 (감지: $(uname -s))"
}

require_ubuntu_like() {
  if [ -r /etc/os-release ]; then
    . /etc/os-release
    case "${ID:-}${ID_LIKE:-}" in
      *ubuntu*|*debian*) ok "배포판: ${PRETTY_NAME:-unknown}" ;;
      *) warn "Ubuntu/Debian 계열이 아닙니다 (${PRETTY_NAME:-unknown}) — apt 단계가 실패할 수 있음" ;;
    esac
  else
    warn "/etc/os-release 없음 — 배포판 확인 불가"
  fi
}

arch() { uname -m; }   # x86_64 / aarch64

# 설정값 (환경변수로 오버라이드 가능)
: "${GLM_MODEL:=glm5}"                 # Ollama 모델 태그 (예: glm5, glm5:air, hf.co/unsloth/GLM-5-GGUF:Q2_K)
: "${GLM_CTX:=65536}"                  # 에이전트용 컨텍스트 (64K). 메모리 부족 시 32768 권장
: "${OLLAMA_HOST_URL:=http://localhost:11434}"
: "${HERMES_INSTALL_URL:=https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh}"
# 제한망(사내) 우회용 — offline 스크립트가 참조. HF_ENDPOINT 설정 시 HF 미러로 라우팅.
: "${HF_ENDPOINT:=}"                    # 예: https://hf-mirror.com (비우면 공식 huggingface.co)
export GLM_MODEL GLM_CTX OLLAMA_HOST_URL HERMES_INSTALL_URL HF_ENDPOINT
