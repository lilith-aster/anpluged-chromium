# AGENTS.md — anpluged-chromium

Goal: port Titanium Browser's **Android extension support** into plain
upstream Chromium Android at tag **158.0.8127.107**, dropping everything else
(Vanadium hardening/privacy patches, Titanium branding, config-apk, unrelated
UI tweaks). Scope, workstreams and open questions are kept in the local,
untracked `notes/` directory (`notes/MIGRATION_PLAN.md`, `notes/triage/*.md`).

## Layout

| Path | What | Git |
|---|---|---|
| `src/` | Chromium checkout (gclient solution `src`, `target_os=['android']`, shallow, `--no-history`) | own repo; work branch `android-extensions` |
| `titanium/` | Reference: jqssun/android-titanium-browser. `patch.sh` (sed patches), `extensions/` (bundled-ext staging), `args.gn`, `vanadium/` submodule | **read-only** |
| `depot_tools/` | depot_tools | **read-only** |
| `patches/` | `git format-patch` export of `src` branch `android-extensions` | top-level repo |
| `notes/` | plans, triage reports, per-workstream findings | local only, git-ignored |
| `AGENTS.md`, `.gclient` | this file, gclient config | top-level repo |

Environment: `export PATH="$PWD/depot_tools:$PATH" DEPOT_TOOLS_UPDATE=0 LC_ALL=C LANG=C`
(run from the workspace root). `LC_ALL=C` is required: the host locale is
zh_CN, and localized javac notes (`注: ...`) make every errorprone check fail
with "Command failed because it wrote to stderr". Host is a Fedora toolbox container;
`src/build/install-build-deps.sh` is Debian-only — install missing host
packages with `sudo dnf install` instead (`git-lfs` is required by
`third_party/litert/src`). Upstream AI policy:
`src/agents/ai_policy.md`.

## Hard rules

1. **Never** run `gclient sync`, `git checkout <other tag>`, `git reset --hard`,
   `git clean`, or `git stash` in `src/` without the coordinator's explicit
   instruction. The tree is ~100 GB; losing it costs hours.
2. **Never** modify `titanium/` or `depot_tools/`. Titanium is the reference
   implementation only.
3. No Titanium/Vanadium identity in the port: no `titanium`/`vanadium`
   paths, class names, strings, package names (`io.github.jqssun.*`),
   icons, signing keys, API keys, or Titanium Extension CRX.
4. Do **not** reproduce `patch.sh` as sed scripts. Write real source edits in
   idiomatic Chromium style (C++ style guide, Java style, GN conventions).
   Replace hacks such as `if (true)`, `if (false)`, `#if 0/1`, magic sizes,
   and `*_for_testing = true` with explicit, readable logic, guarded by the
   narrowest correct condition (`BUILDFLAG(IS_ANDROID)`,
   `BUILDFLAG(ENABLE_EXTENSIONS)`, `BuildConfig.IS_DESKTOP_ANDROID`, ...).
5. Before porting any Titanium change, verify against the 158 tree that it is
   still needed (upstream may already handle it) and record the evidence in
   the commit message or the local `notes/`.
6. Only the coordinator (the agent that owns the `src` branch) commits in
   `src/`. Sub-agents edit only the files assigned to them and report the
   file list back; parallel sub-agents must have disjoint file sets.
7. Only one build (`autoninja`) runs at a time on `out/Default`; it already
   uses all cores. Use `gn check`/targeted targets for quick feedback.
8. Commit/push in the top-level repo or push anywhere only when the user asks.

## src branch & commits

- Branch: `android-extensions`, based on tag `158.0.8127.107`.
- One logical feature per commit. Subject: `[android-ext] <area>: <summary>`.
  Body: what/why, the Titanium origin (`titanium/patch.sh:<line>` or commit),
  and what was verified (build target, manual test).
- Keep upstream-quality code: no dead code, no commented-out code, no
  unrelated formatting churn. Run `git cl format` on touched files when
  available (`git -C src cl format --diff` to preview).

Export after commits land:

```sh
rm -f patches/*.patch
git -C src format-patch -o ../patches 158.0.8127.107..android-extensions
(cd patches && ls *.patch > series)
```

Apply to a fresh 158 checkout with `git -C src am ../patches/*.patch`.

## Build

`src/out/Default/args.gn` (development, arm64):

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
cd src
gn gen out/Default
autoninja -C out/Default chrome_public_apk
```

APK: `out/Default/apks/ChromePublic.apk` (package `org.chromium.chrome`).

On 158 with `is_desktop_android = true`, GN resolves
`enable_extensions = false` and `enable_extensions_core = true`. Android
extension code is therefore gated by `enable_extensions_core` /
`BUILDFLAG(ENABLE_EXTENSIONS_CORE)`; targets that assert `enable_extensions`
are desktop-only unless the port deliberately changes that.
Release-like build: add `is_official_build = true` in a separate out dir
(`out/Release`); never change `out/Default` args casually (full rebuild).

## Verification checklist (per feature, as applicable)

- On Android, open `chrome://extensions` and enable Developer mode to find
  **Install CRX**. It opens the Android system file picker for a local signed
  `.crx` and uses Chromium's package verification and install confirmation.
- `gn gen` clean, target compiles, no new warnings in touched files.
- Relevant unit tests build/run where they exist for the touched code
  (e.g. `extensions_unittests`, `chrome_junit_tests` filters).
- Manual smoke test on device/emulator for UI features; describe steps and
  results in the commit body or the local `notes/`.

## Reporting

Write findings that outlive a session to the local, untracked `notes/`
(one file per workstream,
e.g. `notes/W3-toolbar.md`): decisions, upstream evidence, dropped items and
why, open questions for the user.
