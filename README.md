# EeveeSpotify for Android

Spotify (com.spotify.music) を Zygisk で hook し、Premium 相当の状態にする KernelSU / Zygisk Next 用モジュール。
EeveeSpotify (iOS) の DynamicPremium を Android の ProductState に置き換えた実装。

## ビルド
Actions の build を実行。ArtHook は CI が固定リビジョンを取得し、arm64-v8a 向けにビルドする。生成物は Release に APK と zip。
署名付き APK のビルドには、リポジトリの Actions Secrets に `ANDROID_KEYSTORE_BASE64`、`ANDROID_KEYSTORE_PASSWORD`、`ANDROID_KEY_ALIAS`、`ANDROID_KEY_PASSWORD` を設定する。keystore は Base64 エンコードして登録し、秘密鍵やパスワードをリポジトリにコミットしない。

## インストール
1. app-release.apk をインストール
2. EeveeAndroid.zip をフラッシュ
3. Spotify 再起動 → 設定内の項目で状態確認

## 不可（サーバ側）
Lossless / Jam ホスト / AI DJ / Spotify Connect
