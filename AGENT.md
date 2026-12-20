# AGENT.md — AI 协作与开发规范

本文件为接手或迭代 **MacBar (`com.linfunui.ipadmenubar`)** 的 AI Agent 提供项目架构、对外联动约定、关键工程约束与交叉编译流程。修改代码或编译打包前请先完整阅读。

## 1. 目标运行环境

- **目标设备**：iPad Air 5 (M1, `arm64e`)，iPadOS 15.5（兼容 iPadOS 14.0+）
- **越狱架构**：Rootless 无根越狱（Dopamine / ElleKit，前缀 `/var/jb`，包架构 `iphoneos-arm64`）
- **构建系统**：Theos (`THEOS_PACKAGE_SCHEME = rootless`，`TARGET := iphone:clang:15.6:14.0`，`ARCHS = arm64 arm64e`)
- **产物名称**：`iPadMenuBar.dylib`（包名 `com.linfunui.ipadmenubar`，用于无冲突替换历史包 `com.linfunui.macbar`）

## 2. 模块职责与文件地图

| 目录 / 文件 | 职责 |
| --- | --- |
| `Tweak.xm` | Hook 入口：在 SpringBoard 中初始化 `MBMenuBarController`，并在应用进程中处理顶部安全区/窗口避让（`com.linfunui.ipadmenubar.appinset`）。 |
| `Headers/` | `MBCore.h`（核心配置/工具）、`MBPrivateDecls.h`（私有接口声明）、`MBTheme.h`（主题配色）、`MBLog.h`。注意 `Source/MBCore.h` 与 `Headers/MBCore.h` 保持同步。 |
| `Source/MBMenuBarController.h/.m` | 顶部菜单栏窗口与生命周期管理，核心方法 `-refreshFrontmostApplication` 用于检测并更新当前前台应用名。 |
| `Source/MBMenuBarView.h/.m` | 菜单栏本体视图，管理左侧菜单项与右侧状态组件排布。 |
| `Source/MBAppMenuController.h/.m` | 苹果菜单与各应用下拉菜单项定义与动作分发。 |
| `Source/MBMenuPopupView.h/.m` | macOS 风格下拉弹出菜单渲染与点击外部关闭交互。 |
| `Source/MBSystemWindow.h/.m` | 独立弹出的系统级窗口（如关于本机、偏好/信息弹窗等）。 |
| `Source/NSStatusBar*.m`, `NSMenu*.m` | 轻量级仿 AppKit（`NSStatusBar` / `NSStatusItem` / `NSMenu` / `NSMenuExtra`）抽象，便于扩展右侧状态组件。 |
| `Source/Extras/` | 内置状态栏组件：`AppleClockExtra`、`BatteryExtra`、`AppleVolumeExtra`、`AirPortExtra`、`AppleBluetoothExtra`、`AppleVPNExtra`、`DisplaysExtra`。 |
| `layout/Library/Application Support/iPadMenuBar/MacBar.bundle/` | 中英文双语 `Localizable.strings` 资源包。 |

## 3. 与 MacWindow 的外部联动契约（请勿随意破坏）

`MacWindow`（`com.namiu.macwindow`）会在运行时与 `MacBar` 联动，以下符号与约定必须保持向后兼容：

1. **窗口层级**：菜单栏窗口层级保持在 `UIWindowLevelStatusBar + 150.0f`，确保始终位于 `MacWindow` 桌面浮窗与最大化窗口之上。
2. **前窗应用刷新接口**：`MBMenuBarController` 的 `-refreshFrontmostApplication` 会被 `MacWindow` 通过运行时动态 swizzle 拦截，用于在多窗口模式下将当前激活浮窗的应用名同步到菜单栏。**不要随意更改该方法签名或类名**。
3. **顶部避让配置键**：`com.linfunui.ipadmenubar.appinset`（默认 `26pt`）会被 `MacWindow` 读取用于计算窗口最大化及顶部裁剪边界。

## 4. 强制工程约束

1. **严禁使用 Objective-C Block (`^`)**
   - Linux Theos 交叉编译 `arm64e` 时，ObjC Block 易引发 PAC / chained fixups 崩溃。
   - 全项目保持零 ObjC Block，使用 `dispatch_async_f` / `NSTimer` target-action / `performSelector:` / `NSNotificationCenter` selector 替代。
2. **Rootless 路径规范**
   - 资源包安装于 `/var/jb/Library/Application Support/iPadMenuBar/MacBar.bundle`（由 Theos rootless 自动映射 `layout/Library/...`），代码中访问资源应兼容 rootless 前缀（如 `ROOT_PATH_NS(...)` 或动态探测 `/var/jb`）。

## 5. Linux 交叉编译 `arm64e` 后处理流程

在 Linux + Theos (`iPhoneOS15.6.sdk`) 环境下为 M1 iPadOS 15.5 构建时：

1. 确认源码中无 ObjC Block 语法。
2. 使用 Theos 编译生成 `iPadMenuBar.dylib`。
3. 对 `iPadMenuBar.dylib` 执行 `arm64e` 后处理：
   - `lipo -thin` 分离 `arm64` 与 `arm64e` 切片；
   - 使用 `allemande`（C++20 编译）配合 `arm64e` fixup 后处理脚本修正 `arm64e` 切片（确保 `errors=0`）；
   - `lipo -create` 重新合并胖二进制，并执行 `ldid -S` 伪签名。
4. 使用 `dpkg-deb -Zgzip --root-owner-group -b` 打包为 `com.linfunui.ipadmenubar_<version>_iphoneos-arm64.deb`。
