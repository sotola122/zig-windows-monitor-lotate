# ScreenRotate

Windows 11 画面回転ショートカットユーティリティ

Zig + Win32 API で実装された、画面回転を**ホットキー一発**で実行するGUIツールです。
タスクトレイに常駐し、システム全体でグローバルホットキーをフックします。

## 使い方

1. リリースページから `ScreenRotate-ReleaseSmall.exe` をダウンロード
2. 任意のフォルダに配置して実行
3. アクティブなウィンドウがあるモニターにカーソルを合わせ、ホットキーを押す

| ホットキー | 動作 |
|-----------|------|
| `Ctrl + Alt + F9` | アクティブウィンドウがあるモニターを時計回り90° |
| `Ctrl + Alt + F10` | アクティブウィンドウがあるモニターを反時計回り90° |

**終了するには**: タスクマネージャーから `ScreenRotate.exe` を終了してください。

## 2種類のビルド

| ビルド | サイズ | ログ出力 | 用途 |
|--------|--------|---------|------|
| **Debug** | ~1.1MB | `screenrotator.log` に詳細ログ | トラブルシューティング用 |
| **ReleaseSmall** | ~14KB | なし（コンパイル時に完全除去） | 通常利用 |

## 動作要件

- Windows 10 / 11
- 管理者権限は不要（一般ユーザーで動作）

## ビルド

```bash
# Debug（ログ出力あり）
zig build -Dtarget=x86_64-windows -Doptimize=Debug

# ReleaseSmall（最小バイナリ）
zig build -Dtarget=x86_64-windows -Doptimize=ReleaseSmall
```

## 技術詳細

- **言語**: Zig 0.14.0
- **API**: `SetDisplayConfig`（Win8+）, `RegisterHotKey`
- **回転対象**: アクティブウィンドウがあるモニターを自動検出（`GetForegroundWindow` + ヒットテスト）
- **サブシステム**: Windows GUI（コンソール非表示）
- **UI**: 隠しウィンドウ + グローバルホットキー

## License

MIT
