# 小闲远程

面向 Windows、macOS 与 Android 的远程桌面客户端，基于 RustDesk 1.5.3 二次开发。

## 产品边界

- 被控端：Windows、macOS
- 控制端：Windows、macOS、Android
- Android 仅作控制端，不提供被控入口，不声明无障碍服务与录屏权限
- 默认使用 RustDesk 官方公共信令与中继服务，无需用户自建服务器
- 每台被控端联网后自动注册持久设备 ID；控制端输入对方 ID 与密码，经本机确认后连接
- 连接优先尝试 P2P 直连，失败时自动通过官方中继建立会话
- 局域网内仍可通过 UDP 广播自动发现设备
- 品牌名「小闲远程」，内部可执行文件名、配置目录保持 ASCII `rustdesk`，避免多平台路径问题

## 目录

- `src/`：Rust 核心（会话、被控服务、信令、局域网发现）
- `libs/hbb_common/`：共享配置与协议（已内置到仓库，便于携带本项目定制）
- `libs/scrap/`、`libs/enigo/`、`libs/clipboard/`：屏幕采集、输入注入、剪贴板
- `flutter/`：跨端 UI
- `deploy/signaling/`：可选的仅 hbbs 自建信令部署
- `.github/workflows/xiaoxian-package.yml`：复用上游构建矩阵产出三端安装包

## 安装

安装包发布在本仓库的 GitHub Releases，文件名形如 `xiaoxian-<版本>-<平台>.<扩展名>`。

- **Android**：下载 `xiaoxian-<版本>-android-arm64.apk`，首次安装需允许「安装未知应用」，打开 APK 后按系统安装器提示完成安装。
- **macOS**：下载 `xiaoxian-<版本>-macos-universal.dmg`（无通用包时为 `-macos-arm64.dmg` 或 `-macos-x86_64.dmg`），打开后将「小闲远程」拖入「应用程序」。首次打开若提示无法验证开发者，右键（或按住 Control 点击）图标选择「打开」，或在「系统设置 → 隐私与安全性」中允许。
- **Windows**：下载 `xiaoxian-<版本>-windows-x64.exe`（或 `.msi`）并运行；如出现 SmartScreen 提示，选择「更多信息 → 仍要运行」。

## 应用内升级

- 在「设置 → 关于与更新 → 检查更新」中读取本仓库 Releases 的最新版本，与当前版本比较后下载对应平台的安装包。
- Android：下载完成后调起系统安装器，确认后覆盖安装。
- Windows / macOS：下载完成后打开安装包（`.exe` / `.msi` / `.dmg`），按提示完成升级。macOS 请在拖入「应用程序」前先退出正在运行的「小闲远程」。
- 更新源固定为本仓库 `2026xiaoxian/xiaoxian-remote` 的 GitHub Releases；检查更新与下载需要设备能够访问 GitHub，网络受限时会提示失败，可在同一位置重试。

## 发布新版本

1. 按需修改版本号后打标签并推送：`git tag xiaoxian-vX.Y.Z && git push origin xiaoxian-vX.Y.Z`。
2. `Xiaoxian Remote Package` 工作流自动构建 Windows、macOS 与 Android 安装包。
3. 工作流中的 `release` job 将关键产物重命名（如 `xiaoxian-X.Y.Z-android-arm64.apk`）后发布到该标签的 Release。
4. 已安装用户可通过「检查更新」获取新版本。

## 连接与访问控制

- **免密重连**：控制端首次输入设备 ID + 密码并连接成功后，会按设备记住密码（仅保存加盐哈希）。之后点击最近设备即可直接连接，无需再次输入；连接卡片中的「清除密码」可删除记录。
- **密码直连免确认**：被控端收到正确密码后直接接受连接，不需要本机点击确认；未提供密码时仍可按原设置使用点击确认。
- **无账号**：桌面端与移动端均不显示账户、登录或退出登录入口，安装后自动生成设备 ID 与临时密码，连接历史自动保存在本机。
- **控制端黑名单**：被控端在「设置 → 安全 → 控制端管理」中可查看连接过的控制端（名称、ID、平台、最后连接时间），支持拉黑、解除拉黑和删除记录。黑名单优先于密码校验，拉黑后即使密码正确也无法连接；删除记录后可通过设备 ID + 密码重新连接。

## 公网连接

