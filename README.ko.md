# d2r-thor-patch

[English](README.md) | **한국어** | [简体中文](README.zh.md) | [日本語](README.ja.md)

**디아블로 II: 레저렉션**(Switch판, 빌드 95035)을 안드로이드 휴대용 게임기에서 네이티브로 실행하기 위한 **패치 모음**입니다.
공개 프로젝트 [d2r-handheld](https://github.com/yazzang-homelab/d2r-handheld) 위에 얹어 직접 빌드합니다.

> **이 저장소에는 패치만 있습니다.** 게임 파일, 셰이더, 키, 완성된 APK는 들어 있지 않으며 요청하셔도 드리지 않습니다.
> 합법적으로 소유한 게임에서 직접 덤프한 파일이 필요합니다.

## 한눈에 보기

| 항목 | 내용 |
|---|---|
| 확인한 기기 | AYANEO Pocket EVO (Snapdragon G3x Gen 2, Android 13) |
| 대상 기기 | AYN Thor (두 화면 지원 포함). 이번 버전은 Thor에서 아직 확인하지 않았습니다 |
| 필요 환경 | Android 13 이상, arm64, OpenGL ES 3.2 |
| 화면 | 1920×1080 HD 3D, 원작 2D 전환 |
| 네트워크 | 오프라인 플레이 전용 |

## 달라지는 점

- **안드로이드 앱**: 설치, 게임 데이터 확인, 컨트롤러 입력, 저장 백업을 앱에서 처리합니다.
- **보조 화면**: 가방, 스킬, 룬워드, 파밍 기록을 두 번째 화면이나 옆 패널에 보여줍니다(한국어/영어).
- **그림 오류 수정**: 메인 메뉴 하늘의 격자무늬와, 사라지거나 불투명하게 나오던 풀과 나뭇잎을 바로잡았습니다.
- **실내 조명 수정**: Adreno 기기에서 던전과 건물 안의 캐릭터 주변 빛이 사라져 화면이 거의 검게 나오던 문제를 고쳤습니다.
- **프레임 개선**: 매 프레임 GPU를 기다리던 동작을 없애고 조명 셰이더의 구조를 단순하게 바꿨습니다.

| Pocket EVO, 1080p HD | 개선 전 | 개선 후 |
|---|---|---|
| 메인 메뉴 | 33~40fps | 60fps (앱 상한) |
| 실제 플레이 평균 | 29fps | 56fps |

플레이 수치는 1막에서 각각 몇 분씩 기록한 값이며, 장소와 상황이 똑같지는 않습니다. 조명 셰이더 개선은 이 기록 뒤에 넣었고, 녹화한 마을 장면에서 프레임당 시간이 약 9% 더 줄었습니다.

## 빌드

Debian 13 / Ubuntu 24.04(x86_64) 기준입니다. 디스크 여유 공간이 40GB 이상 필요합니다.

**1. 게임 파일 준비.** d2r-handheld의 [2단계 설명](https://github.com/yazzang-homelab/d2r-handheld/blob/main/docs/README.ko.md)대로 덤프를 풀면 다음 구조가 됩니다. `apply.sh`가 만든 `d2r-thor` 폴더 안에 `game/`으로 두세요.

```
game/img/main.img
game/update/romfs/
game/aoc/<title_id>/     # 소유한 DLC가 있을 때만
```

**2. 패치 적용과 빌드.**

```bash
# 필요한 도구
sudo apt-get install -y git build-essential python3 flex bison curl unzip zip cmake ninja-build \
  openjdk-21-jdk-headless aapt zipalign apksigner adb libegl-dev libgles-dev

# 패치 적용
git clone https://github.com/yazzang-homelab/d2r-thor-patch.git
cd d2r-thor-patch && ./apply.sh && cd d2r-thor

# Android NDK r27c와 SDK 파일
curl -LO https://dl.google.com/android/repository/android-ndk-r27c-linux.zip && unzip -q android-ndk-r27c-linux.zip
export ANDROID_NDK_HOME="$PWD/android-ndk-r27c"
mkdir -p android/sdk
curl -L -o platform.zip https://dl.google.com/android/repository/platform-33-ext3_r03.zip
unzip -qj platform.zip '*/android.jar' -d android/sdk
curl -L -o android/sdk/r8.jar https://dl.google.com/dl/android/maven2/com/android/tools/r8/8.5.35/r8-8.5.35.jar
keytool -genkeypair -keystore android/sdk/debug.keystore -alias androiddebugkey -storepass android -keypass android \
  -dname "CN=Android Debug" -keyalg RSA -validity 10000

# 게임에서 셰이더와 화면 배치 만들기 (수 분에서 수십 분, game/ 필요)
sh scripts/setup-envydis.sh
JOBS=4 scripts/make_assets.sh

# 네이티브 라이브러리와 APK
bash third_party/build_android_libs.sh
bash jni/build_native.sh
bash android/build_apk.sh        # out/D2R-Thor.apk
```

셰이더 변환 끝에 `2 failed`가 나오는 것은 정상입니다.

**3. 설치.**

```bash
adb shell mkdir -p /sdcard/D2RThor
adb push game/img /sdcard/D2RThor/
adb push game/update/romfs /sdcard/D2RThor/
adb push game/aoc /sdcard/D2RThor/      # DLC가 있을 때만
adb install -r out/D2R-Thor.apk
```

앱을 처음 켜면 모든 파일 접근 권한을 요청합니다. 허용하면 데이터를 확인한 뒤 게임이 시작됩니다.

## 알아둘 점

- **세이브를 먼저 백업하세요.** 위치는 `/sdcard/D2RThor/saves`입니다.
- 새 장면에 처음 들어가면 셰이더를 준비하느라 잠깐 끊길 수 있습니다. 한 번 준비한 것은 저장됩니다.
- 홈으로 나가도 게임이 뒤에서 계속 돌아 배터리를 씁니다. 다 했으면 앱을 완전히 종료하세요.
- 다른 서명 키로 빌드한 APK는 덮어 설치할 수 없습니다. `android/sdk/debug.keystore`를 보관하세요.

## 지원 범위

이슈는 **패치 적용, 빌드, 실행 오류**만 받습니다. 게임 파일, 키, 완성된 APK를 구하는 문의는 답변 없이 닫습니다.

## 저장소 구성

| 경로 | 내용 |
|---|---|
| `apply.sh` | d2r-handheld의 정해진 커밋을 받아 패치를 적용하고 결과를 검증 |
| `patches/0001` | 안드로이드 앱, JNI, 보조 화면 |
| `patches/0002` | 런타임과 렌더러 |
| `patches/0003` | 셰이더 변환기와 도구 |
| `patches/0004` | 빌드 스크립트와 테스트 |

## 라이선스와 고지

- 패치는 [GPL-3.0](LICENSE)을 따릅니다.
- Blizzard Entertainment, Nintendo, AYN, AYANEO와 관련이 없는 비공식 프로젝트입니다. 상표는 각 소유자의 것입니다.
- 보조 화면이 쓰는 아이템, 룬워드, 스킬, 지역의 이름과 수치 표가 패치에 들어 있습니다. 해당 명칭의 권리는 Blizzard Entertainment에 있습니다.
