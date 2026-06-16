#!/usr/bin/env bash
# 단계 0 — 시스템 의존성 설치 (hermes-agent 요구: python3.11+, node, ripgrep, ffmpeg, git, curl)
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
. "$HERE/common.sh"

require_linux
require_ubuntu_like

log "APT 패키지 인덱스 갱신"
$SUDO apt-get update -y

log "기본 의존성 설치 (curl git build-essential ripgrep ffmpeg ca-certificates)"
$SUDO apt-get install -y --no-install-recommends \
  curl git build-essential ca-certificates ripgrep ffmpeg jq

# Python 3.11+ — Ubuntu 22.04 는 3.10 이 기본이라 deadsnakes 필요할 수 있음
if have python3; then
  PYV="$(python3 -c 'import sys;print(f"{sys.version_info.major}.{sys.version_info.minor}")')"
else
  PYV="0.0"
fi
need_py=1
case "$PYV" in
  3.1[1-9]|3.[2-9]*) need_py=0 ;;
esac
if [ "$need_py" -eq 1 ]; then
  warn "python $PYV 감지 — hermes-agent 는 3.11+ 필요. python3.11 설치 시도"
  if ! $SUDO apt-get install -y python3.11 python3.11-venv 2>/dev/null; then
    warn "기본 저장소에 python3.11 없음 → deadsnakes PPA 추가"
    $SUDO apt-get install -y software-properties-common
    $SUDO add-apt-repository -y ppa:deadsnakes/ppa
    $SUDO apt-get update -y
    $SUDO apt-get install -y python3.11 python3.11-venv
  fi
  ok "python3.11 설치 완료"
else
  ok "python $PYV — 3.11+ 요건 충족"
fi

# Node.js (hermes-agent CLI 도구체인). 없으면 NodeSource LTS 설치
if have node; then
  ok "node $(node -v) 이미 설치됨"
else
  log "Node.js LTS 설치 (NodeSource)"
  curl -fsSL https://deb.nodesource.com/setup_lts.x | $SUDO -E bash -
  $SUDO apt-get install -y nodejs
  ok "node $(node -v) 설치 완료"
fi

ok "단계 0 (의존성) 완료"
