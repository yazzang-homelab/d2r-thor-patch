# d2r-thor-patch

**English** | [한국어](README.ko.md) | [简体中文](README.zh.md) | [日本語](README.ja.md)

A **set of patches** for running **Diablo II: Resurrected** (Switch version, build 95035) natively on Android handhelds.
They go on top of the public project [d2r-handheld](https://github.com/yazzang-homelab/d2r-handheld), and you build the app yourself.

> **This repository contains patches only.** There are no game files, shaders, keys or finished APKs here, and none will be given on request.
> You need files you dumped yourself from a game you legally own.

## At a glance

| Item | Details |
|---|---|
| Tested on | AYANEO Pocket EVO (Snapdragon G3x Gen 2, Android 13) |
| Intended for | AYN Thor, including its two screens. This version has not been tested on a Thor yet |
| Requires | Android 13 or later, arm64, OpenGL ES 3.2 |
| Display | 1920×1080 HD 3D, can switch to the original 2D |
| Network | Offline play only |

## What changes

- **Android app**: installation, game data check, controller input and save backups are handled in the app.
- **Companion screen**: shows the inventory, skills, runewords and farming log on the second screen or in a side panel (Korean/English).
- **Picture fixes**: the grid pattern in the main menu sky is gone, and grass and leaves that were missing or opaque are drawn correctly.
- **Indoor lighting fix**: on Adreno devices the light around the character was missing in dungeons and buildings, leaving the screen almost black. It is back.
- **Better frame rate**: the game no longer waits for the GPU in every frame, and the lighting shaders have a simpler structure.

| Pocket EVO, 1080p HD | Before | After |
|---|---|---|
| Main menu | 33–40 fps | 60 fps (app limit) |
| Average in play | 29 fps | 56 fps |

The in-play numbers were each recorded over a few minutes in Act 1; places and situations were not identical. The lighting shader change came after that recording and cut the time per frame by about another 9% in a recorded town scene.

## Build

These steps are for Debian 13 / Ubuntu 24.04 (x86_64). You need at least 40 GB of free disk space.

**1. Prepare the game files.** Unpack your dump as described in [step 2 of d2r-handheld](https://github.com/yazzang-homelab/d2r-handheld/blob/main/README.md), which gives the structure below. Put it as `game/` inside the `d2r-thor` folder that `apply.sh` creates.

```
game/img/main.img
game/update/romfs/
game/aoc/<title_id>/     # only if you own DLC
```

**2. Apply the patches and build.**

```bash
# Required tools
sudo apt-get install -y git build-essential python3 flex bison curl unzip zip cmake ninja-build \
  openjdk-21-jdk-headless aapt zipalign apksigner adb libegl-dev libgles-dev

# Apply the patches
git clone https://github.com/yazzang-homelab/d2r-thor-patch.git
cd d2r-thor-patch && ./apply.sh && cd d2r-thor

# Android NDK r27c and the SDK files
curl -LO https://dl.google.com/android/repository/android-ndk-r27c-linux.zip && unzip -q android-ndk-r27c-linux.zip
export ANDROID_NDK_HOME="$PWD/android-ndk-r27c"
mkdir -p android/sdk
curl -L -o platform.zip https://dl.google.com/android/repository/platform-33-ext3_r03.zip
unzip -qj platform.zip '*/android.jar' -d android/sdk
curl -L -o android/sdk/r8.jar https://dl.google.com/dl/android/maven2/com/android/tools/r8/8.5.35/r8-8.5.35.jar
keytool -genkeypair -keystore android/sdk/debug.keystore -alias androiddebugkey -storepass android -keypass android \
  -dname "CN=Android Debug" -keyalg RSA -validity 10000

# Make the shaders and screen layouts from the game (minutes to tens of minutes, needs game/)
sh scripts/setup-envydis.sh
JOBS=4 scripts/make_assets.sh

# Native libraries and the APK
bash third_party/build_android_libs.sh
bash jni/build_native.sh
bash android/build_apk.sh        # out/D2R-Thor.apk
```

`2 failed` at the end of the shader translation is normal.

**3. Install.**

```bash
adb shell mkdir -p /sdcard/D2RThor
adb push game/img /sdcard/D2RThor/
adb push game/update/romfs /sdcard/D2RThor/
adb push game/aoc /sdcard/D2RThor/      # only if you have DLC
adb install -r out/D2R-Thor.apk
```

On first launch the app asks for access to all files. Once you allow it, it checks the data and starts the game.

## Good to know

- **Back up your saves first.** They are in `/sdcard/D2RThor/saves`.
- Entering a new scene for the first time can stutter while shaders are prepared. Prepared shaders are kept.
- The game keeps running in the background after you go to the home screen and uses battery. Close the app completely when you are done.
- An APK built with a different signing key cannot be installed over the old one. Keep `android/sdk/debug.keystore`.

## Support

Issues are accepted only for **applying the patches, building and runtime errors**. Requests for game files, keys or finished APKs are closed without a reply.

## Repository layout

| Path | Contents |
|---|---|
| `apply.sh` | Gets a fixed commit of d2r-handheld, applies the patches and verifies the result |
| `patches/0001` | Android app, JNI, companion screen |
| `patches/0002` | Runtime and renderer |
| `patches/0003` | Shader translator and tools |
| `patches/0004` | Build scripts and tests |

## License and notices

- The patches are under [GPL-3.0](LICENSE).
- This is an unofficial project, not affiliated with Blizzard Entertainment, Nintendo, AYN or AYANEO. Trademarks belong to their owners.
- The patches contain tables of names and values for the items, runewords, skills and areas shown on the companion screen. The rights to those names belong to Blizzard Entertainment.
