# Franka NUC

FR3와 Robotiq 2F-85를 제어하는 NUC용 코드입니다. 워크스테이션에서는 이 서버를 실행하지 않습니다.

1. [설치와 설정](docs/install.md)에서 의존성과 장비 정보를 확인합니다.
2. [설치 후 사용법](docs/use.md)에서 서버 시작과 종료 순서를 확인합니다.
3. [소스와 빌드 정보](docs/reference.md)에서 커밋과 컴파일 예시를 확인합니다.

이 저장소는 기존 연구실 시스템에서 분리한 버전입니다. 새 장비에서의 설치와 실기 검증은 남아 있습니다.

## 새 NUC 설치 순서

먼저 **Wi-Fi 또는 인터넷이 되는 유선 LAN**에 연결합니다. 유선 인터넷을 사용하면 다른 포트를 로봇망에 할당합니다. USB 장치와 계정을 config.yaml에 입력한 뒤 `./install.sh --full`을 실행합니다. 다운로드와 빌드가 끝나면 SSH 서버, 실시간 커널, 로봇 전용 유선망 순서로 설치 여부를 묻습니다. 상세 절차는 [설치 문서](docs/install.md)를 확인하세요.

## 설치 명령 요약

| 명령 | 동작 |
|---|---|
| ./install.sh --internet | 다운로드 사이트 HTTPS 접속 검사 |
| ./install.sh --plan | 설치할 버전과 범위 확인 |
| ./install.sh --full | 새 NUC의 의존성 설치, 소스 준비, 패치와 빌드 |
| ./install.sh | 로컬 설정 생성 |
| ./install.sh --check | 로컬 설정 비교 |
| ./install.sh --ssh-server | SSH 서버 준비 및 호스트 키 지문 출력 |
| ./install.sh --rt-lab | [연구실 커널 빌드](docs/rt.md). 서명과 부팅은 현장에서 진행 |
| ./install.sh --rt | 선택 사항. Ubuntu Pro 실시간 커널 설치 |
| ./install.sh --network [인터페이스] | 선택 사항. 비활성 유선 프로필 생성 |
| ./check_setup.sh | 설치 상태 및 로컬 장치 매핑 점검 |

전체 설치는 로봇 서버를 시작하거나 재부팅하지 않습니다. 기존 실험 장비에는 --full을 실행하지 마세요.
