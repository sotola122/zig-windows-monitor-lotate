# ScreenRotate

Windows 11 画面回転ショートカットユーティリティ

Zig + Win32 API で実装された、画面回転を**ホットキー一発**で実行するGUIツールです。
タスクトレイに常駐し、システム全体でグローバルホットキーをフックします。

## 使い方

`ScreenRotate.exe` を起動するだけで、タスクトレイに常駐します。

| ホットキー | 動作 |
|-----------|------|
| `Ctrl + Alt + →` (右矢印) | 時計回りに90°回転 |
| `Ctrl + Alt + ←` (左矢印) | 反時計回りに90°回転 |
| `Ctrl + Alt + ↑` (上矢印) | 時計回りに90°回転（同上） |

**終了するには**: タスクマネージャーから `ScreenRotate.exe` を終了するか、次回ログイン時に自動終了します。

## 動作要件

- Windows 11（Windows 10 でも動作可）
- 管理者権限は不要（一般ユーザーで動作）

## ビルド

```bash
# Windows向けクロスコンパイル（Linux/macOSからでも可）
zig build -Dtarget=x86_64-windows -Doptimize=ReleaseSafe

# ビルド結果
./zig-out/bin/ScreenRotate.exe
```

## 技術詳細

- **言語**: Zig 0.14.0
- **API**: Win32 (`ChangeDisplaySettingsExW`, `RegisterHotKey`)
- **サブシステム**: Windows GUI（コンソール非表示）
- **UI**: 隠しウィンドウ + グローバルホットキー

## License

MIT
