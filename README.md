# TYFZA1 × MaoFan Firmware

天邑 TYFZA1 全千兆版（4×千兆、双频 Wi-Fi 6、USB 3.0、RTL9617C 四核 A55、512MB 内存、256MB 闪存）专属自编译固件项目，与其他机型项目完全独立。

## 设计目标

- **面板好看不老套**：MaoFan（猫点饭）主题为默认，深色科技仪表盘首页配合 MaoFan 的暖橙下载 / 青蓝上传配色、毛玻璃圆角卡片、68px 图标栏与 iOS 风格开关。
- **功能丰富**：网络基础、无线、应用过滤与限速、OpenClash、WireGuard/ZeroTier、USB 共享与下载、系统工具，一类功能只留一个主力。
- **内存占用低**：常驻服务最小化，重功能默认关、按需开；闲置目标 180MB 以内，开代理后仍留 130MB 以上余量。

## 效果图

![桌面仪表盘（深色）](design/dashboard-desktop.webp)

![桌面仪表盘（浅色）](design/dashboard-light.webp)

![登录页](design/login.webp)

![手机端](design/dashboard-mobile.webp)

> 效果图为设计示意，图中的速率、IP、版本号等为示例数据；实现时全部读取设备真实状态，WAN 口为千兆。

## 状态

设计阶段。功能清单与设计原则见 [DESIGN.md](DESIGN.md)，仪表盘静态原型见 `design/dashboard-mockup.html`。
