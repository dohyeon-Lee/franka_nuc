# 새 NUC에 Franka DROID 설치하기

Ubuntu 24.04 x86_64용입니다. 이 저장소는 워크스테이션에서 관리할 수 있지만 전체 설치는 새 NUC에서만 진행합니다. 기존 실험용 NUC에는 전체 설치를 실행하지 마세요.

## 1. 시작 전

**저장소를 받기 전에 NUC를 Wi-Fi 또는 인터넷이 연결된 유선망에 연결합니다.** 인터넷용 인터페이스는 Ubuntu가 이미 사용하는 경로를 유지합니다. 로봇 전용 IP는 다운로드가 끝난 뒤 설정합니다.

| 설치 중 인터넷 | Franka 스위치 연결 |
|---|---|
| Wi-Fi | 비어 있는 유선 포트 한 개 |
| 유선 Ethernet | 인터넷 케이블과 별개의 유선 포트 |
| 유선 포트가 하나이고 Wi-Fi가 없는 경우 | 설치 중 로봇망 설정을 건너뜁니다. 다운로드를 모두 마친 뒤 NUC 현장 콘솔에서 케이블을 교체하고 로봇망 단계를 다시 실행합니다. |

인터넷망과 로봇망이 같은 대역을 사용하면 주소 충돌이나 경로 혼동이 생길 수 있습니다. 예를 들어 Wi-Fi가 192.168.0.0/24를 쓴다면 로봇망을 동시에 설정하기 전에 담당자와 주소 구성을 확인합니다.

- Git, sudo 권한과 장비에 직접 접근할 수 있는 터미널을 준비합니다. 설치 중 로봇 서버와 수집 프로그램은 실행하지 않습니다.
- 연구실에서 받은 저장소를 NUC의 ~/dohyeon/franka_nuc에 복제합니다. 아직 원격 저장소가 없다면 제공받은 Git 번들을 아래처럼 사용합니다. 번들 파일이 홈 디렉터리에 있는 경우의 예시입니다.

```bash
mkdir -p ~/dohyeon
git clone ~/franka_nuc.bundle ~/dohyeon/franka_nuc
cd ~/dohyeon/franka_nuc
./install.sh --plan
./install.sh --internet
ls -l /dev/serial/by-id/
cp -n config.example.yaml config.yaml
nano config.yaml
```

| 설정 | 입력할 값 |
|---|---|
| nuc_user | NUC에서 whoami로 확인한 계정 |
| nuc_ip, franka_ip | NUC 유선 IP와 Franka Desk의 C2 주소. 워크스테이션과 동일한 주소표 사용 |
| usb_id | Robotiq 어댑터의 전체 /dev/serial/by-id/ 경로 |
| usb_port | 이 링크가 가리키는 /dev/ttyUSB 번호 |
| conda_root, droid_root | 로그인 사용자 홈 아래 서로 다른 절대 경로. 기본값은 ~/miniconda3와 ~/droid |

외부 USB 어댑터가 여러 개이면 물리적으로 연결된 장치와 대조합니다. 계정 비밀번호, SSH 개인키와 Ubuntu Pro 토큰은 YAML에 기록하지 않습니다.

## 2. 신규 소프트웨어 설치

