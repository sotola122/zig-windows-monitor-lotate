<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/sotola122/zig-windows-monitor-lotate/main/resources/icon.png">
  <img alt="ScreenRotate" src="https://raw.githubusercontent.com/sotola122/zig-windows-monitor-lotate/main/resources/icon.png" width="64" align="right">
</picture>

# ScreenRotate ⌨️

> Windows ディスプレイ回転ユーティリティ — システムトレイ常駐、ホットキー操作

[![CI](https://github.com/sotola122/zig-windows-monitor-lotate/actions/workflows/build.yml/badge.svg)](https://github.com/sotola122/zig-windows-monitor-lotate/actions/workflows/build.yml)
[![Release](https://img.shields.io/github/v/release/sotola122/zig-windows-monitor-lotate)](https://github.com/sotola122/zig-windows-monitor-lotate/releases/latest)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Platform](https://img.shields.io/badge/platform-Windows%2011%20%7C%2010-blue)
![Size](https://img.shields.io/badge/size-17KB-brightgreen)

---

## 📋 概要

**ScreenRotate** は、Windows 上でモニターの画面回転をホットキーで瞬時に切り替えられる常駐型ユーティリティです。

システムトレイに常駐し、アクティブウィンドウがあるモニターを特定して回転します。マルチモニター環境でも快適に動作します。

### ✨ 特徴

- **🔄 ホットキー一発回転** — アプリを切り替えずに即座に回転
- **🖥️ アクティブモニター検出** — 現在操作中のモニターを自動認識
- **🔁 CW / CCW 両対応** — 時計回り・反時計回りの両方向
- **📟 トレイ常駐** — システムトレイで動作、右クリックメニューで終了
- **🪶 超軽量** — メモリ使用量約 1.1MB、バイナリサイズ 17KB
- **🔐 署名済み** — セルフサインド証明書で署名（誤検知対策）
- **⚡ Zig 製** — ゼロ依存、C言語非依存のピュア Zig 実装

---

## 🚀 インストール

1. [最新リリース](https://github.com/sotola122/zig-windows-monitor-lotate/releases/latest) から `ScreenRotate-ReleaseSmall.exe` をダウンロード
2. 任意のフォルダに配置（例: `C:\Tools\ScreenRotate.exe`）
3. 実行！（初回起動時のみセキュリティ警告が出る場合があります）
4. システムトレイにアイコンが表示されれば完了

> **自動起動設定（推奨）**
> ```
> Win + R → shell:startup
> → ScreenRotate.exe のショートカットを配置
> ```

---

## ⌨️ ホットキー一覧

| ホットキー | 動作 |
|-----------|------|
| `Ctrl` + `Alt` + `F9` | 時計回りに 90° 回転 (CW) |
| `Ctrl` + `Alt` + `F10` | 反時計回りに 90° 回転 (CCW) |
| `Ctrl` + `Alt` + `→` | 時計回りに 90° 回転 (CW) |
| `Ctrl` + `Alt` + `←` | 反時計回りに 90° 回転 (CCW) |
| `Ctrl` + `Shift` + `Alt` + `F9` | 時計回りに 90° 回転 (CW)* |
| `Ctrl` + `Shift` + `Alt` + `F10` | 反時計回りに 90° 回転 (CCW)* |

*他のアプリと競合する場合の代替キー

---

## 🎯 動作の仕組み

1. **アクティブウィンドウの検出**
   - `GetForegroundWindow()` で前面ウィンドウを取得
   - `GetWindowRect()` でウィンドウ座標を取得
   - 座標の中心点から属するモニターを判定

2. **回転実行**
   - Windows の `SetDisplayConfig` API を使用
   - `SDC_APPLY` + `SDC_USE_SUPPLIED_DISPLAY_CONFIG` フラグで即時適用
   - 必要に応じてモニター列挙＋全パス構成の再計算を実行

3. **トレイ常駐**
   - メッセージオンリーウィンドウでリソース最小化
   - スタックサイズ 128KB、メモリ使用量約 1.1MB

---

## 🛠️ ビルド方法

### 前提条件

- [Zig 0.14.0](https://ziglang.org/download/) 以上

### 手順

```bash
# クローン
git clone git@github.com:sotola122/zig-windows-monitor-lotate.git
cd zig-windows-monitor-lotate

# ReleaseSmall ビルド（推奨）
zig build -Dtarget=x86_64-windows -Doptimize=ReleaseSmall

# Debug ビルド（ログ出力付き）
zig build -Dtarget=x86_64-windows -Doptimize=Debug

# テスト実行
zig test src/main.zig -Dtarget=x86_64-windows

# 実行ファイル
./zig-out/bin/ScreenRotate.exe
```

### ビルドの種類

| モード | バイナリサイズ | ログ出力 | 用途 |
|-------|--------------|---------|------|
| `ReleaseSmall` | **17KB** | なし | 通常使用 |
| `Debug` | ~200KB | `screenrotator.log` に出力 | デバッグ／トラブルシュート |

---

## 📦 プロジェクト構成

```
zig-windows-monitor-lotate/
├── .github/workflows/build.yml   # CI/CD (test, build, release)
├── src/
│   └── main.zig                  # 本体 (Zig, Win32 API)
├── resources/
│   └── app.rc                    # VERSIONINFO リソース
├── certs/
│   └── ScreenRotate.pfx          # 自己署名証明書
├── build.zig                     # ビルド設定
├── build.zig.zon                 # パッケージ定義
└── README.md                     # このファイル
```

---

## ⚙️ 技術スタック

| 項目 | 内容 |
|------|------|
| 言語 | [Zig](https://ziglang.org/) 0.14.0 |
| API | Win32 API (user32, kernel32, shell32) |
| 画面回転 | `SetDisplayConfig` (CCD API) |
| ホットキー | `RegisterHotKey` |
| トレイアイコン | `Shell_NotifyIconW` |
| CI/CD | GitHub Actions |
| 署名 | osslsigncode + 自己署名証明書 |

---

## 🔒 セキュリティ注意事項

- 自己署名証明書で署名されています（ルートCA認証局による署名ではありません）
- 一部のセキュリティソフト（特にSymantec Endpoint Protection等）が初回のみ警告することがあります
- ご自身の責任でご使用ください

---

## 📄 ライセンス

MIT License — 詳細は [LICENSE](LICENSE) を参照してください。

---

## 🙏 謝辞

- [Zig Programming Language](https://ziglang.org/) — 素晴らしいコンパイラと標準ライブラリ
- プロジェクトアイコンは自作 ([Pillow](https://python-pillow.org/) で生成)
