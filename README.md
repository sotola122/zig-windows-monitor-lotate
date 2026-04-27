# Screen Rotate

Windows 11 画面回転ショートカットユーティリティ

Zig + Win32 API (ChangeDisplaySettingsExW) で実装された、コマンドラインからディスプレイの向きを回転させるツールです。

## 使い方

```powershell
screen-rotate -r 90          # 90度回転
screen-rotate -c              # 次の向きにサイクル (0→90→180→270→0)
screen-rotate -l              # 利用可能なディスプレイ一覧
screen-rotate -r 180 -d 1     # ディスプレイ1を180度回転
```

## オプション

| オプション | 説明 |
|-----------|------|
| `-r, --rotate <0/90/180/270>` | 特定の角度に回転 |
| `-c, --cycle` | 次の向きにサイクル（デフォルト動作） |
| `-d, --display <index>` | 対象ディスプレイ（デフォルト: 0） |
| `-l, --list` | ディスプレイ一覧表示 |
| `-h, --help` | ヘルプ表示 |

## ビルド

```bash
# Windows向けクロスコンパイル（Linux/macOSからでも可）
zig build -Dtarget=x86_64-windows -Doptimize=ReleaseSafe

# ビルド結果
./zig-out/bin/screen-rotate.exe
```

## ライセンス

MIT
