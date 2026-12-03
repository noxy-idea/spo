# EeveeSpotify for Android

Spotify (com.spotify.music) を Xposed で hook し、Premium 相当の状態にする。
EeveeSpotify (iOS) の DynamicPremium を Android の ProductState に置き換えた実装。

Vector / LSPosed 用の Xposed モジュール。Zygisk の zip は不要。

## ビルド
Actions の build を実行。`app-debug.apk` が artifact に出る。

## インストール
1. app-debug.apk をインストール
2. Vector でモジュールを有効化し、スコープに `com.spotify.music` を追加
3. Spotify を強制停止して起動
4. Spotify の設定内の項目から状態を確認

Zygisk 版の zip を併用すると二重フックになるので外すこと。

## 不可（サーバ側）
Lossless / Jam ホスト / AI DJ / Spotify Connect
