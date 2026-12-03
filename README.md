# anpluged-chromium

Android extension support for plain upstream Chromium, as a `git am` patch series.

*(中文说明见 [README.zh-CN.md](README.zh-CN.md))*

"anpluged" = **an**droid **plugged**: extensions plugged into Chromium on Android.

This project is split out of [Titanium Browser for Android](https://github.com/jqssun/android-titanium-browser)
(`jqssun/android-titanium-browser`, itself based on GrapheneOS
[Vanadium](https://github.com/GrapheneOS/Vanadium)). Titanium delivers extension
support as part of a hardened browser and applies it with a `patch.sh` full of
`sed` edits. This repository keeps **only the extension support**, rewritten as
real source edits on top of Chromium tag **`158.0.8127.107`**.

- Base: Chromium `158.0.8127.107`
- Reference: Titanium commit [`b6a3488`](https://github.com/jqssun/android-titanium-browser/commit/b6a3488) (`patch.sh`)
- Package name stays `org.chromium.chrome`; the build uses `is_desktop_android = true`.

## What was taken from Titanium

The extension-related parts of `patch.sh`, each re-verified against the 158
tree before porting (upstream already handles some of it):

| Area | Patches |
|---|---|
| Bundled-extension staging from APK assets (generic; ships no CRX) | 0001 |
| `chrome://extensions` fitted to a phone viewport | 0002 |
| Toolbar extension controls, popup anchoring, file chooser, pin visibility | 0003–0005 |
| Manifest V2 on desktop Android | 0006 |
| Extension settings overrides (search / startup) | 0007 |
| Off-store CRX install approval, desktop UA for Chrome Web Store | 0008–0009 |
| Extension NTP override, tab restore, mixed-profile panes | 0010–0011 |
| Extension renderer priority, recovery of crashed extension hosts | 0012–0013 |
| Task Manager and DevTools on desktop-Android phones | 0014–0015 |

## What was dropped

Everything not about extensions: all Vanadium hardening/privacy patches,
Titanium branding, icons, package name and signing keys, `config-apk`,
privacy defaults, omnibox/NTP/accessibility/media tweaks, and the bundled
Titanium Extension CRX.

## Changes beyond Titanium

Not in Titanium's `patch.sh` (or done differently here):

- **Local CRX install** (0017): an *Install CRX* button in developer mode on
  `chrome://extensions` opens the Android file picker for a local signed
  `.crx`, using Chromium's normal package verification and install prompt.
  Titanium does this from its separate Titanium Extension.
- **Install CRX translations** (0019): zh-CN, zh-TW and ja.
- **Downloads page tolerates an unavailable download directory** (0016), so the
  download list still opens when Android cannot prepare the primary directory.
- **Extension details page fits a phone viewport** (0018): follow-up found on
  a real device; description and toggles no longer need horizontal scrolling.
- **Submenus in the app menu** (0020): Titanium enables `kSubmenusInAppMenu`
  through a field-trial override. That block is dropped here, so the feature
  is enabled on desktop Android directly; otherwise *More tools* (Task Manager,
  Developer Tools) is unreachable.
- **Task Manager columns fit a phone** (0021).
- **No `sed` hacks.** `if (true)` / `if (false)` / `#if 0` and
  `*_for_testing = true` hacks are replaced by explicit logic behind the
  narrowest condition (`BUILDFLAG(IS_ANDROID)`, `BUILDFLAG(IS_DESKTOP_ANDROID)`,
  ...). For example MV2 uses an Android build policy instead of
  `g_allow_mv2_for_testing`, and the popup size uses bounded sizing instead of a
  `100000x100000` sentinel.
- **No field-trial block.** Only the features the extensions need are enabled.

Each patch's commit message records its Titanium origin
(`titanium/patch.sh:<lines>`) and what was verified.

## Using the series

```sh
# on a Chromium checkout at tag 158.0.8127.107 (target_os = ['android'])
git -C src am ../patches/*.patch
```

`args.gn` used for development (arm64):

```gn
target_os = "android"
target_cpu = "arm64"
is_desktop_android = true
is_debug = false
dcheck_always_on = true
is_component_build = false
symbol_level = 1
blink_symbol_level = 0
v8_symbol_level = 0
proprietary_codecs = true
ffmpeg_branding = "Chrome"
```

```sh
export LC_ALL=C LANG=C   # localized javac notes break errorprone checks
gn gen out/Default
autoninja -C out/Default chrome_public_apk
```

With `is_desktop_android = true` GN resolves `enable_extensions = false` and
`enable_extensions_core = true`; the Android extension code is gated by
`BUILDFLAG(ENABLE_EXTENSIONS_CORE)`.

## Verification status

- `chrome_public_apk` (arm64) builds with the full series.
- Smoke-tested on a physical phone (Android 17, arm64): unpacked load via the
  SAF picker (MV3, MV2, NTP override), popups, pin, options page, Incognito
  toggle, local CRX install (uBlock Origin), Task Manager, DevTools.
- Not yet covered: the emulator/tablet matrix.

## Repository layout

| Path | Content |
|---|---|
| `patches/` | `git format-patch` series (`patches/series` gives the order) |
| `AGENTS.md` | working rules for this port (`CLAUDE.md` links to it) |
| `.gclient`, `sync158.sh` | gclient config and the sync script used to set up the 158 tree |

## License

[GPL-2.0](LICENSE), matching Titanium, from which this work derives. The
patches modify Chromium, which is licensed under BSD-3-Clause; Chromium's own
license applies to Chromium code.
