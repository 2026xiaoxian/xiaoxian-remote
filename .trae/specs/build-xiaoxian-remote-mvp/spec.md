# 小闲远程（Windows / macOS / Android）MVP 规格

## Why

需要一款全平台远程桌面软件：Windows 与 macOS 电脑可被远程控制，Android 手机作为控制端。用户没有自有服务器，因此默认接入 RustDesk 官方公共信令与中继服务；每台被控端联网后获得设备 ID，控制端凭 ID 与密码即可从公网发起连接。连接优先使用 P2P，打洞失败时自动回退到中继。

采用 RustDesk 二次开发，复用其成熟的屏幕采集、硬件编码、输入注入与 Flutter 跨端 UI，首期只交付「连得上、看得清、控得动」的核心闭环，避免从零自研协议与全平台适配。

## What Changes

- 建立 RustDesk fork 工程基线，固定上游版本（1.5.3），将 hbb_common 内置到仓库，统一品牌为「小闲远程」
- 默认接入 RustDesk 官方公共信令服务，设备联网后自动注册并获得持久 ID
- 启用官方 hbbr 中继，用户无需购买或维护服务器
- 连接优先 P2P，打洞失败时自动回退中继；均失败时明确提示
- 新增局域网自动发现：复用上游 UDP 广播实现，被控端应答，控制端展示「附近设备」并一键连接
- Windows / macOS 作为被控端：屏幕采集（H.264 优先硬编）、键鼠注入、剪贴板双向同步
- Windows / macOS / Android 作为控制端；Android 仅控制端，移除被控入口与相关权限
- 自适应画质：按网络状况动态调整分辨率、帧率、码率；静止画面降帧省流
- 三端打包：macOS dmg、Windows 安装包、Android APK，优先通过 CI 构建
- 安全加固：被控端连接确认、临时密码、密码错误限流、日志脱敏

## Impact

- Affected specs：本次新建 signaling-service、lan-discovery、screen-streaming、input-control、packaging 五个能力域
- Affected code（fork 后）：
  - `src/`：Rust 核心（会话、连接流程、P2P 与中继回退）
  - `libs/hbb_common`：配置项与协议
  - `libs/scrap`、`libs/enigo`、`libs/clipboard`：采集、注入、剪贴板
  - `flutter/`：UI、品牌资源、Android 端功能裁剪
  - `deploy/signaling/`：可选的仅 hbbs 自建部署配置
  - `.github/workflows`：三端构建与打包
- 环境约束：本机仅有 git 与 Command Line Tools，未安装 Rust、Flutter、JDK、Android SDK、完整 Xcode；macOS/Windows/Android 编译验证依赖安装工具链或 CI，本地以静态检查与脚本校验为主

## 非目标（MVP 不做）

- 自建公网中继与中转加速服务
- 文件传输、语音通话、会话录制、白板
- 账号体系、设备分组、Web 管理控制台
- iOS、Linux、Web 客户端
- Android 作为被控端

## ADDED Requirements

### Requirement: 设备标识与信令注册

系统 SHALL 为每台被控设备生成持久设备 ID，并默认通过 RustDesk 官方公共 hbbs 完成注册与连接撮合；系统 SHALL 在 P2P 不可用时使用官方 hbbr 中继，无需用户配置服务器。

#### Scenario: 被控端上线注册
- **WHEN** 被控端启动并连接互联网
- **THEN** 自动完成公共服务器注册并显示设备 ID，控制端可通过设备 ID 发起连接

#### Scenario: 直连失败
- **WHEN** P2P 打洞失败且官方中继可用
- **THEN** 控制端自动通过官方中继建立加密会话

### Requirement: 局域网自动发现

系统 SHALL 在同一网段通过 UDP 广播发现被控端（设备 ID、主机名、用户名、平台），控制端 SHALL 展示「附近设备」列表并支持一键连接。实现复用上游广播端口与协议，不额外引入 mDNS 依赖。

#### Scenario: 同网段发现
- **WHEN** 控制端与被控端在同一局域网且被控端允许被发现
- **THEN** 控制端在 3 秒内列出该设备，显示别名与平台

