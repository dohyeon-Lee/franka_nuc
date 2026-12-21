# 새 NUC에 Franka DROID 설치하기

Ubuntu 24.04 x86_64용입니다. 이 저장소는 워크스테이션에서 관리할 수 있지만 전체 설치는 새 NUC에서만 진행합니다. 기존 실험용 NUC에는 전체 설치를 실행하지 마세요.

## 1. 시작 전

- 인터넷, Git, sudo 권한과 장비에 직접 접근할 수 있는 터미널을 준비합니다. 설치 중 로봇 서버와 수집 프로그램은 실행하지 않습니다.
- 연구실에서 받은 저장소를 NUC의 ~/dohyeon/franka_nuc에 복제합니다. 아직 원격 저장소가 없다면 제공받은 Git 번들을 아래처럼 사용합니다. 번들 파일이 홈 디렉터리에 있는 경우의 예시입니다.

```bash
mkdir -p ~/dohyeon
git clone ~/franka_nuc.bundle ~/dohyeon/franka_nuc
cd ~/dohyeon/franka_nuc
./install.sh --plan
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

일반 계정에서 실행합니다. 화면 안내를 검토한 뒤 INSTALL을 입력합니다. 시스템 패키지 설치와 dialout 그룹 추가는 sudo를 사용합니다. Python용 YAML 모듈이 없으면 구성 검사를 위해 먼저 설치합니다.

1. Miniconda가 없으면 지정된 설치 파일을 내려받고 SHA-256을 확인합니다.
2. polymetis-local 환경에 [Conda 목록](../setup/conda-linux-64.lock)과 [pip 목록](../setup/requirements.txt)을 적용합니다. DROID와 Polymetis는 로컬 소스에서 별도로 설치합니다.
3. [고정한 커밋](../setup/versions.sh)으로 DROID, Fairo, libfranka를 준비하고 연구실 패치에 C2 주소를 반영합니다.
4. libfranka, Polymetis와 control/sample을 빌드합니다. 메모리가 부족하면 JOBS=1 ./install.sh --full로 병렬도를 낮출 수 있습니다.

기존 DROID 또는 같은 이름의 Conda 환경이 있으면 처음부터 덮어쓰지 않습니다. 동일 설치에서 중단된 경우 설정과 버전 파일을 유지한 채 --full을 다시 실행합니다. 불완전한 설치 폴더, 변경된 패치 또는 예상 밖의 커밋이 있으면 중단됩니다. 해당 오류를 조사하고 기존 데이터를 삭제하지 마세요. dialout 그룹에 새로 가입했다면 다시 로그인합니다.

## 3. 커널과 유선망

현재 장비는 직접 빌드한 7.0.14-droid-rt 커널과 PREEMPT_RT, HZ_1000 설정을 사용합니다. 같은 커널 바이너리와 서명 키는 저장소에 포함되지 않습니다. 실시간 커널이 이미 동작하면 설치를 건너뜁니다. 새 장비에서 연구실이 Ubuntu Pro 방식 사용을 승인했고 구독이 연결되어 있다면 [Ubuntu 공식 절차](https://documentation.ubuntu.com/pro-client/en/latest/howtoguides/enable_realtime_kernel/)에 따라 다음 옵션을 사용할 수 있습니다.

```bash
./install.sh --rt
```

커널 변경 후 직접 재부팅하고 cat /sys/kernel/realtime 값이 1인지 확인합니다. 이 옵션은 기존 연구실 커널의 재현이나 동일한 실시간 성능을 보장하지 않습니다.

유선망이 설정되어 있으면 변경하지 않습니다. NetworkManager가 관리하는 전용 유선 포트와 /24 망을 쓸 때만 다음 예시의 인터페이스 이름을 실제 값으로 바꿉니다.

```bash
ip -br addr
./install.sh --network enp86s0
```

franka-lan 프로필만 만들고 자동 연결은 끕니다. 기존 SSH 경로가 끊어질 수 있으므로 현장 콘솔에서 IP 충돌과 케이블 연결을 확인한 뒤 NetworkManager에서 적용합니다. 자동 연결 설정은 검증 후 현장에서 결정합니다.

## 4. 설치 확인

```bash
./check_setup.sh
```

RT 플래그, 계정, 소스 버전, 바이너리, 패치, C2 라우팅, USB 링크, Python import를 확인합니다. CPU0 governor도 출력합니다. 실제 FCI 통신, 안전장치, 로봇 이동과 그리퍼 초기화는 검사하지 않습니다. 실패 항목이 있으면 서버를 시작하지 않습니다.

일반 ./install.sh는 저장소 안의 설정 파일만 생성하고 ./install.sh --check는 생성된 값만 비교합니다. 기존 설치에서 로컬 설정을 바꾸더라도 외부 Polymetis의 C2 주소를 자동으로 교체하지 않습니다.

## 검증 범위

기존 NUC를 기준으로 소스와 패키지 목록을 수집했습니다. 오프라인 설정, 패치와 보호 절차를 검증했습니다. 빈 NUC에서 패키지 다운로드, 컴파일, 부팅과 하드웨어 통합 시험은 남아 있습니다. 이전 패키지 배포처의 가용성과 라이선스는 설치 시 확인하세요.

[빌드 참고](reference.md) · [설치 후 사용법](use.md)
