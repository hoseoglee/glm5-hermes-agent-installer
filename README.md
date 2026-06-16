# glm5-hermes-agent-installer

우분투(Ubuntu/Debian 계열)에 **GLM-5**(Zhipu, 로컬 LLM)와 **Nous [hermes-agent](https://github.com/NousResearch/hermes-agent)**(provider-agnostic 자율 에이전트 프레임워크)를 한 번에 설치하는 스크립트 모음입니다. GLM-5 를 Ollama 로 구동하고, hermes-agent 가 그 로컬 모델을 OpenAI 호환 endpoint 로 사용하도록 연결합니다.

> **"바이너리"란?** 이 설치기는 모델을 직접 컴파일하지 않습니다. **Ollama 런타임 바이너리** + **GLM-5 GGUF 모델 바이너리**(자동 다운로드)를 설치·구성하는 방식으로 "실행 가능한 바이너리 구성"을 제공합니다. 가장 견고하고 재현성이 높은 경로입니다.

## ⚡ 빠른 시작

```bash
# 1) 원라이너 (repo 자동 clone 후 전체 설치)
curl -fsSL https://raw.githubusercontent.com/hoseoglee/glm5-hermes-agent-installer/main/install.sh | bash

# 2) 또는 clone 후 실행
git clone https://github.com/hoseoglee/glm5-hermes-agent-installer.git
cd glm5-hermes-agent-installer
bash install.sh
```

설치 후 새 셸에서:

```bash
source ~/.bashrc
hermes            # 로컬 GLM-5 에이전트 시작
```

## 무엇이 설치되나

| 단계 | 스크립트 | 내용 |
|---|---|---|
| 0 | `scripts/00-deps.sh` | curl·git·build-essential·ripgrep·ffmpeg·jq + **Python 3.11+**(필요 시 deadsnakes) + **Node.js LTS** |
| 1 | `scripts/10-ollama.sh` | **Ollama 런타임 바이너리** 설치 + 서비스 기동 + GPU 감지 |
| 2 | `scripts/20-glm5.sh` | **GLM-5 모델 pull** + 에이전트용 **64K 컨텍스트 파생 모델**(`<model>-agent`) 생성 |
| 3 | `scripts/30-hermes-agent.sh` | **hermes-agent 설치**(공식 스크립트) + 로컬 모델 연결 `~/.hermes/config.yaml` 배치 |
| 4 | `scripts/verify.sh` | e2e 점검 — Ollama 응답·모델 적재·추론 1회·hermes·config |

## 옵션

```bash
GLM_MODEL=glm5:air bash install.sh    # 모델 태그 오버라이드(경량 변형 등)
GLM_CTX=32768       bash install.sh    # 에이전트 컨텍스트 32K로(메모리 부족 시)
bash install.sh --skip-model           # 런타임+에이전트만, 모델 pull 생략
bash install.sh --only ollama          # 단계 하나만 (deps|ollama|glm5|hermes|verify)
```

환경변수: `GLM_MODEL`(기본 `glm5`), `GLM_CTX`(기본 `65536`), `OLLAMA_HOST_URL`(기본 `http://localhost:11434`).

## ⚠️ 하드웨어 현실 — 모델 선택

**GLM-5 계열은 744B(MoE) 거대 모델**입니다. 풀모델은 데이터센터급 메모리가 필요하고, 2-bit 양자화 GGUF 도 **~241GB VRAM/통합메모리**를 요구합니다. 일반 PC·8GB GPU 에서는 **풀 GLM-5 가 동작하지 않습니다.**

| 환경 | 권장 |
|---|---|
| 데이터센터 / 다중 GPU / 대용량 통합메모리(≥256GB) | `GLM_MODEL=glm5` (풀모델 또는 고bit 양자화) |
| 워크스테이션(24~48GB VRAM) | GLM-5 의 경량/Air 변형 또는 저bit 양자화 GGUF |
| 일반 PC / 8GB GPU | GLM-5 풀모델 비현실적 → **소형 에이전트 모델 권장** (예: `GLM_MODEL=qwen2.5-coder:7b`) |

> hermes-agent 의 에이전트(툴콜) 용도엔 **툴콜 지원 + 64K 컨텍스트**가 핵심입니다. 모델이 너무 작으면(≤9B) 툴콜이 불안정해 에이전트로 부적합할 수 있습니다. 자세한 배경은 [hermes-agent 로컬 LLM 가이드](https://hermes-agent.nousresearch.com/docs/guides/local-ollama-setup) 참고.

설치 전 사용 가능한 GLM 태그 확인:

```bash
ollama run glm5            # 태그/가용성 확인
# 또는 https://ollama.com/library/glm5
```

## 제거

```bash
bash uninstall.sh          # 파생 모델 제거 (config·본체 보존)
bash uninstall.sh --purge  # Ollama 본체까지 제거 시도
```

## 요구 사항

- Ubuntu/Debian 계열, x86_64(권장) 또는 aarch64
- `sudo` 권한 (패키지·런타임 설치)
- 디스크: 모델 크기에 따라 수십 GB ~ 수백 GB
- (선택) NVIDIA GPU + 드라이버 — 없으면 CPU 추론(느림)

## 라이선스

MIT — `LICENSE` 참고. GLM-5(모델 라이선스)와 hermes-agent(각자 라이선스)는 본 설치기와 별개로 각 프로젝트의 라이선스를 따릅니다.

## 참고

- [NousResearch/hermes-agent](https://github.com/NousResearch/hermes-agent)
- [Ollama](https://ollama.com) / [GLM-5 라이브러리](https://ollama.com/library/glm5)
- [hermes-agent 로컬 Ollama 셋업 가이드](https://hermes-agent.nousresearch.com/docs/guides/local-ollama-setup)