#### Scenario: 关闭发现
- **WHEN** 用户关闭「允许局域网发现」
- **THEN** 广播停止，其他控制端在超时后不再显示该设备

### Requirement: 连接鉴权与被控确认

系统 SHALL 使用「设备 ID + 临时密码/固定密码」鉴权，并 SHALL 默认要求被控端本机点击确认连接（approve-mode=click）；同一来源连续 5 次密码错误后 SHALL 锁定 60 秒。

#### Scenario: 临时密码连接
- **WHEN** 控制端输入正确临时密码
- **THEN** 被控端弹出连接确认窗口，用户点击接受后建立会话

#### Scenario: 密码错误限流
- **WHEN** 同一来源连续输错 5 次密码
- **THEN** 该来源被拒绝 60 秒，界面显示剩余等待时间

### Requirement: 屏幕采集与编码（被控端）

系统 SHALL 在 Windows 与 macOS 采集屏幕画面，优先使用硬件编码（H.264），并 SHALL 根据网络状况动态调整分辨率、帧率与码率。

#### Scenario: 1080p 局域网会话
- **WHEN** 局域网内控制端发起 1080p 会话
- **THEN** 首帧 ≤ 1.5 秒，30fps 下端到端延迟 ≤ 120ms（同网段有线或 5GHz）

#### Scenario: 静止画面省流
- **WHEN** 画面连续 3 秒无变化
- **THEN** 帧率自动降至 ≤ 5fps

#### Scenario: 多显示器
- **WHEN** 被控端连接了多块屏幕
- **THEN** 默认共享主屏，会话中可切换共享屏幕

### Requirement: 控制端交互

系统 SHALL 支持 Windows/macOS 的鼠标键盘控制，以及 Android 的触控映射（单指拖动=移动、单击=左键、双指滑动=滚轮、长按拖动=按住左键）、虚拟键盘输入与画面缩放平移。

#### Scenario: Android 触控操作
- **WHEN** 用户在 Android 上单指拖动
- **THEN** 被控端鼠标同步移动，延迟 ≤ 150ms（5GHz 局域网）

#### Scenario: 文字输入
- **WHEN** 用户通过 Android 虚拟键盘输入文本
- **THEN** 文本经 Unicode 输入通道送达被控端并完成上屏

### Requirement: 剪贴板同步

系统 SHALL 支持被控端与控制端之间的双向文本剪贴板同步，并 SHALL 提供开关。

#### Scenario: 文本复制
- **WHEN** 控制端复制文本且同步开关开启
- **THEN** 被控端剪贴板在 500ms 内更新为相同文本

### Requirement: Android 仅控制端

Android 应用 SHALL 只提供控制端能力，SHALL NOT 提供「允许被控」入口，SHALL NOT 声明无障碍服务或请求屏幕录制授权。

#### Scenario: Android 功能边界
- **WHEN** 用户打开 Android 应用
- **THEN** 仅可见「连接设备 / 附近设备 / 设置」，无被控入口，权限清单不含无障碍与录屏相关声明

### Requirement: 品牌化与分发

系统 SHALL 以「小闲远程」为应用名，统一图标、包名、版本号，产出 macOS dmg、Windows 安装包、Android APK。

#### Scenario: 三端产物
- **WHEN** CI 在对应平台执行打包
- **THEN** 产出可安装文件，安装后应用名、图标、关于页版本一致

#### Scenario: 本机构建能力不足
- **WHEN** 本地缺少 Rust / Flutter / JDK / Android SDK / 完整 Xcode
- **THEN** 通过 CI 完成构建，本地只做静态检查与脚本校验

### Requirement: 会话安全

系统 SHALL 复用 RustDesk 的端到端会话加密；日志 SHALL NOT 记录密码、剪贴板内容与画面数据。

#### Scenario: 抓包不可读
- **WHEN** 在链路上抓取会话流量
- **THEN** 内容为密文，无法还原画面或输入内容

## MODIFIED Requirements

无（全新项目）。

## REMOVED Requirements

无。
