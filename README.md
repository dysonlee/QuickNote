# QuickTab

A minimal, fast Option+Tab window switcher for macOS, in the spirit of [AltTab](https://github.com/lwouis/alt-tab-macos) but with nothing beyond the basics.

Hold `⌥ Option`, press `Tab`, and a dark frosted-glass panel shows one tile per open window (app icon, window title and a live thumbnail). Release `Option` to jump to the selected window.

<img src="docs/icon.png" width="128" alt="QuickTab icon">

## Features

- **Option+Tab switching** between windows, most recently used first; the previous window is pre-selected, so a quick `⌥⇥` flips between the last two
- **Live window previews** captured with ScreenCaptureKit
- **Only apps with open windows** are listed; menu bar items, the Dock, tiny helper windows and QuickTab itself are filtered out
- **Dark frosted-glass panel** with small rounded corners and a translucent white highlight for the selection
- **No Dock icon**: it runs in the background with a small `⌥⇥` item in the menu bar (for Quit)

## Keys

| Action | Keys |
| --- | --- |
| Open the switcher (selects the previous window) | `⌥ Tab` |
| Open it in reverse (selects the oldest window) | `⌥ ⇧ Tab` |
| Next / previous window | `Tab` / `⇧ Tab`, or `→` / `←`, while holding `⌥` |
| Switch to the selected window | Release `⌥`, or `Return`, or click a tile |
| Cancel | `Esc` |

## Why it is fast

- Opening the panel costs one `CGWindowListCopyWindowInfo` call (a few milliseconds); the panel appears at once.
- Thumbnails come from a cache and are refreshed concurrently in the background, so a keypress never waits for a screenshot. Until a window's first capture arrives its app icon stands in. The cache is warmed at launch.
- The panel is created once, never activates (the app you are leaving keeps focus) and draws with plain Core Animation layers.
- Raising a window runs on a background queue with a 0.3 s Accessibility timeout, so a hung app cannot stall the switcher.

## Requirements

- macOS 14 or later
- Swift 6 toolchain (Xcode or just the Command Line Tools: `xcode-select --install`)

## Download

1. Download `QuickTab-<version>.dmg` from the [latest release](https://github.com/dysonlee/QuickNote/releases/latest). It runs natively on both Apple Silicon and Intel Macs.
2. Open the DMG and drag **QuickTab** onto **Applications**.
3. Open QuickTab. The app is not notarised by Apple, so the first launch is blocked: go to **System Settings → Privacy & Security**, scroll down to the message about QuickTab and click **Open Anyway**. Alternatively, clear the download flag once in Terminal:

   ```bash
   xattr -dr com.apple.quarantine /Applications/QuickTab.app
   ```

## Build and install from source

```bash
git clone https://github.com/dysonlee/QuickNote.git QuickTab
cd QuickTab
./build.sh
ditto build/QuickTab.app /Applications/QuickTab.app
open /Applications/QuickTab.app
```

`build.sh` builds a release `QuickTab.app` in `build/` and signs it; `./build.sh --universal` builds one binary for Apple Silicon and Intel. `scripts/make-dmg.sh` builds the universal app and packages it as `build/QuickTab-<version>.dmg` (version from `Resources/Info.plist`).

To start it at login, add `/Applications/QuickTab.app` under **System Settings → General → Login Items**.

## Permissions

On first launch macOS asks for two permissions in **System Settings → Privacy & Security**:

| Permission | Why |
| --- | --- |
| **Accessibility** | Catch `⌥ Tab` system-wide and raise the chosen window |
| **Screen Recording** | Capture window thumbnails and read window titles |

After granting Screen Recording, quit QuickTab from the menu bar and open it again. Without Screen Recording QuickTab still works, showing app icons and app names instead of previews.

### Keeping permissions across rebuilds

macOS ties these permissions to the app's code signature. An ad-hoc signature changes on every build, so the grants silently stop matching and macOS asks again. `build.sh` therefore signs with a local certificate named **QuickTab Local Signing** when it finds one in your keychain, and falls back to ad-hoc signing (with a warning) when it does not.

To create that certificate once:

```bash
cat > /tmp/quicktab-cert.cnf <<'EOF'
[req]
distinguished_name = dn
prompt = no
x509_extensions = ext
[dn]
CN = QuickTab Local Signing
[ext]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
EOF
openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -config /tmp/quicktab-cert.cnf \
  -keyout /tmp/quicktab.key -out /tmp/quicktab.pem
openssl pkcs12 -export -legacy -inkey /tmp/quicktab.key -in /tmp/quicktab.pem \
  -name "QuickTab Local Signing" -out /tmp/quicktab.p12 -passout pass:quicktab
security import /tmp/quicktab.p12 -k ~/Library/Keychains/login.keychain-db -P quicktab -T /usr/bin/codesign
rm /tmp/quicktab-cert.cnf /tmp/quicktab.key /tmp/quicktab.pem /tmp/quicktab.p12
```

(`-legacy` is needed with OpenSSL 3+, whose default PKCS#12 format the macOS keychain cannot read.) Keychain Access will list the certificate as not trusted; that does not matter for local signing.

If macOS keeps asking after a rebuild made with an older signature, clear QuickTab's stale entries and grant them again:

```bash
tccutil reset Accessibility local.quicktab
tccutil reset ScreenCapture local.quicktab
```

## Customising the look

All sizes and colours live in [`Sources/QuickTab/Theme.swift`](Sources/QuickTab/Theme.swift):

| Constant | Controls |
| --- | --- |
| `panelTintColor` | How dark the frosted glass is (black, alpha `0.5`) |
| `selectionColor` | The selected tile's highlight (white, alpha `0.16`) |
| `panelBorderColor` | The hairline around the panel |
| `panelCornerRadius` | Panel corner radius (`10`) |
| `metrics` | Thumbnail height, min/max tile width, paddings and spacing |

Rebuild with `./build.sh` afterwards.

The app icon is drawn in code by [`scripts/render-icon.swift`](scripts/render-icon.swift); run `scripts/make-icon.sh` to regenerate `Resources/AppIcon.icns`.

## Limitations

- Only windows on the current Space are listed; minimised windows and hidden apps (`⌘H`) are not.
- Mapping an Accessibility window to its window ID uses `_AXUIElementGetWindow`, a private but long-stable API that every major macOS window switcher relies on.

## Project layout

| Path | Contents |
| --- | --- |
| `Sources/SwitcherCore` | Pure logic with no AppKit: window filtering, selection, panel layout, key routing |
| `Sources/QuickTab` | The app: event tap, panel and tiles, ScreenCaptureKit thumbnails, window focusing |
| `Tests/SwitcherCoreTests` | Swift Testing tests for `SwitcherCore` |
| `scripts/` | App icon renderer and DMG packaging |
| `build.sh` | Builds and signs `build/QuickTab.app` |

Run the tests with:

```bash
swift test
```
