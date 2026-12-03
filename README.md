# EeveeSpotify for Android

Spotify (com.spotify.music) を Zygisk で hook し、Premium 相当の状態にする KernelSU / Zygisk Next 用モジュール。
EeveeSpotify (iOS) の DynamicPremium を Android の ProductState に置き換えた実装。

## ビルド
Actions の build を実行。ArtHook は CI が固定リビジョンを取得し、arm64-v8a 向けにビルドする。APK は Android の debug keystore で署名するため、そのままインストール可能。Actions の成果物または Release から APK と zip を取得する。
CI の debug keystore は実行ごとに異なるため、新しい APK に更新する場合は、既存アプリをアンインストールしてからインストールする。

## インストール
1. app-debug.apk をインストール
2. EeveeAndroid.zip をフラッシュ
3. Spotify 再起動 → 設定内の項目で状態確認

## 不可（サーバ側）
Lossless / Jam ホスト / AI DJ / Spotify Connect