默认配置为 `rs-ny.rustdesk.com`，安装后无需填写服务器地址。被控端首页显示设备 ID 与临时密码，控制端输入后即可发起连接；默认密码验证通过后直接进入控制，无需被控端确认（无密码时可在设置中使用点击确认）。

官方公共服务负责设备注册、连接撮合及必要时的中继转发，其可用性与服务政策由 RustDesk 公共服务决定。`deploy/signaling/` 中的仅 hbbs 配置保留为可选部署方式，不提供中继，严格 NAT 环境下可能无法连接。

## 构建

本地需要 Rust、Flutter 3.24.5、JDK 17、Android SDK/NDK，macOS 构建还需要完整 Xcode。当前开发机未安装上述工具链，构建由 CI 完成：

- GitHub Actions → `Xiaoxian Remote Package` → Run workflow
- 或推送 `xiaoxian-v*` 标签自动触发

CI 复用上游 `flutter-build.yml`，未配置签名密钥时产出未签名安装包。

## 已知限制

- 未进行真机性能验收（首帧、延迟、带宽）
- 安装包未使用商业证书签名（Android 使用调试签名，Windows/macOS 未签名），安装时系统会提示来源不明，需在系统中手动允许
- Windows MSI 的产品显示名仍沿用上游 `RustDesk`（应用内、窗口标题与文件属性已改为 Xiaoxian Remote / 小闲远程）；彻底改名需同步调整可执行文件名与签名配置
- 公网控制码连接依赖 RustDesk 官方公共服务，公共注册或中继不可用时会连接失败
- 上游功能中的文件传输、语音、录制、账号体系不在本期范围；本版本已移除账户/登录入口，不提供云地址簿

---

以下为上游 RustDesk 原始说明，许可证与版权声明保持不变。

<p align="center">
  <img src="res/icon.png" alt="小闲远程" width="96"><br>
  <a href="#raw-steps-to-build">Build</a> •
  <a href="#how-to-build-with-docker">Docker</a> •
  <a href="#file-structure">Structure</a> •
  <a href="#screenshots">Screenshots</a><br>
  [<a href="docs/README-UA.md">Українська</a>] | [<a href="docs/README-CS.md">česky</a>] | [<a href="docs/README-ZH.md">中文</a>] | [<a href="docs/README-HU.md">Magyar</a>] | [<a href="docs/README-ES.md">Español</a>] | [<a href="docs/README-FA.md">فارسی</a>] | [<a href="docs/README-FR.md">Français</a>] | [<a href="docs/README-DE.md">Deutsch</a>] | [<a href="docs/README-PL.md">Polski</a>] | [<a href="docs/README-ID.md">Indonesian</a>] | [<a href="docs/README-FI.md">Suomi</a>] | [<a href="docs/README-ML.md">മലയാളം</a>] | [<a href="docs/README-JP.md">日本語</a>] | [<a href="docs/README-NL.md">Nederlands</a>] | [<a href="docs/README-IT.md">Italiano</a>] | [<a href="docs/README-RU.md">Русский</a>] | [<a href="docs/README-PTPT.md">Português (Portugal)</a>] | [<a href="docs/README-PTBR.md">Português (Brasil)</a>] | [<a href="docs/README-EO.md">Esperanto</a>] | [<a href="docs/README-KR.md">한국어</a>] | [<a href="docs/README-AR.md">العربي</a>] | [<a href="docs/README-VN.md">Tiếng Việt</a>] | [<a href="docs/README-DA.md">Dansk</a>] | [<a href="docs/README-GR.md">Ελληνικά</a>] | [<a href="docs/README-TR.md">Türkçe</a>] | [<a href="docs/README-NO.md">Norsk</a>] | [<a href="docs/README-RO.md">Română</a>]<br>
  <b>We need your help to translate this README, <a href="https://github.com/rustdesk/rustdesk/tree/master/src/lang">RustDesk UI</a> and <a href="https://github.com/rustdesk/doc.rustdesk.com">RustDesk Doc</a> to your native language</b>
</p>

> [!Caution]
> **Misuse Disclaimer:** <br>
> The developers of RustDesk do not condone or support any unethical or illegal use of this software. Misuse, such as unauthorized access, control or invasion of privacy, is strictly against our guidelines. The authors are not responsible for any misuse of the application.


