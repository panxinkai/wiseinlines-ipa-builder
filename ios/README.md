# WiseInlines iOS（IPA）打包说明

本目录是「英语乐园 · 本地版」的 iOS WebView 壳工程，App 名称为 **英语乐园**，打开后通过顶部地址栏连接你电脑上运行的本地服务（`http://电脑局域网IP:3000`）。

> 重要：**IPA 是 iOS 应用包，必须在 macOS + Xcode 环境下编译签名**。Windows 上无法直接生成可安装的 `.ipa` 二进制；本目录提供完整源码和一键打包脚本，拿到任意一台 Mac（或使用 GitHub Actions 的 macOS 运行器）即可生成 `WiseInlines.ipa`。

## 方式一：Mac 命令行一键打包（最简单）

要求：macOS，已安装 Xcode 或 Xcode Command Line Tools（终端执行 `xcode-select --install`）。

```bash
cd wiseinlines_local/ios
bash build_ipa.sh
```

成功后会在 `ios/WiseInlines.ipa` 生成 IPA（未签名，供 Sideloadly / AltStore / Apple Configurator 用你的 Apple ID 重签安装）。

## 方式二：Xcode 图形界面运行 / 打包

1. 安装 [XcodeGen](https://github.com/yonaskolb/XcodeGen)：`brew install xcodegen`
2. 在 `ios/` 目录执行：`xcodegen generate`，生成 `WiseInlines.xcodeproj`
3. 用 Xcode 打开工程，选择你的 Apple ID 开发者 Team，连接 iPhone 后点击 Run 即可真机安装；
   或菜单 `Product > Archive` 导出 IPA。

## 安装到 iPhone

- **Sideloadly**（Windows/Mac 均可）：把 `WiseInlines.ipa` 拖进去，输入 Apple ID 签名并安装到连接的 iPhone（免费 Apple ID 签名有效期 7 天，到期重签即可）。
- **AltStore / AltServer**：在电脑运行 AltServer，把 IPA 通过 AltStore 安装到同一 Wi-Fi 下的 iPhone。
- **Apple Configurator / Xcode**：适合有开发者证书的情况。

## App 使用说明

1. 电脑上先双击 `wiseinlines_local/start.bat` 启动本地服务（默认监听 `0.0.0.0:3000`）。
2. 查看电脑局域网 IP：Windows 命令行执行 `ipconfig`，找到「IPv4 地址」，例如 `192.168.1.100`。
3. 确保 Windows 防火墙允许 `runtime\node.exe` / `node.exe` 在专用网络通信（首次启动弹窗选择「允许访问」）。
4. 手机与电脑连接**同一个 Wi-Fi**；打开 App，在顶部地址栏输入：
   `http://192.168.1.100:3000`（换成你的电脑 IP），点击「连接」。
5. 之后每次打开 App 会自动记住上次地址；更换 Wi-Fi 或 IP 变化时在顶部地址栏改一下即可。
6. 登录账号：管理员 `admin / admin`；玩家号 `aaaaaa / aaaaaa`。

## 常见问题

- **提示无法连接 / 连接失败**：确认电脑 `start.bat` 黑窗仍在运行、手机与电脑在同一局域网、IP 和端口正确、防火墙已放行；部分路由器开启了「AP 隔离」会导致手机无法访问电脑，需要在路由器关闭 AP 隔离。
- **顶部白条挡住画面**：这是为了让你能随时修改服务器地址；游戏内横屏时也可正常使用。
- **想修改 App 名称/图标**：改 `WiseInlines/Info.plist` 的 `CFBundleDisplayName`，替换 `WiseInlines/Assets.xcassets/AppIcon.appiconset/` 中的 PNG 即可。
- **不想打包 IPA 的替代方案**：iPhone Safari 打开 `http://电脑IP:3000/`，点击分享 →「添加到主屏幕」，也能像 App 一样全屏使用（无需签名，但依赖电脑服务运行）。
