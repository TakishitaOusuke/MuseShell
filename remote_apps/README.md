# リモートパッケージ フォーマット

MuseShell の「ランチャー」タブが読み込む JSON の仕様です。
この形式の JSON を自分のサーバー（自宅・会社の LAN 内サーバーや Tailscale 経由のマシンなど）に置き、
ランチャーの URL 欄にその URL を入れて「取得」を押すと、定義どおりの画面が組み立てられます。
再ビルド・再インストールは不要です。

同梱の実例: `sample_package.json`（アプリ内蔵サンプルと同一内容）。

## 全体構造

```json
{
  "title": "画面タイトル（任意）",
  "onLoad": [ /* 読み込み時に実行するアクション列（任意） */ ],
  "elements": [ /* 画面要素の配列（必須） */ ]
}
```

## 要素（elements）

| type | 意味 | 主なフィールド |
|---|---|---|
| `heading` | 見出し | `text` |
| `text` | 本文テキスト | `text` |
| `divider` | 区切り線 | なし |
| `button` | ボタン（タップで actions を実行） | `label`, `actions` |
| `textfield` | 入力欄＋保存ボタン（保存で変数へ書き込み） | `label`, `key`, `placeholder`（任意） |
| `toggle` | 変数の真偽表示・切替スイッチ | `label`, `key` |
| `image` | URL から画像を表示 | `url` |

- `text` / `heading` の文字列では `{{変数名}}` が使えます。表示時に変数の値へ置換されます（未設定の変数は空文字）。
- `textfield` の `key` が変数名です。保存ボタンを押すと入力値がその変数に保存され、他の要素やアクションから `{{key}}` で参照できます。
- `toggle` は変数の値が `"true"` のとき ON として表示され、切り替えると `"true"` / `"false"` が書き込まれます。

## アクション（actions）

ボタンや `onLoad` に書く、実行命令の配列です。上から順に実行されます。

| type | 動作 | フィールド |
|---|---|---|
| `notify` | ローカル通知を予約 | `title`, `body`, `delaySec`（遅延秒、省略時1） |
| `speak` | テキストを読み上げ（日本語音声） | `text` |
| `haptic` | ハプティクス（振動） | `style`（light/medium/heavy/success/warning/error/selection） |
| `openURL` | URL を既定ブラウザ等で開く | `url` |
| `http` | HTTP リクエストを送る | `method`（省略時 GET）, `url`, `body`（任意）, `showResult`（結果をログに表示、省略時 true） |
| `runJS` | JavaScript を実行（JSコンソールと同じ `native` ブリッジが使える） | `script` |
| `setVar` | 変数へ値を保存 | `key`, `value` |
| `getVar` | 変数の値を実行ログに表示 | `key` |
| `increment` | 変数を整数として +amount | `key`, `amount`（任意、省略時1） |
| `decrement` | 変数を整数として -amount | `key`, `amount`（任意、省略時1） |
| `navigate` | Web タブで URL を開く | `url` |
| `copy` | テキストをクリップボードへコピー | `text` |

- `notify` の `title` / `body`、`speak` の `text`、`http` の `url` / `body`、`copy` の `text`、`setVar` の `value` では `{{変数名}}` 置換が効きます。
- 実行結果やエラーはランチャー下部の「実行ログ」に表示されます。

## ハプティクスについての注意

`haptic` アクションは、デバイスに振動ハードウェア（Taptic Engine）がある場合のみ動作します。
**iPad には Taptic Engine が搭載されていないため、`haptic` を実行しても振動せず、実行ログに「このデバイスはハプティクス非対応です」と表示されます。** これは仕様です（iPhone では動作します）。

## 変数について

- 変数はアプリ内の共有キーバリューストアに保存され、アプリを終了しても保持されます（UserDefaults）。
- JSコンソールの `native.storageGet` / `native.storageSet` と同じストアを共有します。パッケージ側で保存した値を JS から読む、といった連携ができます。
- 設定タブで現在保存されている変数の一覧を確認できます。

## セキュリティ注意

パッケージは「画面定義＋実行命令」であり、`runJS` を含めば実質的にコード配布と同じです。
**読み込むのは自分の管理するサーバーのものだけにしてください。** 不特定の公開 URL のパッケージは読み込まないでください。
