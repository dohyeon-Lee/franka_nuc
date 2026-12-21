# Franka DROID 설치와 설정 · NUC

## 1. 시스템 준비

NUC에서만 진행합니다. 기존 구성은 실시간 Linux 커널, Miniconda의 polymetis-local 환경(Python 3.8), DROID, Fairo/Polymetis, libfranka 0.14.2, Robotiq USB 직렬 어댑터를 사용합니다. 시스템 Python에는 PyYAML과 pidfd 지원이 필요합니다. 제어기는 systemd와 sudo를 사용합니다. [버전과 빌드 정보](reference.md)를 먼저 확인합니다.

patches/fairo.patch는 기존 설치의 변경 이력입니다. 로봇 IP, 제어 설정과 동작 범위 변경이 포함되어 있습니다. 설치 스크립트는 이를 적용하지 않습니다. 장비 담당자가 변경사항과 펌웨어 호환성을 검토하고 해당 설치에서 Polymetis 및 libfranka를 빌드해야 합니다. 기존 설치에는 패치를 중복 적용하지 않습니다.

## 2. 장비별 설정

```bash
cd ~/dohyeon/franka_nuc
ls -l /dev/serial/by-id/
cp -n config.example.yaml config.yaml
nano config.yaml
./install.sh
./install.sh --check
```

- nuc_user와 nuc_ip는 실제 NUC 사용자와 유선 IP입니다. franka_ip는 Desk의 C2 주소입니다. 워크스테이션 설정과 일치해야 합니다.
- usb_id는 실제 어댑터의 전체 by-id 경로, usb_port는 이 링크가 가리키는 장치입니다. 둘의 일치 여부를 검사합니다.
- conda_root는 Miniconda 루트이고 droid_root는 scripts/server와 droid/fairo가 있는 DROID 체크아웃입니다.
- install.sh는 .local/settings.sh와 control/local_settings.py만 생성합니다. 커널, 장치 권한, 외부 의존성, 네트워크 또는 서버 상태를 바꾸지 않습니다. 설정을 바꾼 후 다시 실행합니다.

## 3. 점검

Polymetis의 conf/robot_client/franka_hardware.yaml에서 robot_ip를 확인하고 [상태 조회 프로그램](reference.md)을 빌드합니다. 저장소 루트에서 다음 명령을 실행합니다.

```bash
./check_setup.sh
```

이 검사는 로컬 설정, RT 커널 플래그, 환경과 실행 파일 존재 여부, 실제 USB 링크 및 로봇 IP 일치를 확인합니다. 로봇을 구동하거나 통신 품질을 보증하지 않습니다. 새 NUC에서 처음부터 빌드하는 절차는 추가 검증이 필요합니다.
