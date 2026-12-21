# 설치 후 사용법 · NUC

이 문서는 설치와 장비 검증을 마친 NUC에서 사용합니다. 기존 서버와 새 복제본을 동시에 실행하지 않습니다.

1. 현장 담당자와 비상정지 장치, 장착물 하중 설정, 로봇과 그리퍼의 전체 이동 경로를 확인합니다. 실제 설정이 미확인 상태이면 구동을 보류합니다.
2. 작업자가 Franka Desk에서 로봇 상태와 FCI를 확인합니다. 기존 서버가 없을 때 NUC 터미널에서 설치 위치로 이동합니다. 기존 경로가 ~/dohyeon이라면 그 위치를 유지합니다.

```bash
cd ~/dohyeon/franka_nuc
./check_setup.sh
./start_server.sh --check-gripper
```

3. 점검이 끝나면 작업자가 직접 같은 터미널에서 서버를 시작합니다.

```bash
./start_server.sh
```

서버는 이 터미널에서 유지합니다. 그리퍼 초기화 요청이 나오면 움직임이 발생할 수 있습니다. 손가락 전체 가동 범위가 비었고 현장에서 승인한 경우에만 진행합니다. 이미 서버가 실행 중이라면 두 번째 인스턴스를 시작하지 않습니다.

4. 워크스테이션의 저장과 종료를 먼저 확인합니다. 이어서 NUC 서버 터미널에서 Ctrl+C로 종료하고 아래 명령으로 잔여 서비스와 포트를 확인합니다.

```bash
systemctl is-active dohyeon-controllers.service
ss -lntp | grep -E ':(4242|50051|50052) '
```

워크스테이션을 종료해도 NUC 서버는 남을 수 있습니다. 예상치 못한 움직임이 있으면 현장 비상정지 절차를 따르고 재시작을 보류합니다. 서비스 상태와 포트만으로 물리적 정지를 판단하지 않습니다.

## 오류 확인

- Server already running 메시지가 나오면 기존 터미널과 서비스를 확인합니다.
- UNAVAILABLE 또는 Controller session unavailable 메시지가 나오면 control/logs/controllers-*.log에서 해당 시간대의 최초 오류를 찾습니다.
- stale state 또는 communication_constraints_violation이 발생하면 수집을 중단하고 실시간 통신과 제어기 로그를 점검합니다. 같은 명령을 반복 실행하지 않습니다.
