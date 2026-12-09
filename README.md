# ScreenRotate ⌨️

> Windows ディスプレイ回転ユーティリティ — システムトレイ常駐、ホットキー操作

[![CI](https://github.com/sotola122/zig-windows-monitor-lotate/actions/workflows/ci.yml/badge.svg)](https://github.com/sotola122/zig-windows-monitor-lotate/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/sotola122/zig-windows-monitor-lotate)](https://github.com/sotola122/zig-windows-monitor-lotate/releases/latest)
![Platform](https://img.shields.io/badge/platform-Windows%2011%20%7C%2010-blue)
![Size](https://img.shields.io/badge/size-22KB-brightgreen)

---

## 📋 概要

**ScreenRotate** は、Windows 上でモニターの画面回転をホットキーで瞬時に切り替えられる常駐型ユーティリティです。

システムトレイに常駐し、アクティブウィンドウがあるモニターを特定して回転します。マルチモニター環境でも快適に動作します。

### ✨ 特徴

- **🔄 ホットキー一発回転** — アプリを切り替えずに即座に回転
- **🖥️ アクティブモニター検出** — 現在操作中のモニターを自動認識
- **🔁 CW / CCW 両対応** — 時計回り・反時計回りの両方向
- **📟 トレイ常駐** — システムトレイで動作、右クリックメニューで終了
- **🪶 超軽量** — メモリ使用量約 1.1MB、バイナリサイズ 22KB
- **🔐 署名済み** — リリースの exe と MSI はセルフサインド証明書で署名（誤検知対策）
- **⚡ Zig 製** — ゼロ依存、C言語非依存のピュア Zig 実装

---

## インストール

### MSI インストーラー（推奨）

リリースごとに、署名付きのユーザー単位 MSI `ScreenRotate-v<バージョン>-x64.msi` を配布しています。管理者権限は不要で、次をインストールします。

- `%LOCALAPPDATA%\Programs\ScreenRotate` に `ScreenRotate.exe`、`LICENSE`、`ScreenRotate-codesign.cer`（署名用の公開証明書）
- スタートメニューの `ScreenRotate` ショートカット
- サインイン時の自動起動（既定でオン）。現在のユーザーの `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` に登録します

ScreenRotate はトレイ常駐のホットキーアプリでコマンドラインから呼び出さないため、PATH は変更しません。

インストールしただけではアプリは起動しません。スタートメニューから起動するか、次回のサインインを待ってください。スタートメニューや exe から起動すると、起動の確認として「ScreenRotate is running」の通知（バルーン）が出ます。サインイン時の自動起動では出ません（Run キーの値に `--autostart` を付けてあります）。アイコンが見当たらないときは「[アイコンが見えないとき](#アイコンが見えないとき)」を見てください。

自動起動を使わない場合は、インストール時にプロパティを指定します。

```powershell
msiexec /i ScreenRotate-v1.2.0-x64.msi AUTOSTART=0
```

`/qn` を付けるとサイレントインストールになります。自動起動の設定は新しいバージョンへ引き継がれないため、アップグレード時も `AUTOSTART=0` を指定してください。

新しい MSI をインストールすると、古いバージョンが置き換わります（アップグレード）。実行中の `ScreenRotate.exe` は、アップグレードとアンインストールのときにインストーラーが終了させます。ScreenRotate が保存する設定は「Extend new displays」の 1 つだけで、ウィンドウも画面に表示しない隠しウィンドウだけです。インストーラーはまずこの隠しウィンドウへ終了メッセージを送り、アプリは自分で終了します。応答しない場合に限り、プロセスを強制終了します（`TerminateProcess`）。強制終了したときにトレイにアイコンが残って見える場合は、マウスを重ねると消えます。

アンインストールは「設定 > アプリ > インストールされているアプリ」から行います。発行元は `sotola122` と表示され、自動起動の登録も削除されます。「Extend new displays」の設定（レジストリ値 `ExtendNewDisplays`）は削除しません。アップグレードのたびに設定が消えないようにするためで、不要なら「[新しいディスプレイを拡張表示にする](#新しいディスプレイを拡張表示にする)」に書いたキーを手で削除してください。

v1.0.0 の exe を `shell:startup` のショートカットで自動起動していた場合は、MSI をインストールする前に、トレイから v1.0.0 を終了し、そのショートカットを消してください。残っていると、サインイン時に 2 つが起動し、後から起動した方はホットキーを登録できません。

### exe 単体

1. [最新リリース](https://github.com/sotola122/zig-windows-monitor-lotate/releases/latest) から `ScreenRotate-v<バージョン>-x64.exe` をダウンロード
2. 任意のフォルダに配置して実行（初回のみセキュリティ警告が出る場合があります）
3. 起動すると「ScreenRotate is running」の通知が出て、システムトレイにアイコンが表示されます（見当たらないときは「[アイコンが見えないとき](#アイコンが見えないとき)」）。終了はアイコンの右クリックメニューの `Exit`

自動起動したい場合は、`Win + R` で `shell:startup` を開き、`ScreenRotate.exe` のショートカットを置いてください。MSI を使えば自動起動も含めて設定されます。

### 発行元を信頼する（任意）

MSI と exe は、公的な認証局ではなく自分で発行した証明書で署名しています。そのため、信頼するまでは Windows が発行元を不明と表示することがあります（SmartScreen など）。信頼しなくてもインストールと実行はできます。

信頼する場合は、リリースから `ScreenRotate-codesign.cer` と `ScreenRotate-codesign.cer.txt` をダウンロードします。テキストファイルには、サブジェクト、発行者、有効期間、SHA-256 と SHA-1 のフィンガープリントが書かれています。次のコマンドの出力と一致することを確認してください。

```powershell
certutil -hashfile ScreenRotate-codesign.cer SHA256
certutil -hashfile ScreenRotate-codesign.cer SHA1
```

確認できたら、PowerShell で次を実行します。

```powershell
Import-Certificate -FilePath ScreenRotate-codesign.cer -CertStoreLocation Cert:\CurrentUser\TrustedPublisher
Import-Certificate -FilePath ScreenRotate-codesign.cer -CertStoreLocation Cert:\CurrentUser\Root
```

- `TrustedPublisher` は、この証明書で署名されたソフトウェアを、受け入れる発行元として扱います。
- `Root` は、この証明書を現在のユーザーの信頼されたルートにし、署名全体が有効と検証されるようにします。確認ダイアログが出ます。この証明書にたどり着くものすべてに効くため、信頼できる場合だけ実行してください。

どちらもユーザー単位で、該当ストアから証明書を削除すれば元に戻せます。

署名の確認は次のとおりです。

```powershell
Get-AuthenticodeSignature .\ScreenRotate-v1.2.0-x64.msi | Format-List Status, StatusMessage, SignerCertificate
```

上のストアに証明書がない場合、`Status` は `UnknownError`（チェーンが信頼されたルートに届かない）になります。署名者の拇印が `ScreenRotate-codesign.cer.txt` の SHA-1 と一致することを確認してください。

### ダウンロードの検証

リリースの `SHA256SUMS` に、各ファイルの SHA-256 が書かれています。ダウンロードしたファイルと同じフォルダで確認します。

```powershell
Get-FileHash .\ScreenRotate-v1.2.0-x64.msi -Algorithm SHA256
```

出力を `SHA256SUMS` の該当行と比べてください。Linux や macOS では `sha256sum --check --ignore-missing SHA256SUMS` が使えます。

リポジトリが公開されている間は、MSI と exe に GitHub Actions のビルド来歴の証明（attestation）も付きます。GitHub は個人アカウントの private リポジトリでは attestation を作らないので、private の間に作ったリリースには付きません（`SHA256SUMS` と署名で確認してください）。付いているリリースでは、[GitHub CLI](https://cli.github.com/) で、そのファイルがこのリポジトリのリリースワークフローで作られたことを確認できます。

```powershell
gh attestation verify .\ScreenRotate-v1.2.0-x64.msi --repo sotola122/zig-windows-monitor-lotate
gh attestation verify .\ScreenRotate-v1.2.0-x64.exe --repo sotola122/zig-windows-monitor-lotate
```

### リリースの内容

`v*` のタグをプッシュすると `release` ワークフローが動きます。タグが `build.zig.zon` のバージョンと一致することと、CI と同じ検査（`zig fmt`、ロジックテスト、Windows 上のテスト、ビルド、MSI の生成）を確認してから、exe と MSI に署名し、**下書き**の GitHub リリースを作ります（自動では公開しません）。アセットは次のとおりです。

- `ScreenRotate-v<バージョン>-x64.msi`（署名済み）
- `ScreenRotate-v<バージョン>-x64.exe`（署名済み）
- `ScreenRotate-v<バージョン>-x64-debug.zip`（Debug ビルドの exe と pdb。署名なし）
- `ScreenRotate-codesign.cer` と `ScreenRotate-codesign.cer.txt`（公開証明書とそのフィンガープリント）
- `SHA256SUMS`
- `LICENSE`

CI は push と Pull Request のたびに、署名していない MSI などをワークフローのアーティファクトとしてアップロードします。動作確認用で、配布には使いません。

---

## ⌨️ ホットキー一覧

| ホットキー | 動作 |
|-----------|------|
| `Ctrl` + `Alt` + `→` | 時計回りに 90° 回転 (CW) |
| `Ctrl` + `Alt` + `←` | 反時計回りに 90° 回転 (CCW) |

### ホットキーを登録できないとき

ScreenRotate は 1 ユーザーにつき 1 つだけ動きます。すでに動いているときにもう一度起動すると、動いている方が「ScreenRotate is running」の通知をもう一度出し、2 つ目は何も表示せずに終了します（動いている方のウィンドウが見つからないときだけ「ScreenRotate is already running」と表示します）。

起動時に「Ctrl+Alt+Left and Ctrl+Alt+Right are already used by another program」と表示されて終了する場合は、別のプログラムがこのホットキーを使っています。よくある原因は次の 2 つです。

- 古い ScreenRotate（v1.0.0 など）が動いている。v1.0.0 には二重起動の検出がないため、v1.1.1 からは区別できません。トレイかタスクマネージャーから終了し、`shell:startup` のショートカットも消してください。
- グラフィックドライバーの回転用ホットキー。Intel のドライバーは同じ `Ctrl` + `Alt` + 矢印キーを使います。Intel Graphics Command Center の「システム > ホットキー」でオフにしてください。

片方のホットキーだけが使われているときは、警告を出して、もう片方だけで動きます。

### アイコンが見えないとき

ScreenRotate が動いていても、Windows 11 は新しい通知領域のアイコンを、タスクバー右端の `^` を押すと開く隠れたアイコンの領域（オーバーフロー）に入れます。画面には何も出ないため、起動していないように見えることがあります。

- `^` を押して、ScreenRotate のアイコンを探してください。
- 常にタスクバーへ表示するには、「設定 > 個人用設定 > タスク バー > その他のシステム トレイ アイコン」で `ScreenRotate` をオンにします。
- スタートメニューや exe から起動したときは「ScreenRotate is running」の通知が出ます。通知が出たら動作しています。もう一度起動すると、同じ通知をもう一度出します。
- アイコンを右クリックするとメニューが開きます。先頭に `ScreenRotate v<バージョン>` とホットキー（`Ctrl+Alt+Right / Ctrl+Alt+Left`）が灰色で表示され、続いて設定 `Extend new displays`（オンのときチェック付き。「[新しいディスプレイを拡張表示にする](#新しいディスプレイを拡張表示にする)」を参照）があり、`Exit` で終了します。
- サインイン直後などシェルの準備ができていないときは、2 秒ごとに最大 2 分間、アイコンの追加をやり直します。Explorer を再起動したときも、アイコンを自分で追加し直します。
- 通知が出ないときは、Windows の集中モード（応答不可）や、設定の通知が `ScreenRotate` でオフになっていないか確認してください。


### 新しいディスプレイを拡張表示にする

トレイメニューの `Extend new displays` をオンにすると、外部ディスプレイを新しくつないだときに、Windows が「複製」にしてしまった場合だけ「拡張」に切り替えます。切り替えたときは「Switched to Extend」の通知が出ます。既定はオフです。

- ディスプレイの接続を検出してから約 1.5 秒待って（構成が落ち着くのを待って）、接続中のディスプレイの数が前回の確認より増えていて、かつ現在の表示モードが「複製」のときだけ動きます。
- ディスプレイが増えていないときは何もしません。`Win` + `P` で自分で「複製」を選んだ場合や、解像度の変更、ScreenRotate 自身の回転では切り替えません。
- 「拡張」「PC 画面のみ」「2 番目の画面のみ」になった場合も、何もしません。
- 設定は現在のユーザーのレジストリ `HKCU\Software\sotola122\ScreenRotate` の `ExtendNewDisplays`（`REG_DWORD`、0 または 1）に保存します。起動時に読み込みます。MSI が同じキーに書く `Installed` の値は、設定を切り替えても変わりません。

---

## 🎯 動作の仕組み

1. **アクティブウィンドウの検出**
   - `GetForegroundWindow()` で前面ウィンドウを取得
   - `GetWindowRect()` でウィンドウ座標を取得
   - 座標の中心点から属するモニターを判定
   - 前面ウィンドウの中心点を含むモニターのうち、パスの順で最初のものを回転対象にする（モニターの右端・下端は含まない）
   - どのモニターにも含まれない場合、前面ウィンドウが取得できない場合（中心点は (0,0) 扱い）は最初のパスのモニターを回転する

2. **回転実行**
   - Windows の `SetDisplayConfig` API を使用
   - `SDC_APPLY` + `SDC_USE_SUPPLIED_DISPLAY_CONFIG` フラグで即時適用
   - 必要に応じてモニター列挙＋全パス構成の再計算を実行

3. **トレイ常駐**
   - 画面に表示しない隠しトップレベルウィンドウで動作（`TaskbarCreated` を受け取り、Explorer の再起動後にアイコンを戻す。インストーラーの終了メッセージも受け取る）
   - 起動時の通知（バルーン）と、2 回目の起動からの再表示要求は登録メッセージ `ScreenRotate.ShowRunning` で伝える
   - スタックサイズ 128KB、メモリ使用量約 1.1MB

---

## 開発

### 前提条件

- [Zig 0.14.0](https://ziglang.org/download/) 以上
- 形式検証を手元で実行する場合のみ: [elan](https://github.com/leanprover/elan)（`formal/lean-toolchain` が Lean v4.36.0 を指定）

### ビルド

```bash
# クローン
git clone git@github.com:sotola122/zig-windows-monitor-lotate.git
cd zig-windows-monitor-lotate

# ReleaseSmall ビルド（推奨）
zig build -Doptimize=ReleaseSmall

# Debug ビルド（ログ出力付き）
zig build -Doptimize=Debug

# 実行ファイル
./zig-out/bin/ScreenRotate.exe
```

バージョンは `build.zig.zon` の `.version` だけに書かれています。トレイアイコンのツールチップとウィンドウ名はビルド時にここから読み込まれます。

exe はどのマシンでビルドしても x86-64 Windows の baseline CPU（SSE2 まで）向けになります（`build.zig` で固定）。ビルドしたマシンの CPU 向けにすると、その CPU にしかない命令が入り、ほかの PC では起動直後に `0xC000001D`（不正な命令）で落ちます。v1.1.0〜v1.1.2 はこれで AVX-512 の命令を含んでいました。CI と release workflow は `.github/scripts/check-cpu-baseline.sh` で、baseline を超える命令がないことを確かめます。

| モード | バイナリサイズ | ログ出力 | 用途 |
|-------|--------------|---------|------|
| `ReleaseSmall` | **18KB** | なし | 通常使用 |
| `Debug` | ~1MB | `screenrotator.log` に出力 | デバッグ／トラブルシュート |

### テスト

Win32 を呼ぶコードは `src/main.zig` だけです。判断の部分（次の向き、`DMDO_*` と `DISPLAYCONFIG_ROTATION` の対応、幅と高さを入れ替えるか、前面ウィンドウの中心からの対象モニターの選択、ホットキー ID から方向への対応）は `src/logic.zig` に切り出してあり、OS に依存せずにテストできます。

```bash
# OS に依存しないロジックのテスト（Linux / macOS / Windows のどこでも実行可能）
zig build test-logic

# すべてのテスト（Win32 構造体のサイズ・オフセットの確認を含む。Windows 上で実行）
zig build test

# モニター選択のファジング（Ctrl+C で止めるまで続く）
zig build fuzz-logic --fuzz

# フォーマット確認
zig fmt --check build.zig src
```

| テスト | 確認すること |
|--------|--------------|
| `src/logic.zig` | すべての向き・方向の組、CW と CCW が打ち消し合うこと、CW 4 回で元に戻ること、対応が 1 対 1 であること、幅と高さの入れ替えが縦横の変化と一致すること、モニター選択（端、負の座標、重なり、複数モニター）、乱数による配置と Lean のモデルとは別の書き方の判定との照合、ファジング |
| `src/lean_vectors.zig` | `formal/vectors/*.json`（Lean が出力）を `logic.zig` に流して完全一致を確認 |
| `src/main.zig` | `DEVMODEW` や `DISPLAYCONFIG_*` などの構造体が Windows SDK（x64）のサイズ・オフセットと一致すること、モード配列から各パスの領域を読み取る処理 |

### 形式検証

`formal/` は [Lean 4](https://lean-lang.org/) のプロジェクトです。`src/logic.zig` の関数を Lean で書き直し（`Formal/Orientation.lean`、`Formal/Monitor.lean`）、次を証明しています。`sorry`、`native_decide`、追加の公理は使いません（`Formal/Axioms.lean` がビルド時に確認します）。

- 向き: CW と CCW が打ち消し合う、同じ方向の 4 回で元に戻る、どの 1 回も向きを変える、有効値の写像が 1 対 1、範囲外の値は既定の向き（0°）として扱われる、幅と高さは縦横が変わるときだけ入れ替わる（フォールバックの 1 回は常に入れ替わる）
- 回転の 1 回（現在値の読み取り、次の値、書き戻し）: 4 回で元に戻る、逆方向の 2 回が打ち消し合う、書き戻しは `rotation` 以外を変えない
- モニター選択: 点を含むモニターがあればその 1 つを返し、先に一致したものが優先される、なければ 0 を返す、右端・下端は含まれない、境界を共有する 2 つのモニターでは右側が選ばれる、前面ウィンドウの中心は（空でない）ウィンドウ自身に含まれる

```bash
cd formal
lake build          # 証明と公理の確認
lake exe vectors    # formal/vectors/*.json を再生成（差分が出てはいけない）
cd ..
zig build test-logic
```

Lean のモデルと Zig の実装は、`lake exe vectors` が書き出すテストベクタ（`formal/vectors/`）で結びつけています。`.github/workflows/lean.yml` が Pull Request ごとに証明、公理の確認、カーネルでの再検証（`leanchecker`）、ベクタが最新であること、`zig build test-logic` の実行を確認します。

## 📦 プロジェクト構成

```
zig-windows-monitor-lotate/
├── .github/                      # CI/CD (ci, release)、スクリプト、composite action
├── installer/
│   └── ScreenRotate.wxs          # MSI (WiX v5)
├── src/
│   ├── main.zig                  # 本体 (Zig, Win32 API)
│   ├── logic.zig                 # OS に依存しない判断（向き、モニター選択）
│   ├── lean_vectors.zig          # Lean のテストベクタとの照合テスト
│   └── test_logic.zig            # zig build test-logic の起点
├── formal/                       # Lean 4 による証明とテストベクタ
├── resources/
│   └── app.rc                    # VERSIONINFO リソース
├── build.zig                     # ビルド設定
├── build.zig.zon                 # パッケージ定義
└── README.md                     # このファイル
```

---

## ⚙️ 技術スタック

| 項目 | 内容 |
|------|------|
| 言語 | [Zig](https://ziglang.org/) 0.14.0 |
| API | Win32 API (user32, kernel32, shell32, advapi32) |
| 画面回転 | `SetDisplayConfig` (CCD API) |
| ホットキー | `RegisterHotKey` |
| トレイアイコン | `Shell_NotifyIconW` |
| CI/CD | GitHub Actions |
| 署名 | signtool + 自己署名証明書（リリースワークフローのみ） |
| インストーラー | WiX Toolset v5 (MSI) |

---

## 🔒 セキュリティ注意事項

- 自己署名証明書で署名されています（ルートCA認証局による署名ではありません）。信頼する手順と確認方法は「インストール」を参照してください
- 署名用の秘密鍵はリポジトリに含まれません。GitHub Actions のシークレットにのみあります
- 一部のセキュリティソフト（特にSymantec Endpoint Protection等）が初回のみ警告することがあります
- ご自身の責任でご使用ください

---

## 📄 ライセンス

MIT License — 詳細は [LICENSE](LICENSE) を参照してください。

---

## 🙏 謝辞

- [Zig Programming Language](https://ziglang.org/) — 素晴らしいコンパイラと標準ライブラリ
- プロジェクトアイコンは自作 ([Pillow](https://python-pillow.org/) で生成)
