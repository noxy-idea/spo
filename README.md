# EeveeSpotify for Android

Spotify (com.spotify.music) を Zygisk で hook し、Premium 相当の状態にする KernelSU / Zygisk Next 用モジュール。
EeveeSpotify (iOS) の DynamicPremium を Android の ProductState に置き換えた実装。

## ビルド
Actions の build を実行。pine は CI が取得する。生成物は Release に APK と zip。

## インストール
1. app-release.apk をインストール
2. EeveeAndroid.zip をフラッシュ
3. Spotify 再起動 → 設定内の項目で状態確認

## 不可（サーバ側）
Lossless / Jam ホスト / AI DJ / Spotify Connect
