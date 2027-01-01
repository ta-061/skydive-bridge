# Skydive Bridge 한국어 안내

[English](../README.md) · [日本語](ja.md) · [简体中文](zh.md) · [Español](es.md)

Codex가 Mac의 Skydive에 작업을 보내고 JSON으로 보고를 받는 비공식 실험용 스킬입니다. 별도 GUI는 없으며 Skydive가 현재 보이는 화면을 직접 조작합니다.

![Codex CLI와 테스트 다시 보기(43초)](../.github/media/starhop-codex.gif)

[Codex CLI와 테스트 다시 보기(43초)](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/starhop-codex.mp4) · [실제 실행 녹화(32초)](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/starhop.mp4)

오른쪽 Codex CLI에 요청을 입력하면 왼쪽에서 Skydive가 별 세 개를 모은 이전 녹화가 재생됩니다. Codex가 로컬 Worker에서 300점을 다시 읽고 당시 내보낸 ZIP을 검사합니다. 32초 영상에서는 실제로 요청을 보내고 게임을 조작하는 과정을 볼 수 있습니다.

## Codex에서 설치하기

> https://github.com/ta-061/skydive-bridge 의 INSTALL.md에 따라 기존 스킬을 덮어쓰지 않고 설치해 주세요. Skydive를 열거나 작업을 전송하지 말고 설정만 확인해 주세요.

[INSTALL.md](../INSTALL.md) · [Demo](../examples/QuoteLab)

## 전송 없이 미리 보기

macOS 26 이상과 Xcode 또는 Apple 명령줄 도구가 필요합니다. 프로젝트 폴더에서 다음 명령을 실행합니다.

```sh
./tests/run.sh
SKYDIVE_LANG=ko skills/skydive-bridge/scripts/bridge preview <<'TASK'
계산기에서 246 + 137을 계산하고 결과만 보고하세요. 다른 앱은 사용하지 마세요.
TASK
```

처음 실행하면 Swift 코드를 로컬에서 빌드합니다. 미리 보기에서는 앱을 실행하거나 작업 데이터베이스를 조회하거나 요청을 전송하지 않습니다.

## 설치 및 사용

`./install.sh`를 실행합니다. 기본 설치 위치는 `~/.codex/skills/skydive-bridge`이며 기존 폴더를 덮어쓰지 않습니다. Codex에서 새 대화를 열고 다음과 같이 요청합니다.

> $skydive-bridge로 준비 상태만 확인해 주세요. 앱은 실행하지 마세요.

실제 작업을 시작하기 전에 [Skydive 설정](https://help.openai.com/en/articles/20001745-using-skydive-on-mac-and-windows)을 마치고 실행 앱의 손쉬운 사용 권한을 확인한 후 입력란을 엽니다. 민감한 창을 숨기고 마이크 상태를 확인하세요. 작업 중에는 화면을 지켜보세요. 계정 사용량이 차감될 수 있습니다. 이 소스 버전은 보고를 받은 뒤 같은 앱이 대기 중이고 초안이나 다른 작업이 없으면 정상 종료를 시도합니다. 앱을 열어 두려면 `--keep-open`을 사용하세요. 마우스로 인한 일시 정지 시 작업을 다시 보내지 않습니다.

> $skydive-bridge로 계산기에서 246 + 137을 계산하고 결과를 화면에 남겨 주세요. 계산기만 사용하세요.

스킬 폴더에서 `scripts/bridge status`로 상태를 확인합니다. `run`은 표준 입력으로 한 줄을 받아 한 번 전송합니다. 최대 길이는 UTF-16 단위 800개입니다. `run --launch`는 앱 실행도 허용합니다. `reported`가 나오면 실제 화면의 결과가 383인지 확인합니다. 결과가 불확실하면 본인의 작업 ID로 `resume ID`를 실행하고 재전송하지 마세요. 작업이 멈췄는지 확인하고 결과를 검토한 후에만 `release ID --reviewed`로 보류를 해제합니다. 작업 자체가 취소되지는 않습니다.

메시지와 보고 지침은 5개 언어를 지원합니다. 각 언어의 실제 화면 레이블과 전송 동작은 아직 검증되지 않았습니다. 내부 데이터베이스 형식은 변경될 수 있습니다. [보안 안내](../SECURITY.md)를 참고하세요.
