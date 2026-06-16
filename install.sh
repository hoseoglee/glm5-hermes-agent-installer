#!/usr/bin/env bash
# GLM-5 + Nous hermes-agent 우분투 원클릭 설치 오케스트레이터
#
# 사용:
#   bash install.sh                 # 전체 (deps → ollama → glm5 → hermes-agent → verify)
#   GLM_MODEL=glm5:air bash install.sh   # 모델 태그 오버라이드
#   bash install.sh --skip-model    # 모델 pull 건너뛰기 (런타임+에이전트만)
#   bash install.sh --only deps     # 특정 단계만 (deps|ollama|glm5|hermes|verify)
#
# curl 원라이너:
#   curl -fsSL https://raw.githubusercontent.com/hoseoglee/glm5-hermes-agent-installer/main/install.sh | bash
set -euo pipefail

# repo 를 curl|bash 로 받은 경우 자체 clone, 로컬 실행이면 그 디렉토리 사용
REPO_GIT="https://github.com/hoseoglee/glm5-hermes-agent-installer.git"

if [ -f "${BASH_SOURCE[0]:-}" ] && [ -d "$(dirname "${BASH_SOURCE[0]}")/scripts" ]; then
  ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
else
  # 파이프 실행 — repo 를 임시로 clone
  ROOT="$(mktemp -d)/glm5-hermes-agent-installer"
  echo "[glm5-hermes] repo clone → $ROOT"
  command -v git >/dev/null 2>&1 || { echo "git 필요 — 'sudo apt-get install -y git' 후 재시도"; exit 1; }
  git clone --depth 1 "$REPO_GIT" "$ROOT"
fi

cd "$ROOT"
# shellcheck source=scripts/common.sh
. "$ROOT/scripts/common.sh"

SKIP_MODEL=0
ONLY=""
while [ $# -gt 0 ]; do
  case "$1" in
    --skip-model) SKIP_MODEL=1 ;;
    --only) ONLY="${2:-}"; shift ;;
    -h|--help) sed -n '2,20p' "$ROOT/install.sh"; exit 0 ;;
    *) warn "알 수 없는 인자: $1" ;;
  esac
  shift
done

run_step() { log ">>> $1"; bash "$ROOT/scripts/$2"; }

if [ -n "$ONLY" ]; then
  case "$ONLY" in
    deps)   run_step "의존성"      "00-deps.sh" ;;
    ollama) run_step "Ollama"      "10-ollama.sh" ;;
    glm5)   run_step "GLM-5"       "20-glm5.sh" ;;
    hermes) run_step "hermes-agent" "30-hermes-agent.sh" ;;
    verify) run_step "검증"        "verify.sh" ;;
    *) die "--only 값은 deps|ollama|glm5|hermes|verify 중 하나" ;;
  esac
  exit 0
fi

log "=== GLM-5 + Nous hermes-agent 설치 시작 (model=$GLM_MODEL) ==="
run_step "단계0 의존성"        "00-deps.sh"
run_step "단계1 Ollama"        "10-ollama.sh"
if [ "$SKIP_MODEL" -eq 0 ]; then
  run_step "단계2 GLM-5 모델"  "20-glm5.sh"
else
  warn "--skip-model → GLM-5 pull 생략"
fi
run_step "단계3 hermes-agent"  "30-hermes-agent.sh"
run_step "단계4 검증"          "verify.sh"

ok "=== 설치 완료 ==="
log "새 셸을 열거나 'source ~/.bashrc' 후 'hermes' 실행 → 로컬 GLM-5 에이전트 사용"
