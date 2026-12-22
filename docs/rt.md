# 연구실 RT 커널 재현

대상은 Ubuntu 24.04 x86_64와 7.0.14-droid-rt입니다. 기존 장비는 Secure Boot가 활성화되어 있습니다. 새로운 NUC에서만 작업하고 현재 실행 중인 커널과 기존 부팅 항목을 유지합니다. 기존 NUC의 개인키를 가져오지 않습니다.

## 소스와 빌드

함께 제공된 Franka_RT_source.tar를 새 NUC의 홈에 놓습니다. 이 파일은 공개 Ubuntu linux-hwe-7.0 소스, Ubuntu 변경분, 서명된 패키지 설명 파일을 담고 있습니다. 아래 명령은 저장소 루트에서 실행합니다.

```bash
mkdir -p ~/rt-kernel
tar -xf ~/Franka_RT_source.tar -C ~/rt-kernel
./install.sh --rt-lab
```

같은 단계는 전체 설치의 커널 질문에서 lab을 입력해도 실행됩니다. 파일이 없으면 apt-get source로 7.0.0-44.44~24.04.1을 요청합니다. 이 경로는 deb-src와 해당 버전의 가용성이 필요합니다. 소스 3개의 SHA-256이 일치해야 압축을 풉니다. 패키지 서명 검증에는 신뢰하는 Ubuntu 배포 키가 필요합니다. 자체 확인한 체크섬만으로 배포자 신원을 보증할 수 없습니다.

스크립트는 gcc-13과 pahole 1.25 등으로 설정을 재생성하고 저장한 설정 11,069개와 비교합니다. diff가 생기면 도구 버전과 소스부터 확인합니다. 빌드 중단 시 같은 명령을 다시 실행하면 작업 디렉터리에서 make가 재개됩니다. 커널 이미지와 모듈 빌드까지만 자동화합니다.

## 현장 서명과 설치

담당자가 새 장비에서 신뢰 등록한 **커널 이미지 서명용** 키와 인증서를 사용합니다. 모듈 전용 키는 사용할 수 없습니다. [Ubuntu Secure Boot 안내](https://documentation.ubuntu.com/security/security-features/platform-protections/secure-boot/)와 [커널 빌드 안내](https://documentation.ubuntu.com/kteam-docs/public/how-to/build-kernel.html)를 참고하세요. 등록된 키가 없으면 설치를 멈추고 담당자에게 등록을 요청합니다. 개인키는 저장소와 Git 번들 밖에서 관리합니다.

다음은 KEY와 CERT가 각각 현장 서명용 개인키 및 PEM 인증서 경로로 설정된 경우의 예시입니다. 로컬 콘솔과 기존 커널의 복구 부팅 경로를 먼저 확보합니다. 외부 모듈이 필요한 장비는 해당 모듈과 서명도 별도로 검증합니다.

```bash
cd ~/rt-kernel/7.0.14-droid-rt
mokutil --sb-state
sbsign --key "$KEY" --cert "$CERT" --output bzImage.signed arch/x86/boot/bzImage
sbverify --cert "$CERT" bzImage.signed
```

서명 확인과 장비의 신뢰 등록 확인을 모두 마친 경우에만 아래 단계를 수행합니다. 동일 버전이 이미 설치되어 있다면 덮어쓰지 않습니다.

```bash
(
  set -e
  release=7.0.14-droid-rt
  test "$(make -s kernelrelease)" = "$release"
  test ! -e "/boot/vmlinuz-$release"
  test ! -e "/lib/modules/$release"
  sbverify --cert "$CERT" bzImage.signed
  sudo make modules_install
  sudo install -m 0600 bzImage.signed "/boot/vmlinuz-$release"
  sudo install -m 0600 System.map "/boot/System.map-$release"
  sudo install -m 0644 .config "/boot/config-$release"
  sudo update-initramfs -c -k "$release"
  sudo update-grub
)
```

직접 재부팅하고 GRUB에서 새 커널을 선택합니다. 부팅에 실패하면 기존 커널로 돌아갑니다. 부팅 후 uname -r 결과가 7.0.14-droid-rt이고 /sys/kernel/realtime 값이 1인지 확인하고 저장소에서 ./check_setup.sh를 실행합니다. 원본과 동일한 설정이어도 빌드 시각, 서명 및 바이너리는 다를 수 있습니다.
