# WiseInlines iOS IPA Builder

这个仓库只包含「英语乐园 · 本地版」的 iOS WebView 壳工程源码（`ios/`）与 GitHub Actions 工作流（`.github/workflows/build-ios.yml`）。

推送代码或手动运行 Actions 中的 **Build iOS IPA** 工作流后，会在 GitHub Releases 自动生成可下载的 `WiseInlines.ipa`（未签名，供 Sideloadly / AltStore 重签安装）。

App 首次打开后，在顶部地址栏输入运行本地服务的电脑局域网地址，例如 `http://192.168.1.100:3000`。
