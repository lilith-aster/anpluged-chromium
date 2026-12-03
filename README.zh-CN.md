# anpluged-chromium

把 Android 扩展支持移植到原版 Chromium 的补丁集（`git am` 格式）。

*(English: [README.md](README.md))*

“anpluged” = **an**droid **plugged**，即给 Android 上的 Chromium“插上”扩展。

本项目从 [Titanium Browser for Android](https://github.com/jqssun/android-titanium-browser)
（`jqssun/android-titanium-browser`，基于 GrapheneOS
[Vanadium](https://github.com/GrapheneOS/Vanadium)）中**拆分**而来。Titanium 把扩展支持
作为加固浏览器的一部分，通过一份满是 `sed` 的 `patch.sh` 应用。这里**只保留扩展支持**，
并改写为真正的源码修改，基于 Chromium tag **`158.0.8127.107`**。

- 基线：Chromium `158.0.8127.107`
- 参考：Titanium 提交 [`b6a3488`](https://github.com/jqssun/android-titanium-browser/commit/b6a3488)（`patch.sh`）
- 包名保持 `org.chromium.chrome`，构建使用 `is_desktop_android = true`。

## 从 Titanium 拆出的部分

`patch.sh` 中与扩展相关的部分，移植前均已在 158 源码树上重新核实（部分上游已自带处理）：

| 范围 | 补丁 |
|---|---|
| 从 APK assets 暂存内置扩展（通用机制，不附带任何 CRX） | 0001 |
| `chrome://extensions` 适配手机视口 | 0002 |
| 工具栏扩展控件、弹窗锚点、文件选择器、固定可见性 | 0003–0005 |
| 桌面 Android 上的 Manifest V2 | 0006 |
| 扩展设置覆盖（搜索 / 启动页） | 0007 |
| 站外 CRX 安装确认、Chrome 应用商店默认桌面 UA | 0008–0009 |
| 扩展 NTP 覆盖、标签恢复、混合 profile 面板 | 0010–0011 |
| 扩展渲染进程优先级、崩溃扩展宿主恢复 | 0012–0013 |
| 桌面 Android 手机上的任务管理器与 DevTools | 0014–0015 |

## 舍弃的部分

所有与扩展无关的内容：Vanadium 加固/隐私补丁、Titanium 品牌/图标/包名/签名密钥、
`config-apk`、隐私默认值、地址栏/NTP/无障碍/媒体等调整，以及内置的 Titanium Extension CRX。

## 在 Titanium 之外的额外修改

这些在 Titanium 的 `patch.sh` 中不存在（或实现方式不同）：

- **本地 CRX 安装**（0017）：在 `chrome://extensions` 开发者模式下新增 *安装 CRX* 按钮，
  通过 Android 文件选择器选取本地已签名的 `.crx`，走 Chromium 标准的包校验与安装确认。
  Titanium 是由其独立的 Titanium Extension 提供该功能。
- **Install CRX 翻译**（0019）：zh-CN、zh-TW、ja。
- **下载页容忍下载目录不可用**（0016）：Android 无法准备主下载目录时，下载列表仍可打开。
- **扩展详情页适配手机视口**（0018）：真机测试中发现的后续修复，描述和开关无需横向滚动。
- **应用菜单子菜单**（0020）：Titanium 通过 field-trial 覆盖启用 `kSubmenusInAppMenu`，
  这里去掉了该覆盖块，改为在桌面 Android 上直接启用；否则“更多工具”（任务管理器、开发者工具）无法访问。
- **任务管理器列宽适配手机**（0021）。
- **不使用 `sed` 式 hack**：`if (true)` / `if (false)` / `#if 0` 与 `*_for_testing = true`
  之类的写法，全部替换为明确的逻辑，并限定在最窄的条件内（`BUILDFLAG(IS_ANDROID)`、
  `BUILDFLAG(IS_DESKTOP_ANDROID)` 等）。例如 MV2 使用 Android 构建策略而非
  `g_allow_mv2_for_testing`，弹窗尺寸使用有界计算而非 `100000x100000` 哨兵值。
- **不带 field-trial 块**：只启用扩展真正需要的特性。

每个补丁的提交信息都记录了其 Titanium 来源（`titanium/patch.sh:<行号>`）和验证情况。

## 使用方法

```sh
# 在 tag 158.0.8127.107 的 Chromium 源码树（target_os = ['android']）上
git -C src am ../patches/*.patch
```

开发用 `args.gn`（arm64）：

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
export LC_ALL=C LANG=C   # 本地化的 javac 提示会导致 errorprone 检查失败
gn gen out/Default
autoninja -C out/Default chrome_public_apk
```

`is_desktop_android = true` 时 GN 解析出 `enable_extensions = false`、
`enable_extensions_core = true`，Android 扩展代码由 `BUILDFLAG(ENABLE_EXTENSIONS_CORE)` 控制。

## 验证状态

- 完整补丁集下 `chrome_public_apk`（arm64）构建通过。
- 真机（Android 17，arm64）冒烟测试：SAF 选择器加载未打包扩展（MV3、MV2、NTP 覆盖）、
  弹窗、固定、选项页、无痕开关、本地 CRX 安装（uBlock Origin）、任务管理器、DevTools。
- 尚未覆盖：模拟器 / 平板矩阵。

## 仓库结构

| 路径 | 内容 |
|---|---|
| `patches/` | `git format-patch` 补丁集（顺序见 `patches/series`） |
| `AGENTS.md` | 本移植项目的工作规则（`CLAUDE.md` 为其链接） |
| `.gclient`、`sync158.sh` | gclient 配置及用于搭建 158 源码树的同步脚本 |

## 许可证

[GPL-2.0](LICENSE)，与衍生来源 Titanium 保持一致。补丁修改的是 Chromium 代码，
Chromium 自身按 BSD-3-Clause 授权，Chromium 代码仍适用其原有许可证。