먼저 장비 담당자가 [연구실 패치](../patches/fairo.patch)를 검토합니다. 작업 공간 경계, 관절 한계, 그리퍼 및 제어기 오류 처리 변경을 포함합니다. 대상 FR3, 펌웨어, 작업 공간과의 호환성이 확인되지 않으면 설치를 보류합니다. [Miniconda 배포 파일과 이용 조건](https://repo.anaconda.com/miniconda/)도 확인합니다.

```bash
./install.sh --full
```

일반 계정에서 실행합니다. 먼저 GitHub, Miniconda, Conda, PyPI에 HTTPS 접속을 확인합니다. 한 곳이라도 실패하면 패키지 설치 전에 중단합니다. Wi-Fi 로그인 페이지, DNS, 프록시와 시스템 시각을 확인한 후 `./install.sh --internet`으로 다시 검사합니다. 개별 파일과 Ubuntu 미러는 실제 설치 단계에서 추가로 확인됩니다.

화면 안내를 검토한 뒤 INSTALL을 입력합니다. 시스템 패키지 설치와 dialout 그룹 추가는 sudo를 사용합니다. Python용 YAML 모듈이 없으면 구성 검사를 위해 먼저 설치합니다.

1. Miniconda가 없으면 지정된 설치 파일을 내려받고 SHA-256을 확인합니다.
2. polymetis-local 환경에 [Conda 목록](../setup/conda-linux-64.lock)과 [pip 목록](../setup/requirements.txt)을 적용합니다. DROID와 Polymetis는 로컬 소스에서 별도로 설치합니다.
3. [고정한 커밋](../setup/versions.sh)으로 DROID, Fairo, libfranka를 준비하고 연구실 패치에 C2 주소를 반영합니다.
4. libfranka, Polymetis와 control/sample을 빌드합니다. 메모리가 부족하면 JOBS=1 ./install.sh --full로 병렬도를 낮출 수 있습니다.

기존 DROID 또는 같은 이름의 Conda 환경이 있으면 처음부터 덮어쓰지 않습니다. 동일 설치에서 중단된 경우 설정과 버전 파일을 유지한 채 --full을 다시 실행합니다. 불완전한 설치 폴더, 변경된 패치 또는 예상 밖의 커밋이 있으면 중단됩니다. 해당 오류를 조사하고 기존 데이터를 삭제하지 마세요. dialout 그룹에 새로 가입했다면 다시 로그인합니다.

### 중단 후 재개

동일한 저장소와 설정에서 ./install.sh --full을 다시 실행합니다. 완료된 시스템 패키지, Conda 환경 및 pip 단계는 건너뜁니다. 중단된 Miniconda 또는 Conda 환경에 설치 기록이 있고 경로와 소유자가 일치할 때만 RETRY를 제안합니다. 승인하면 기존 디렉터리를 같은 위치에 .interrupted-시각 접미사로 보존합니다. 새 사본을 만들 공간이 있는지 확인하세요. 기록이 없는 기존 환경과 심볼릭 링크는 교체하지 않습니다.

Git 다운로드는 임시 디렉터리에서 완료하고 지정 커밋을 확인한 후 옮깁니다. 중단된 .partial 폴더는 남을 수 있습니다. 빌드는 기존 CMake 결과를 재사용합니다. 설정이 바뀌었거나 저장소 커밋이 예상과 다르면 중단되므로 백업과 변경 내용을 확인합니다.

## 3. 빌드 후 SSH, 커널, 네트워크

1. SSH 서버 준비를 원하면 y를 입력합니다. 별도로 ./install.sh --ssh-server를 실행해도 됩니다. 새 장비의 SSH 서버를 활성화하고 공개 호스트 키 지문을 출력합니다. 로봇망 연결 후 워크스테이션의 franka_workstation에서 ./install.sh --ssh-nuc를 실행합니다. 두 화면의 호스트 키 지문을 대조한 뒤 계정 암호를 직접 입력합니다. 기존 로그인 정책은 바꾸지 않습니다.
2. 실시간 커널이 실행 중이지 않으면 [연구실 커널 재현](rt.md)은 lab을, 구독이 연결된 Ubuntu Pro는 pro를 입력합니다. lab은 별도 서명 및 설치가 필요합니다. Enter로 보류해도 실기 전에는 실시간 커널 설정을 마쳐야 합니다.
3. 로봇망 프로필을 준비할지 묻습니다. 기존 로봇망이 있으면 Enter로 건너뜁니다. 새 전용망을 만들려면 y를 입력하고 포트 번호를 고릅니다. 실제 포트와 IP가 맞을 때만 CREATE를 입력합니다. 자동 활성화, 기존 프로필 변경, 재부팅은 하지 않습니다.

### 실시간 커널 단계를 따로 실행할 때

현재 장비는 직접 빌드한 7.0.14-droid-rt 커널과 PREEMPT_RT, HZ_1000 설정을 사용합니다. 같은 커널 바이너리와 서명 키는 저장소에 포함되지 않습니다. 실시간 커널이 이미 동작하면 설치를 건너뜁니다. 새 장비에서 연구실이 Ubuntu Pro 방식 사용을 승인했고 구독이 연결되어 있다면 [Ubuntu 공식 절차](https://documentation.ubuntu.com/pro-client/en/latest/howtoguides/enable_realtime_kernel/)에 따라 다음 옵션을 사용할 수 있습니다.

```bash
./install.sh --rt
```

커널 변경 후 직접 재부팅하고 cat /sys/kernel/realtime 값이 1인지 확인합니다. 이 옵션은 기존 연구실 커널의 재현이나 동일한 실시간 성능을 보장하지 않습니다.

### 로봇 유선망 단계를 따로 실행할 때

NetworkManager에서 관리하는 전용 유선 포트와 /24 망을 지원합니다. 기본 경로, 현재 SSH 경로, IPv4 주소가 이미 있는 포트는 선택 목록에서 제외됩니다. Wi-Fi와 가상 장치도 제외됩니다.

```bash
ip -br addr
./install.sh --network
```

기존 franka-lan 프로필이나 동일 대역의 주소가 있으면 변경 없이 중단합니다. SSH로 작업 중이면 현재 연결을 유지합니다. 다운로드를 모두 마친 뒤 **NUC 현장 콘솔**에서 포트, 연결된 스위치, IP 충돌 여부를 확인합니다. 새 프로필을 만든 경우에만 다음 명령으로 적용합니다.

```bash
sudo nmcli connection up franka-lan
ip -br addr
ip route get 192.168.0.102
```

마지막 줄은 실제 C2 주소로 바꿉니다. 출력의 dev가 로봇 포트이고 src가 nuc_ip인지 확인합니다. 다음 부팅부터 전용 포트를 자동 연결하려면 검증 후 `sudo nmcli connection modify franka-lan connection.autoconnect yes`를 실행합니다. 인터넷과 번갈아 쓰는 포트는 자동 연결을 끈 채로 유지합니다.

## 4. 설치 확인

```bash
./check_setup.sh
```

RT 플래그, 계정, 소스 버전, 바이너리, 패치, C2 라우팅, USB 링크, Python import를 확인합니다. CPU0 governor도 출력합니다. 실제 FCI 통신, 안전장치, 로봇 이동과 그리퍼 초기화는 검사하지 않습니다. 실패 항목이 있으면 서버를 시작하지 않습니다.

일반 ./install.sh는 저장소 안의 설정 파일만 생성하고 ./install.sh --check는 생성된 값만 비교합니다. 기존 설치에서 로컬 설정을 바꾸더라도 외부 Polymetis의 C2 주소를 자동으로 교체하지 않습니다.

## 검증 범위

기존 NUC를 기준으로 소스와 패키지 목록을 수집했습니다. 오프라인 설정, 패치와 보호 절차를 검증했습니다. 빈 NUC에서 패키지 다운로드, 컴파일, 부팅과 하드웨어 통합 시험은 남아 있습니다. 이전 패키지 배포처의 가용성과 라이선스는 설치 시 확인하세요.

[빌드 참고](reference.md) · [설치 후 사용법](use.md)