Chat with us: [Discord](https://discord.gg/nDceKgxnkV) | [Twitter](https://twitter.com/rustdesk) | [Reddit](https://www.reddit.com/r/rustdesk) | [YouTube](https://www.youtube.com/@rustdesk)

[![RustDesk Server Pro](https://img.shields.io/badge/RustDesk%20Server%20Pro-Advanced%20Features-blue)](https://rustdesk.com/pricing.html)

Yet another remote desktop solution, written in Rust. Works out of the box with no configuration required. You have full control of your data, with no concerns about security. You can use our rendezvous/relay server, [set up your own](https://rustdesk.com/server), or [write your own rendezvous/relay server](https://github.com/rustdesk/rustdesk-server-demo).

![image](https://user-images.githubusercontent.com/71636191/171661982-430285f0-2e12-4b1d-9957-4a58e375304d.png)

RustDesk welcomes contribution from everyone. See [CONTRIBUTING.md](docs/CONTRIBUTING.md) for help getting started.

[**FAQ**](https://github.com/rustdesk/rustdesk/wiki/FAQ)

[**BINARY DOWNLOAD**](https://github.com/rustdesk/rustdesk/releases)

[**NIGHTLY BUILD**](https://github.com/rustdesk/rustdesk/releases/tag/nightly)

[<img src="https://f-droid.org/badge/get-it-on.png"
    alt="Get it on F-Droid"
    height="80">](https://f-droid.org/en/packages/com.carriez.flutter_hbb)
[<img src="https://flathub.org/api/badge?svg&locale=en"
    alt="Get it on Flathub"
    height="80">](https://flathub.org/apps/com.rustdesk.RustDesk)

## Dependencies

Desktop versions use Flutter or Sciter (deprecated) for GUI. This tutorial is for Sciter only, since it is easier and more friendly to start. Check out our [CI](https://github.com/rustdesk/rustdesk/blob/master/.github/workflows/flutter-build.yml) for building the Flutter version.

Please download Sciter dynamic library yourself.

[Windows](https://raw.githubusercontent.com/c-smile/sciter-sdk/master/bin.win/x64/sciter.dll) |
[Linux](https://raw.githubusercontent.com/c-smile/sciter-sdk/master/bin.lnx/x64/libsciter-gtk.so) |
[macOS](https://raw.githubusercontent.com/c-smile/sciter-sdk/master/bin.osx/libsciter.dylib)

## Raw Steps to build

- Prepare your Rust development env and C++ build env

- Install [vcpkg](https://github.com/microsoft/vcpkg), and set `VCPKG_ROOT` env variable correctly

  - Windows: vcpkg install libvpx:x64-windows-static libyuv:x64-windows-static opus:x64-windows-static aom:x64-windows-static
  - Linux/macOS: vcpkg install libvpx libyuv opus aom

- run `cargo run`

## [Build](https://rustdesk.com/docs/en/dev/build/)

## How to Build on Linux

### Ubuntu 18 (Debian 10)

```sh
sudo apt install -y zip g++ gcc git curl wget nasm yasm libgtk-3-dev clang libxcb-randr0-dev libxdo-dev \
        libxfixes-dev libxcb-shape0-dev libxcb-xfixes0-dev libasound2-dev libpulse-dev cmake make \
        libclang-dev ninja-build libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev
```

### openSUSE Tumbleweed

```sh
sudo zypper install gcc-c++ git curl wget nasm yasm gcc gtk3-devel clang libxcb-devel libXfixes-devel cmake alsa-lib-devel gstreamer-devel gstreamer-plugins-base-devel xdotool-devel
```

### Fedora 28 (CentOS 8)

```sh
sudo yum -y install gcc-c++ git curl wget nasm yasm gcc gtk3-devel clang libxcb-devel libxdo-devel libXfixes-devel pulseaudio-libs-devel cmake alsa-lib-devel gstreamer1-devel gstreamer1-plugins-base-devel
```

### Arch (Manjaro)

```sh
sudo pacman -Syu --needed unzip git cmake gcc curl wget yasm nasm zip make pkg-config clang gtk3 xdotool libxcb libxfixes alsa-lib pipewire
```

### Install vcpkg

```sh
git clone https://github.com/microsoft/vcpkg
cd vcpkg
git checkout 2023.04.15
cd ..
vcpkg/bootstrap-vcpkg.sh
export VCPKG_ROOT=$HOME/vcpkg
vcpkg/vcpkg install libvpx libyuv opus aom
```

### Fix libvpx (For Fedora)

```sh
cd vcpkg/buildtrees/libvpx/src
cd *
./configure
sed -i 's/CFLAGS+=-I/CFLAGS+=-fPIC -I/g' Makefile
sed -i 's/CXXFLAGS+=-I/CXXFLAGS+=-fPIC -I/g' Makefile
make
cp libvpx.a $HOME/vcpkg/installed/x64-linux/lib/
cd
```

### Build

```sh
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source $HOME/.cargo/env
git clone --recurse-submodules https://github.com/rustdesk/rustdesk
cd rustdesk
mkdir -p target/debug
wget https://raw.githubusercontent.com/c-smile/sciter-sdk/master/bin.lnx/x64/libsciter-gtk.so
mv libsciter-gtk.so target/debug
VCPKG_ROOT=$HOME/vcpkg cargo run
```

## How to build with Docker

Begin by cloning the repository and building the Docker container:

```sh
git clone https://github.com/rustdesk/rustdesk
cd rustdesk
git submodule update --init --recursive
docker build -t "rustdesk-builder" .
```

Then, each time you need to build the application, run the following command:

```sh
docker run --rm -it -v $PWD:/home/user/rustdesk -v rustdesk-git-cache:/home/user/.cargo/git -v rustdesk-registry-cache:/home/user/.cargo/registry -e PUID="$(id -u)" -e PGID="$(id -g)" rustdesk-builder
```

Note that the first build may take longer before dependencies are cached, subsequent builds will be faster. Additionally, if you need to specify different arguments to the build command, you may do so at the end of the command in the `<OPTIONAL-ARGS>` position. For instance, if you wanted to build an optimized release version, you would run the command above followed by `--release`. The resulting executable will be available in the target folder on your system, and can be run with:

```sh
target/debug/rustdesk
```

Or, if you're running a release executable:

```sh
target/release/rustdesk
```

Please ensure that you run these commands from the root of the RustDesk repository, or the application may not find the required resources. Also note that other cargo subcommands such as `install` or `run` are not currently supported via this method as they would install or run the program inside the container instead of the host.

## File Structure

- **[libs/hbb_common](https://github.com/rustdesk/rustdesk/tree/master/libs/hbb_common)**: video codec, config, tcp/udp wrapper, and some other utility functions shared with the server
- **[libs/base](https://github.com/rustdesk/rustdesk/tree/master/libs/base)**: protobuf, fs functions for file transfer, keyboard and platform code used only by this app
- **[libs/scrap](https://github.com/rustdesk/rustdesk/tree/master/libs/scrap)**: screen capture
- **[libs/enigo](https://github.com/rustdesk/rustdesk/tree/master/libs/enigo)**: platform specific keyboard/mouse control
- **[libs/clipboard](https://github.com/rustdesk/rustdesk/tree/master/libs/clipboard)**: file copy and paste implementation for Windows, Linux, macOS.
- **[src/ui](https://github.com/rustdesk/rustdesk/tree/master/src/ui)**: obsolete Sciter UI (deprecated)
- **[src/server](https://github.com/rustdesk/rustdesk/tree/master/src/server)**: audio/clipboard/input/video services, and network connections
- **[src/client.rs](https://github.com/rustdesk/rustdesk/tree/master/src/client.rs)**: start a peer connection
- **[src/rendezvous_mediator.rs](https://github.com/rustdesk/rustdesk/tree/master/src/rendezvous_mediator.rs)**: Communicate with [rustdesk-server](https://github.com/rustdesk/rustdesk-server), wait for remote direct (TCP hole punching) or relayed connection
- **[src/platform](https://github.com/rustdesk/rustdesk/tree/master/src/platform)**: platform specific code
- **[flutter](https://github.com/rustdesk/rustdesk/tree/master/flutter)**: Flutter code for desktop and mobile

## Screenshots

![Connection Manager](https://github.com/rustdesk/rustdesk/assets/28412477/db82d4e7-c4bc-4823-8e6f-6af7eadf7651)

![Connected to a Windows PC](https://github.com/rustdesk/rustdesk/assets/28412477/9baa91e9-3362-4d06-aa1a-7518edcbd7ea)

![File Transfer](https://github.com/rustdesk/rustdesk/assets/28412477/39511ad3-aa9a-4f8c-8947-1cce286a46ad)

![TCP Tunneling](https://github.com/rustdesk/rustdesk/assets/28412477/78e8708f-e87e-4570-8373-1360033ea6c5)

