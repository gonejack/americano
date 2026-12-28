<!--suppress HtmlDeprecatedAttribute -->
<p align="center">
  <img src="Docs/AppIcon.png" width="144" height="144" alt="美式咖啡应用图标">
</p>

<h1 align="center">美式咖啡</h1>

<p align="center">
  美式咖啡在 Mac 空闲时让它保持唤醒。它常驻菜单栏，支持 macOS 13 及以上版本，使用 Swift、AppKit 和 IOKit 构建，没有第三方依赖。
</p>

<p align="center">
  <a href="https://github.com/gonejack/americano/releases/latest"><img src="https://img.shields.io/github/v/release/gonejack/americano?style=flat-square" alt="最新版本"></a>
  <img src="https://img.shields.io/badge/macOS-13%2B-black?style=flat-square&amp;logo=apple" alt="macOS 13 或更高版本">
  <img src="https://img.shields.io/badge/Apple%20Silicon-arm64-blue?style=flat-square" alt="Apple Silicon (arm64)">
</p>

<p align="center">
  <a href="README.md">English</a> · <strong>简体中文</strong>
</p>

## 截图

<p align="center">
  <img src="Docs/menu-bar.png" width="336" alt="咖啡杯依次显示未启用、不限时、剩余 3 小时 59 分钟以及剩余 9 分钟 59 秒的状态。">
</p>

## 功能

- 常驻菜单栏，不显示 Dock 图标，让 Mac 保持唤醒
- 可选择**不限时**、**10 分钟**、**30 分钟**，或 **1、2、4、8、12 小时**
- 通过**更多 → 自定时长**设置 1 至 1,440 分钟的自定义时长
- 咖啡杯是满的表示美式咖啡正在让 Mac 保持唤醒；未生效或已暂停时杯子是空的
- 选择其他时长会立即开始新的计时
- 菜单栏倒计时显示 `hh:mm`、`mm:ss` 或 `∞`，暂停时冻结
- 全局快捷键（例如 **⌃⌥A**），使用 Control、Option 或 Command 搭配字母、数字或空格
- 可选登录时打开、启动时自动保持唤醒、左键点击切换唤醒状态（默认均关闭）
- 可设置快捷键、左键点击和启动时自动保持唤醒的默认时长
- 可显示倒计时、未开启时淡化图标、允许显示器休眠、锁屏时暂停或切换到电池供电时停止
- 按 macOS 的语言偏好顺序显示，支持英文和简体中文，并以英文作为回退
- 通过**更多 → 外观**在深色、浅色和跟随系统之间切换
- 使用 Swift、AppKit 和 IOKit 构建，没有第三方依赖

## 下载和安装

