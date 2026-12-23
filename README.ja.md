# d2r-thor-patch

[English](README.md) | [한국어](README.ko.md) | [简体中文](README.zh.md) | **日本語**

**『ディアブロ II リザレクテッド』**（Switch 版、ビルド 95035）を Android 携帯ゲーム機でネイティブ動作させるための**パッチ集**です。
公開プロジェクト [d2r-handheld](https://github.com/yazzang-homelab/d2r-handheld) に適用し、ご自身でビルドします。

> **このリポジトリにあるのはパッチだけです。** ゲームファイル、シェーダー、鍵、ビルド済み APK は含まれておらず、ご要望があっても提供しません。
> 合法的に所有しているゲームから、ご自身でダンプしたファイルが必要です。

## 概要

| 項目 | 内容 |
|---|---|
| 動作確認済み | AYANEO Pocket EVO（Snapdragon G3x Gen 2、Android 13） |
| 対象機種 | AYN Thor（2 画面対応を含む）。現在の版は Thor では未確認です |
| 必要環境 | Android 13 以上、arm64、OpenGL ES 3.2 |
| 画面 | 1920×1080 HD 3D、オリジナル 2D への切り替え |
| ネットワーク | オフラインプレイ専用 |

## 変更点

- **Android アプリ**：インストール、ゲームデータの確認、コントローラー入力、セーブのバックアップをアプリで行えます。
- **サブ画面**：持ち物、スキル、ルーンワード、周回記録を 2 つ目の画面またはサイドパネルに表示します（韓国語／英語）。
- **屋内の照明を修正**：Adreno 搭載機で、ダンジョンや建物内のキャラクター周囲の光が消え、画面がほぼ真っ暗になる問題を直しました。
- **描画の修正**：メインメニューの空に出る格子模様と、草や葉が消えたり不透明になったりする問題を直しました。
- **フレームレートの改善**：毎フレーム GPU を待っていた処理をなくし、ライティングシェーダーの構造を単純にしました。

| Pocket EVO、1080p HD | 改善前 | 改善後 |
|---|---|---|
| メインメニュー | 33〜40 fps | 60 fps（アプリの上限） |
| 実プレイの平均 | 29 fps | 56 fps |

実プレイの値は Act 1 でそれぞれ数分間記録したもので、場所や状況は同一ではありません。ライティングシェーダーの改善はこの記録の後に加えたもので、録画した野営地の場面では 1 フレームあたりの時間がさらに約 9% 短くなりました。

## ビルド

Debian 13 / Ubuntu 24.04（x86_64）を想定しています。40 GB 以上の空き容量が必要です。

**1. ゲームファイルの準備。** d2r-handheld の[手順 2](https://github.com/yazzang-homelab/d2r-handheld/blob/main/docs/README.ja.md) に従ってダンプを展開すると、次の構成になります。`apply.sh` が作る `d2r-thor` フォルダーの中に `game/` として置いてください。

```
game/img/main.img
game/update/romfs/
game/aoc/<title_id>/     # DLC を所有している場合のみ
```

**2. パッチの適用とビルド。**

```bash
# 必要なツール
sudo apt-get install -y git build-essential python3 flex bison curl unzip zip cmake ninja-build \
  openjdk-21-jdk-headless aapt zipalign apksigner adb libegl-dev libgles-dev

# パッチの適用
git clone https://github.com/yazzang-homelab/d2r-thor-patch.git
cd d2r-thor-patch && ./apply.sh && cd d2r-thor

# Android NDK r27c と SDK のファイル
curl -LO https://dl.google.com/android/repository/android-ndk-r27c-linux.zip && unzip -q android-ndk-r27c-linux.zip
export ANDROID_NDK_HOME="$PWD/android-ndk-r27c"
mkdir -p android/sdk
curl -L -o platform.zip https://dl.google.com/android/repository/platform-33-ext3_r03.zip
unzip -qj platform.zip '*/android.jar' -d android/sdk
curl -L -o android/sdk/r8.jar https://dl.google.com/dl/android/maven2/com/android/tools/r8/8.5.35/r8-8.5.35.jar
keytool -genkeypair -keystore android/sdk/debug.keystore -alias androiddebugkey -storepass android -keypass android \
  -dname "CN=Android Debug" -keyalg RSA -validity 10000

# ゲームからシェーダーと画面レイアウトを生成（数分〜数十分、game/ が必要）
sh scripts/setup-envydis.sh
JOBS=4 scripts/make_assets.sh

# ネイティブライブラリと APK
bash third_party/build_android_libs.sh
bash jni/build_native.sh
bash android/build_apk.sh        # out/D2R-Thor.apk
```

シェーダー変換の最後に `2 failed` と表示されるのは正常です。

**3. インストール。**

```bash
adb shell mkdir -p /sdcard/D2RThor
adb push game/img /sdcard/D2RThor/
adb push game/update/romfs /sdcard/D2RThor/
adb push game/aoc /sdcard/D2RThor/      # DLC を所有している場合のみ
adb install -r out/D2R-Thor.apk
```

初回起動時に、すべてのファイルへのアクセス権限を求められます。許可するとデータを確認し、ゲームが始まります。

## 注意点

- **先にセーブデータをバックアップしてください。** 場所は `/sdcard/D2RThor/saves` です。
- 新しい場面に初めて入ると、シェーダーの準備で一瞬止まることがあります。一度準備したものは保存されます。
- ホーム画面に戻ってもゲームは裏で動き続け、バッテリーを消費します。遊び終えたらアプリを完全に終了してください。
- 別の署名鍵でビルドした APK は上書きインストールできません。`android/sdk/debug.keystore` を保管しておいてください。

## サポート範囲

Issue で受け付けるのは**パッチの適用、ビルド、実行時のエラー**のみです。ゲームファイル、鍵、ビルド済み APK を求める Issue は、返信せずに閉じます。

## リポジトリの構成

| パス | 内容 |
|---|---|
| `apply.sh` | d2r-handheld の指定コミットを取得し、パッチを適用して結果を検証 |
| `patches/0001` | Android アプリ、JNI、サブ画面 |
| `patches/0002` | ランタイムとレンダラー |
| `patches/0003` | シェーダー変換器とツール |
| `patches/0004` | ビルドスクリプトとテスト |

## ライセンスと注記

- パッチは [GPL-3.0](LICENSE) に従います。
- Blizzard Entertainment、Nintendo、AYN、AYANEO とは関係のない非公式プロジェクトです。商標は各所有者に帰属します。
- サブ画面で使うアイテム、ルーンワード、スキル、エリアの名称と数値の表がパッチに含まれています。名称に関する権利は Blizzard Entertainment に帰属します。
