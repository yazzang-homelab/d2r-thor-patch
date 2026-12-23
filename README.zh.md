# d2r-thor-patch

[English](README.md) | [한국어](README.ko.md) | **简体中文** | [日本語](README.ja.md)

让 **《暗黑破坏神 II：狱火重生》**（Switch 版，构建号 95035）在安卓掌机上原生运行的**补丁集**。
补丁基于公开项目 [d2r-handheld](https://github.com/yazzang-homelab/d2r-handheld)，需要自行编译。

> **本仓库只包含补丁。** 不含游戏文件、着色器、密钥或编译好的 APK，也不会应要求提供。
> 你需要使用从自己合法拥有的游戏中转储的文件。

## 概览

| 项目 | 说明 |
|---|---|
| 已验证设备 | AYANEO Pocket EVO（Snapdragon G3x Gen 2，Android 13） |
| 目标设备 | AYN Thor（含双屏支持）。当前版本尚未在 Thor 上验证 |
| 系统要求 | Android 13 及以上、arm64、OpenGL ES 3.2 |
| 画面 | 1920×1080 高清 3D，可切换原版 2D |
| 网络 | 仅支持离线游戏 |

## 主要改动

- **安卓应用**：安装、游戏数据检查、手柄输入和存档备份都在应用内完成。
- **辅助画面**：在第二块屏幕或侧边面板显示背包、技能、符文之语和刷宝记录（界面为韩语/英语）。
- **室内光照修复**：修复了在 Adreno 设备上，地牢和建筑内角色周围的光照消失、画面几乎全黑的问题。
- **画面修复**：修复主菜单天空的网格花纹，以及草丛和树叶消失或变成不透明色块的问题。
- **帧率提升**：去除了每帧等待 GPU 的操作，并简化了光照着色器的结构。

| Pocket EVO，1080p 高清 | 改进前 | 改进后 |
|---|---|---|
| 主菜单 | 33~40 fps | 60 fps（应用上限） |
| 实际游戏平均 | 29 fps | 56 fps |

游戏数据是在第一幕中各记录数分钟得到的，地点和场面并不完全相同。光照着色器的改进是在这次记录之后加入的，在录制的营地场景中，每帧耗时又减少了约 9%。

## 编译

以 Debian 13 / Ubuntu 24.04（x86_64）为准，需要 40 GB 以上的可用磁盘空间。

**1. 准备游戏文件。** 按照 d2r-handheld 的[第 2 步说明](https://github.com/yazzang-homelab/d2r-handheld/blob/main/docs/README.zh.md)解包后，会得到以下结构。请将其作为 `game/` 放入 `apply.sh` 生成的 `d2r-thor` 目录。

```
game/img/main.img
game/update/romfs/
game/aoc/<title_id>/     # 仅在拥有 DLC 时需要
```

**2. 应用补丁并编译。**

```bash
# 所需工具
sudo apt-get install -y git build-essential python3 flex bison curl unzip zip cmake ninja-build \
  openjdk-21-jdk-headless aapt zipalign apksigner adb libegl-dev libgles-dev

# 应用补丁
git clone https://github.com/yazzang-homelab/d2r-thor-patch.git
cd d2r-thor-patch && ./apply.sh && cd d2r-thor

# Android NDK r27c 与 SDK 文件
curl -LO https://dl.google.com/android/repository/android-ndk-r27c-linux.zip && unzip -q android-ndk-r27c-linux.zip
export ANDROID_NDK_HOME="$PWD/android-ndk-r27c"
mkdir -p android/sdk
curl -L -o platform.zip https://dl.google.com/android/repository/platform-33-ext3_r03.zip
unzip -qj platform.zip '*/android.jar' -d android/sdk
curl -L -o android/sdk/r8.jar https://dl.google.com/dl/android/maven2/com/android/tools/r8/8.5.35/r8-8.5.35.jar
keytool -genkeypair -keystore android/sdk/debug.keystore -alias androiddebugkey -storepass android -keypass android \
  -dname "CN=Android Debug" -keyalg RSA -validity 10000

# 从游戏生成着色器和界面布局（数分钟到数十分钟，需要 game/）
sh scripts/setup-envydis.sh
JOBS=4 scripts/make_assets.sh

# 原生库与 APK
bash third_party/build_android_libs.sh
bash jni/build_native.sh
bash android/build_apk.sh        # out/D2R-Thor.apk
```

着色器转换结束时显示 `2 failed` 属于正常现象。

**3. 安装。**

```bash
adb shell mkdir -p /sdcard/D2RThor
adb push game/img /sdcard/D2RThor/
adb push game/update/romfs /sdcard/D2RThor/
adb push game/aoc /sdcard/D2RThor/      # 仅在拥有 DLC 时需要
adb install -r out/D2R-Thor.apk
```

首次启动时，应用会请求访问所有文件的权限。允许后，应用会检查数据并启动游戏。

## 注意事项

- **请先备份存档。** 存档位于 `/sdcard/D2RThor/saves`。
- 首次进入新场景时需要准备着色器，可能会短暂卡顿。准备好的结果会保存下来。
- 返回主屏幕后，游戏仍会在后台运行并消耗电量。玩完后请彻底关闭应用。
- 使用不同签名密钥编译的 APK 无法覆盖安装。请保管好 `android/sdk/debug.keystore`。

## 支持范围

Issue 只受理**补丁应用、编译和运行错误**。索取游戏文件、密钥或成品 APK 的 Issue 将直接关闭，不予回复。

## 仓库结构

| 路径 | 内容 |
|---|---|
| `apply.sh` | 获取 d2r-handheld 的指定提交，应用补丁并校验结果 |
| `patches/0001` | 安卓应用、JNI、辅助画面 |
| `patches/0002` | 运行时与渲染器 |
| `patches/0003` | 着色器转换器与工具 |
| `patches/0004` | 编译脚本与测试 |

## 许可与声明

- 补丁采用 [GPL-3.0](LICENSE) 许可。
- 本项目为非官方项目，与 Blizzard Entertainment、Nintendo、AYN、AYANEO 均无关联。商标归各自所有者所有。
- 补丁中包含辅助画面使用的物品、符文之语、技能和区域的名称与数值表。相关名称的权利归 Blizzard Entertainment 所有。
