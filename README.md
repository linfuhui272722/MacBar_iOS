# MacBar (iPadOS 顶部菜单栏)

适用于越狱 iPad（Rootless / 无根越狱，iPadOS 14.0 – 15.x，支持 `arm64` / `arm64e`）的 macOS 风格顶部菜单栏插件，包含苹果菜单、应用菜单、菜单栏状态组件与独立系统窗口交互。

> 本项目为 AI 辅助开发项目，面向 AI Agent 的架构说明、联动接口与编译约束详见 [AGENT.md](./AGENT.md)。

## 主要特性

- **macOS 风格顶部菜单栏**：在 SpringBoard 顶部常驻渲染毛玻璃菜单栏（窗口层级 `UIWindowLevelStatusBar + 150`），提供原生质感与深浅色主题适配。
- **苹果菜单与动态应用菜单**：
  - 左侧苹果（）菜单支持快捷操作与关于本机/系统窗口入口。
  - 动态识别当前前台应用名称并切换对应应用菜单（文件、编辑、显示、前往、窗口、帮助等），并支持与 [MacWindows_iOS](https://github.com/linfuhui272722/MacWindows_iOS) 实时联动同步激活窗口名称。
- **丰富的右侧状态组件（Menu Extras）**：
  - **时钟（`AppleClockExtra`）**：日期、星期与时间显示及下拉面板。
  - **电池（`BatteryExtra`）**：电量百分比、充电状态与图标。
  - **音量（`AppleVolumeExtra`）**：音量状态指示与快捷调节。
  - **Wi-Fi（`AirPortExtra`）**：无线网络状态与信号指示。
  - **蓝牙（`AppleBluetoothExtra`）**：蓝牙连接状态与设备信息。
  - **VPN（`AppleVPNExtra`）**：VPN 连接状态与计时显示。
  - **显示器（`DisplaysExtra`）**：亮度与显示相关快捷控制。
- **应用顶栏安全缩进**：自动为全屏应用提供可配置的顶部避让高度（默认 `26pt`，配置键 `com.linfunui.ipadmenubar.appinset`），避免菜单栏遮挡应用顶部导航栏。
- **多语言本地化**：内置 `zh-Hans`（简体中文）与 `en`（英文）资源包。

## 环境要求

- 设备：iPad（已在 iPad Air 5 / M1 `arm64e` + iPadOS 15.5 实机验证）
- 越狱环境：Rootless 无根越狱（Dopamine / ElleKit 等，`/var/jb`）
- 依赖：`mobilesubstrate (>= 0.9.5000)`、`firmware (>= 14.0)`
- 替换旧包：`Conflicts / Replaces: com.linfunui.macbar`

## 安装方法

1. 前往本仓库 [Releases](https://github.com/linfuhui272722/MacBar_iOS/releases) 下载最新版 `.deb` 安装包（`com.linfunui.ipadmenubar_*_iphoneos-arm64.deb`）。
2. 通过 **Sileo** 或 **Filza** 安装 `.deb`。
3. 注销（Respring）即可生效。

## 目录结构

```text
.
├── Makefile                    # Theos 构建脚本（rootless, arm64 + arm64e）
├── control                     # Debian 打包元数据（com.linfunui.ipadmenubar）
├── iPadMenuBar.plist           # Substrate 注入过滤器
├── Tweak.xm                    # SpringBoard 与 App 进程顶部避让核心 Hook
├── Headers/
│   ├── MBCore.h                # 核心常量、通知与通用工具声明
│   ├── MBPrivateDecls.h        # iOS 私有 API 声明
│   ├── MBTheme.h               # 深浅色主题样式定义
│   └── MBLog.h                 # 调试日志宏
├── Source/
│   ├── MBMenuBarController.h/.m  # 菜单栏主控制器、前窗应用刷新与窗口管理
│   ├── MBMenuBarView.h/.m        # 菜单栏主视图与左右布局
│   ├── MBAppMenuController.h/.m  # 苹果菜单与当前应用菜单构建
│   ├── MBMenuPopupView.h/.m      # 下拉弹出菜单视图
│   ├── MBMenuExtraLoader.h/.m    # 右侧 Menu Extras 加载器
│   ├── MBSystemWindow.h/.m       # 独立系统信息与交互窗口
│   ├── NSStatusBar*.m / NSMenu*.m # 仿 AppKit 菜单与状态栏抽象层
│   └── Extras/                   # 时钟、电池、音量、Wi-Fi、蓝牙、VPN、显示器组件
└── layout/Library/Application Support/iPadMenuBar/MacBar.bundle/
    ├── en.lproj/Localizable.strings
    └── zh-Hans.lproj/Localizable.strings
```

## 编译说明

在已配置 Theos 与 `iPhoneOS15.6.sdk` 的环境中运行：

```bash
make package FINALPACKAGE=1
```

> 若在 Linux 环境下交叉编译 `arm64e` 并部署到 iOS 15.x（M1/A12+）设备，请参考 [AGENT.md](./AGENT.md) 中的 `arm64e` 指针签名与 `ldid` 后处理流程。
