# MuseShell

「器（シェル）」型の万能アプリです。ネイティブの道具箱を一通り先積みしておき、
後からの機能追加は **サーバー側に置いた定義ファイル（JSON）と JavaScript の差し替えだけ** で行えるようにしてあります。
再ビルド・再インストールなしに、別のアプリのように振る舞わせることが狙いです。

- SwiftUI / Swift 5 / iOS 17.0以上 / iPad専用
- Bundle ID: `com.takishita.museshell`
- 外部依存なし（Apple標準フレームワークのみ）

## タブ構成

| タブ | 内容 |
|---|---|
| ランチャー | リモートパッケージ（JSON）を取得して画面を動的生成。同梱サンプル付きでオフラインでも試せる |
| JSコンソール | JavaScriptCore で JS を実行。`native` ブリッジ経由でネイティブ機能を呼べる |
| 道具箱 | デバイス情報 / モーション / 音声認識 / 読み上げ / 写真OCR / カメラ / PencilKit / 通知 |
| Web | URLバー付き WKWebView（ランチャーの navigate からも開ける） |
| 設定 | パッケージURL・WebホームURL、変数一覧、注意書き、バージョン |

## 道具箱の中身

- デバイス情報: モデル・機種ID・OS・バッテリー・ストレージ・画面・**ハプティクス対応可否**
- モーションセンサー: 加速度・ジャイロのライブ表示（CoreMotion、約10Hz）
- 音声認識: 日本語（ja-JP）、権限フロー付き（Speech / AVFoundation）
- 読み上げ: AVSpeechSynthesizer（日本語音声）
- 写真OCR: 写真を選んで文字認識（日本語＋英語、PhotosUI / Vision）
- カメラ撮影: UIImagePickerController（不可用時は写真ライブラリへフォールバック）
- お絵描き: PencilKit（ペン／消しゴム／クリア／ストローク数）
- 通知とハプティクス: ローカル通知テスト（許可＋5秒後）。ハプティクスは対応デバイスでのみテストボタンを表示

### ハプティクスについて（重要）

**iPad には Taptic Engine が搭載されておらず、振動ハードウェア自体が存在しません。**
そのため MuseShell のハプティクス経路（道具箱・JS の `native.haptic()`・パッケージの `haptic` アクション）は、
まず `CHHapticEngine.capabilities().supportsHaptics` で対応可否を確認し、非対応なら無言で失敗せず
「このデバイスはハプティクス非対応です」とログ／画面に出すようにしてあります。コード経路自体は残してあるので、iPhone ではそのまま動作します。

## リモートパッケージ

ランチャーが読み込む JSON の仕様は [`remote_apps/README.md`](remote_apps/README.md) にあります。
実例は `remote_apps/sample_package.json`（アプリ内蔵サンプルと同一内容）です。

要点:

- 要素: `text` / `heading` / `button` / `textfield` / `image` / `divider` / `toggle`
- アクション: `notify` / `speak` / `haptic` / `openURL` / `http` / `runJS` / `setVar` / `getVar` / `increment` / `decrement` / `navigate` / `copy`
- 変数は `{{変数名}}` で文字列に埋め込め、JS の `native.storageGet/Set` とも共有されます

### JS ブリッジ（`native` オブジェクト）

`native.log(x)` / `native.notify(title, body)` / `native.speak(text)` / `native.haptic()` /
`native.fetchSync(url)`（同期GET、スレッドをブロックします） / `native.deviceModel()` / `native.osVersion()` /
`native.batteryLevel()` / `native.storageGet(key)` / `native.storageSet(key, value)` /
`native.clipboardSet(text)` / `native.clipboardGet()` / `native.now()`

## ビルドとインストールの流れ

```
Muse がコードを書く（このリポジトリ）
  → GitHub に push
  → GitHub Actions (macOS) が署名なし IPA をビルド
  → IPA をダウンロード
  → Windows の Sideloadly で無料 Apple ID で署名して iPad mini にインストール
  → （任意）以後は SideStore で iPad 単体で更新
```

Mac は不要です。ビルドは GitHub Actions の macOS ランナーが担います。

- push（main）または Actions タブからの手動実行で `Build IPA` ワークフローが走ります
- 完了したら実行ページ下部の Artifacts から `MuseShell-ipa` をダウンロードし、zip を展開して `MuseShell.ipa` を取り出します
- デベロッパーモードは、初回のサイドロードを試みた後に 設定 → プライバシーとセキュリティ に出現します

## ハードな限界（先に知っておくこと）

- **器に先積みしていない能力は後から足せません。** 新しいフレームワークや、Info.plist に宣言文が無い権限（カメラ・マイク等）が必要になったら、器自体の再ビルドが必要です。そのため Info.plist には想定できる権限宣言を一通り入れてあります
- **署名は7日で切れます。** 無料の個人開発用署名のためです。期限前に Sideloadly で入れ直すか、SideStore の自動更新を使ってください（アプリのデータは保持されます）
- 無料署名では使えないものがあります: プッシュ通知、In-App Purchase、本格的な iCloud コンテナ等
- アプリ名とアイコンは固定です（画面内のタイトルはパッケージで自由に変えられます）
- リモートパッケージ／JS は実質コード実行です。読み込むのは自分のサーバーのものだけにしてください

## 検証について

このプロジェクトは Linux VM 上で、プロジェクトファイルの整合性（参照実在・ID一意性・スキーム整合）、
ワークフロー YAML と Info.plist のパース、サンプル JSON の妥当性を検証してあります。
Swift のコンパイル自体は GitHub Actions の初回ビルドが最初の検証になります。
