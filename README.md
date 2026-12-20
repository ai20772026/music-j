# Coda Fluid Pages (越狱版)

本目录是独立于 Coda-11 应用项目的 Theos/Logos 工程，不使用 Coda-11 的 PluginSDK。它在 Coda 主窗口叠加低对比度、不可交互的流体渐变和缓慢漂移色云；在 iOS 26 的 iPhone 原生标签栏上方增加 Coda-02 风格的五项玻璃导航。它不替换 SwiftUI 页面、不访问网络。

## 当前适配范围

Coda-02 与 Coda-11 的根页面结构已经不同：Coda-11 当前是「推荐」「探索（内部使用 SearchView）」和「音乐库」三个根标签，没有独立的「搜索」或「我的」根页面。iOS 26 五项导航的「探索/搜索」都指向现有 SearchView，「音乐库/我的」都指向现有 LibraryView；它们是导航别名，不会凭空恢复已移除的页面或数据功能。旧版 iOS 保留 Coda-11 原有自绘导航，避免用不可路由的覆盖按钮破坏交互。

流体色云参考 Coda-02 `FlowingPalettePageBackground` 的低饱和渐变、模糊色块和慢速漂移，并响应系统“减弱动态效果”设置。新增导航参考 Coda-02 `GlassTabBar` 的五项胶囊布局、玻璃材质和弹性选中态。

## 构建

本地构建需要 macOS、Xcode Command Line Tools、Theos、ldid 和 xz。GitHub Actions 会从 Theos 官方仓库安装 Theos，并链接 runner 中的 iOS SDK。CI 不安装 Homebrew fakeroot：Theos 自带的 `dm.pl` 在无 fakeroot 模式下会直接写入 root 所有权，避免 arm64e 打包阶段与 Homebrew 注入库架构冲突。

```sh
make clean package FINALPACKAGE=1
```

工程使用 rootless 路径，最低目标为 iOS 16。GitHub Actions 会在 macOS runner 上自动构建并发布两个 workflow artifact 文件：

- `CodaFluidPages.deb`：在越狱设备上通过 Sileo/Zebra 安装的 Debian 包。
- `CodaFluidPages.dylib`：Theos 为 arm64/arm64e 构建的注入库。

构建过滤器只匹配 Coda 正式版及 `.dev`、`.dev2` 开发版 bundle ID。注入成功时，设备系统日志会出现 `[CodaFluidPages] injected into ...` 和 `attached fluid canvas ...`。安装后需在越狱环境中重启 Coda 进程；移除 tweak 后再启动 Coda 即恢复原样。

> 此 Windows 工作区不包含 Apple iOS SDK / Theos，因此本地无法生成可安装的二进制；请使用仓库中的 GitHub Actions macOS 构建。
