# Tasks

- [x] Task 1: 建立 RustDesk fork 工程基线
  - [x] SubTask 1.1: 克隆 RustDesk 上游代码到工程目录，固定版本并保留 LICENSE 与版权声明
  - [x] SubTask 1.2: 在 README 记录上游版本、目录结构与升级方式
  - [x] SubTask 1.3: 梳理三端构建入口与依赖清单（Rust、Flutter、JDK/NDK、Xcode），确认 CI 可覆盖的构建矩阵

- [x] Task 2: 品牌化配置
  - [x] SubTask 2.1: 应用名统一为「小闲远程」，更新窗口标题、关于页、托盘名称
  - [x] SubTask 2.2: 替换三端应用图标与启动图
  - [x] SubTask 2.3: 统一包名/Bundle ID、版本号与签名占位配置

- [x] Task 3: 官方公共信令服务接入
  - [x] SubTask 3.1: 默认使用 RustDesk 官方公共注册服务器，无需用户配置服务器
  - [x] SubTask 3.2: 保留仅 hbbs 的可选自建部署配置
  - [ ] SubTask 3.3: 验证被控端公网注册与设备 ID 分配

- [x] Task 4: P2P 与中继自动回退
  - [x] SubTask 4.1: 启用官方中继，连接优先尝试 P2P 直连
  - [x] SubTask 4.2: P2P 打洞失败时自动回退中继，均失败时给出明确提示
  - [x] SubTask 4.3: 静态校验控制端与被控端的中继路径均已启用

- [x] Task 5: 局域网自动发现（UDP 广播，复用上游实现）
  - [x] SubTask 5.1: 被控端应答发现广播（设备 ID、主机名、用户名、平台），「允许局域网发现」默认开启并可关闭
  - [x] SubTask 5.2: 控制端实现服务浏览与设备列表（3 秒内出结果、离线自动移除）
  - [x] SubTask 5.3: 列表项支持一键发起连接，复用现有 ID 连接流程

- [x] Task 6: Android 仅控制端裁剪
  - [x] SubTask 6.1: 隐藏/移除「允许被控」入口与相关设置页
  - [x] SubTask 6.2: 移除无障碍服务声明与录屏授权请求，校验权限清单
  - [x] SubTask 6.3: 完善触控映射、虚拟键盘与画面缩放平移

- [x] Task 7: 安全加固
  - [x] SubTask 7.1: 默认要求被控端点击确认连接（approve-mode=click）
  - [x] SubTask 7.2: 临时密码生成与错误后轮换，固定密码设置
  - [x] SubTask 7.3: 同一来源连续 5 次密码错误锁定 60 秒
  - [x] SubTask 7.4: 日志脱敏，排除密码、剪贴板与画面数据

- [x] Task 8: 打包与 CI
  - [ ] SubTask 8.1: macOS 构建与 dmg 打包（Apple Silicon + Intel）
  - [ ] SubTask 8.2: Windows 构建与安装包产出
  - [ ] SubTask 8.3: Android APK 构建（含签名占位）
  - [x] SubTask 8.4: GitHub Actions 三端构建矩阵，产物归档

- [ ] Task 9: 验收测试
  - [ ] SubTask 9.1: 链路矩阵：Windows↔macOS、Android→Windows、Android→macOS
  - [ ] SubTask 9.2: 性能实测：首帧、延迟、带宽、静止降帧，记录数据
  - [ ] SubTask 9.3: 异常场景：密码错误锁定、断线重连、关闭发现、P2P 失败后中继回退

- [ ] Task 10: 环境可用后的构建与真机验证
  - [ ] SubTask 10.1: 在具备 Rust / Flutter / JDK / Android SDK / Xcode 的环境执行本地构建
  - [ ] SubTask 10.2: 触发 `Xiaoxian Remote Package` 工作流，确认三端产物可下载安装
  - [ ] SubTask 10.3: 完成两台设备公共服务器注册、ID/密码连接及中继回退验证

# Task Dependencies

- Task 2、Task 3、Task 5 依赖 Task 1
- Task 4 依赖 Task 3
- Task 6 依赖 Task 2
- Task 7 依赖 Task 2、Task 3
- Task 8 依赖 Task 2、Task 6
- Task 9 依赖 Task 4、Task 5、Task 6、Task 7、Task 8
- Task 10 依赖 Task 8、Task 9
- Task 3 与 Task 5 可并行；Task 2 与 Task 3 可并行
