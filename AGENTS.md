# AGENTS.md

`ScreenRotate` is a Windows tray utility (one ~18 KB exe, `subsystem = .Windows`) that rotates the monitor under the foreground window with Ctrl+Alt+Right (clockwise) and Ctrl+Alt+Left (counter-clockwise).

## Build prerequisites

- Zig 0.14.0 (`minimum_zig_version` in `build.zig.zon`; CI pins the same release in `.github/actions/setup-zig`).
- Lean 4 through elan, only to touch `formal/` (`formal/lean-toolchain` pins `v4.36.0`).
- The Windows target cross-compiles from Linux (`-Dtarget=x86_64-windows`) but cannot run there. WiX, signtool, and the Win32 struct tests run only on the Windows runner.

## Required checks

```sh
zig fmt --check build.zig src
zig build test-logic
zig build -Dtarget=x86_64-windows -Doptimize=ReleaseSmall
zig build test-compile -Dtarget=x86_64-windows   # compile check from Linux; on Windows run `zig build test`
```

`zig build test-logic` runs natively on any host whatever `-Dtarget` says. `zig build test` adds the Win32 struct layout checks in `src/main.zig` and has to run on Windows. `zig build fuzz-logic --fuzz` fuzzes the monitor selection until stopped.

If you touched `formal/`, also run `cd formal && lake build && lake exe vectors` and check that `git diff --exit-code formal/vectors` is clean.

## Layout and conventions

- `src/main.zig`: all Win32 code (window, tray icon, hotkeys, `SetDisplayConfig` and the `ChangeDisplaySettingsExW` fallback). It reads state from the OS, calls `logic.zig`, and writes the answer back. Keep decisions out of it.
- `src/logic.zig`: the pure decisions (next orientation, `DMDO_*` and `DISPLAYCONFIG_ROTATION` mapping, width/height swap, hotkey id to direction, window center, which path holds the point). No Win32 imports, no allocation. Its unit tests live in the same file.
- `src/lean_vectors.zig`: replays `formal/vectors/*.json` against `logic.zig`. `src/test_logic.zig` is the root of `zig build test-logic`.
- `build.zig.zon` `.version` is the only place the version is written down. `build.zig` reads it into `build_options`, which `main.zig` uses for the tooltip and window title. Everything else that carries a version (`resources/app.rc`, the MSI) is checked against it in CI.
- `resources/app.rc` holds the icon and VERSIONINFO. `installer/` holds the MSI definition; see Releases.
- In `ReleaseSmall` all logging is compiled out; `Debug` builds write `screenrotator.log` next to the exe. Binary size matters: check `zig-out/bin/ScreenRotate.exe` after changing `main.zig` or `logic.zig`.

## Behavior the code and the proofs pin down

- Orientation values stay raw `u32`. A value that is not `DMDO_*` (0..3) is treated as 0 degrees: a clockwise step from it gives `DMDO_90`, a counter-clockwise step `DMDO_270`. A `DISPLAYCONFIG_ROTATION` outside 1..4 (including 0, "not set") reads as `DMDO_DEFAULT`; a `DMDO` outside 0..3 writes as `IDENTITY`.
- The fallback path always swaps `pels_width` and `pels_height`: every step is a quarter turn.
- Monitor selection: a path's rectangle is its source mode position plus the target mode's active size (the source mode's size when the path has no target mode). The first active path whose rectangle contains the center of the foreground window wins; left and top are inclusive, right and bottom exclusive. With no match, or no foreground window (the point is then (0,0)), path 0 is used even if it is not active.
- `DISPLAYCONFIG_SOURCE_MODE.position` is a `POINTL` and can be negative (a monitor left of or above the primary one). Never read it as unsigned.

## Formal verification

Lean 4 models of `logic.zig` live in `formal/` (`.github/workflows/lean.yml`): `Formal/Orientation.lean` and `Formal/Monitor.lean`, with `Formal/Axioms.lean` rejecting anything beyond Lean's core axioms.

- When you change a function in `logic.zig`, change the matching model and its proofs in the same commit (`cd formal && lake build`; no `sorry`, `native_decide`, or new axioms), run `lake exe vectors`, and commit the changed `formal/vectors/*.json` with the code. The doc comment on each Lean definition names the Zig function it models.
- The `lean_vectors` tests fail until the model and the code agree. A vector that disagrees means the Zig or the model is wrong: find out which before regenerating.
- The Lean model uses `Nat` and `Int` where Zig uses `u32` and `i64`. The functions only compare against small constants and the vectors include `0xFFFFFFFF`, so they agree on the whole `u32` range.
- `lean.yml` replays each module with `leanchecker` in its own process: with Lean v4.36.0 one process over several modules segfaults.

## Releases

Releases are cut from the version in `build.zig.zon`, so bump it first and keep `resources/app.rc` in step.
- Release tags must be `v<version>` with the version from `build.zig.zon`. `.github/workflows/release.yml` checks this first (`.github/scripts/check-version.sh`), together with the two signing secrets, and runs the whole `ci.yml` as its gate. CI runs the same version check against `resources/app.rc` on every push.
- A tag push builds ReleaseSmall and Debug, signs the exe and the MSI, attests the exe and MSI (`gh attestation verify`) when the repository is public (GitHub refuses attestations for user-owned private repositories, so the `attest` job is skipped while it is private), and creates a **draft** GitHub release. It never publishes. The assets are `ScreenRotate-v<version>-x64.msi`, `ScreenRotate-v<version>-x64.exe`, `ScreenRotate-v<version>-x64-debug.zip` (Debug exe and pdb, unsigned), `ScreenRotate-codesign.cer`, `ScreenRotate-codesign.cer.txt`, `SHA256SUMS` and `LICENSE`.
- Signing uses the repository secrets `WINDOWS_SIGN_PFX_BASE64` (the PFX, base64) and `WINDOWS_SIGN_PFX_PASSWORD`. Only `.github/scripts/sign.ps1` touches them; it writes the PFX to a temp file and deletes it. Never commit a PFX or any private key (`*.pfx` is in `.gitignore`); `ci.yml` signs throwaway copies with an ephemeral certificate so the signing script is exercised on every run.
- Never change `UpgradeCode` in `installer/ScreenRotate.wxs`: a new value turns every later MSI into a different product and upgrades stop replacing old installs. The MSI version is passed in as `-d Version=` from `build.zig.zon` by `build-msi.ps1`; do not write it in the `.wxs`.
- The MSI is per-user (no admin, `%LOCALAPPDATA%\Programs\ScreenRotate`) and registers `HKCU\...\Run` through the `AutoStart` feature (on by default, `AUTOSTART=0` turns it off). A running `ScreenRotate.exe` is ended by `util:CloseApplication` with `TerminateProcess`: the app's only window is message-only, which the close-message path (`EnumWindows`) cannot reach.
- Zig and WiX versions are pinned by hand (`.github/actions/setup-zig` with the archive SHA-256 values, `.github/actions/build-msi` with WiX and `WixToolset.Util.wixext` 5.0.2). Dependabot only updates the GitHub Actions; there is no Zig ecosystem.