1. 打开[最新版本](https://github.com/gonejack/americano/releases/latest)。
2. 下载 Apple Silicon 版 `.zip` 文件。
3. 解压后，将 `Americano.app` 拖入**应用程序**文件夹。
4. 从“应用程序”打开美式咖啡。如果 macOS 显示安全警告，请参阅下一节。

## 如果 macOS 阻止打开应用

美式咖啡在本地签名，未经 Apple 公证。首次启动时，macOS 可能会提示无法验证开发者。

具体步骤因 macOS 版本而异。允许应用一次后，即可正常打开。

### 选项 1：使用终端（推荐）

如果你熟悉终端，这是清除警告最快的方法：

```sh
xattr -dr com.apple.quarantine /path/to/Americano.app
```

如果应用位于其他位置，请替换路径，然后正常打开应用。

### 选项 2：在系统设置中允许打开

1. 尝试在“应用程序”中打开 `Americano.app`，然后关闭警告。
2. 打开**系统设置 › 隐私与安全性**。
3. 向下滚动到**安全性**。
4. 在关于美式咖啡的提示旁，点击**仍要打开**。系统可能会要求验证身份，确认要打开该应用。

### 选项 3：克隆源码并构建

如果已安装 Xcode 或 Command Line Tools，可以直接在终端中构建并启动美式咖啡：

```sh
git clone https://github.com/gonejack/americano.git
cd americano
make run
```

这会构建并打开 `dist/Americano.app`。更多选项请参阅[构建与测试](#构建与测试)。

> 如果没有 `swiftc`，请先运行 `xcode-select --install` 安装命令行工具。

## 使用方法

1. 打开 `Americano.app`。美式咖啡没有 Dock 图标；点击菜单栏中的咖啡杯。
2. 选择**不限时**、**10 分钟**、**30 分钟**，或 **1、2、4、8、12 小时**。如需其他时长，选择**更多 → 自定时长**并输入 1 至 1,440 分钟。
3. 任何时候选择其他时长都会立即开始新的计时。
4. 选择**停止唤醒**或退出美式咖啡即可恢复正常空闲休眠。定时会话会自动结束。

### 菜单栏倒计时

**设置 → 高级 → 显示倒计时**默认开启。会话进行期间，咖啡杯旁会显示倒计时。

| 剩余时间 | 格式 | 示例 |
| --- | --- | --- |
| 一小时或以上 | `hh:mm` | `02:15` 表示 2 小时 15 分钟 |
| 少于一小时 | `mm:ss` | `09:45` 表示 9 分钟 45 秒 |
| 不限时 | `∞` | 会话没有时间限制 |

暂停时倒计时会冻结。结束会话或关闭**显示倒计时**会隐藏时间或 ∞。你仍然可以打开菜单查看剩余时间，包括秒数。

### 设置

点击咖啡杯并选择**设置**。如果美式咖啡已在运行，再次打开应用也会显示设置窗口。在该窗口中按 **⌘O** 可打开咖啡菜单。

- **通用**：可设置登录时打开、启动时自动保持唤醒以及左键点击切换唤醒状态。这三个选项默认均关闭。启用左键点击切换后，右键或按住 Control 点击咖啡杯可打开菜单。
- **快捷键**：可录制全局快捷键，例如 **⌃⌥A**。使用 Control、Option 或 Command 搭配字母、数字或空格。按 Escape 取消，或点击清除按钮移除快捷键。
- **高级**：设置快捷键、左键点击和启动时自动保持唤醒的默认时长。还可以显示倒计时、未开启时淡化图标、允许显示器休眠、锁屏时暂停或切换到电池供电时停止。

美式咖啡按照 macOS 的语言偏好顺序显示。它支持英文和简体中文，并以英文作为回退。选择**更多 → 外观**可在深色、浅色和跟随系统之间切换。

### 睡眠行为

**允许显示器休眠**会让屏幕关闭，同时 Mac 继续工作。**锁屏时暂停**会释放睡眠断言并冻结计时，直到解锁屏幕。**切换到电池供电时停止**会在 Mac 从外接电源切换到电池供电时结束会话。

美式咖啡不会更改系统电源设置。合上机盖、手动选择“睡眠”，或电池电量达到极低水平时，Mac 仍可能进入睡眠。

## 系统要求

- macOS 13.0 或更高版本
- Apple Silicon (arm64)
- Xcode 或带 Swift 支持的 Command Line Tools（仅在从源码构建时需要）

## 已知限制

- 美式咖啡在本地签名，未经 Apple 公证，因此首次启动时可能会显示安全警告；请参阅上述步骤。
- 合上机盖、手动选择“睡眠”，或电池电量达到极低水平时，Mac 仍可能进入睡眠。
- 登录时打开需要先将应用移到“应用程序”文件夹并从那里打开，然后才能启用该选项。

## 卸载

1. 退出应用。
2. 在**系统设置 › 通用 › 登录项与扩展**（旧版 macOS 为“登录项”）中移除任何 Americano 条目。
3. 从“应用程序”文件夹中删除 `Americano.app`。
4. 可选：删除保存的偏好设置（macOS 不会自动清理）：

```sh
defaults delete local.americano.Americano
```

这会删除 `~/Library/Preferences/local.americano.Americano.plist`，其中保存着你的设置、默认时长和快捷键。

## 构建与测试

安装带 Swift 支持的 Xcode 或 Command Line Tools。在项目根目录运行以下命令。

```sh
make app    # 为这台 Mac 构建并在本地签名 dist/Americano.app
make run    # 构建并打开美式咖啡
make test   # 运行 Swift Testing，包括 AppKit 和 IOKit 集成测试
```

构建使用临时签名（ad hoc），未经 Apple 公证。如需登录时打开，请先将应用移到“应用程序”文件夹并从那里打开，然后再启用该选项。

如需为单次启动激活默认时长，请先退出美式咖啡，然后运行以下命令。该命令不会更改你的启动偏好设置。

```sh
open dist/Americano.app --args --start
```

如需查看当前生效的电源断言，运行 `pmset -g assertions | rg Americano`。活动会话通常持有一个系统断言和一个显示器断言。允许显示器休眠时仅保留系统断言。停止唤醒会释放两者。
