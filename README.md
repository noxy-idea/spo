# EeveeSpotify for Android

Spotify (com.spotify.music) を Xposed で hook する。
EeveeSpotify (iOS) の DynamicPremium を Android の ProductState に置き換えた実装。

Vector / LSPosed 用の Xposed モジュール。

## ビルド
- CI: Actions の build を実行
- ローカル: `bash scripts/dev.sh`

## インストール
1. app-debug.apk をインストール
2. Vector でモジュールを有効化（スコープの推奨欄に Spotify が出る）
3. Spotify を強制停止して起動
4. Spotify の設定内の項目、またはアプリ本体から状態を確認

## 一時停止 / 巻き戻し
- 全停止: `/sdcard/Download/eevee_off` を作って Spotify 再起動
- 個別停止: `/sdcard/Download/eevee_hooks.json` に `{"plan_line":false}` など
- リポジトリを戻す: `bash scripts/undo.sh`
- 現状を保存: `bash scripts/snap.sh`

## 状態ファイル
`/sdcard/Download/eevee_status.json`（フォールバックで Spotify の files 配下）

## 不可（サーバ側）
Lossless / Jam ホスト / AI DJ / Spotify Connect
