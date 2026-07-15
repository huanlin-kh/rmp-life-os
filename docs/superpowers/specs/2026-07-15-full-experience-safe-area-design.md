# 完整经历页顶部安全区修复设计

## 背景

「我的世界 → 人生轨迹 → 完整经历」页的中间标题和年份位于灵动岛后方。外层 `MyWorldLifeWorkspaceRoot` 对容器使用了 `.ignoresSafeArea()`，导致内层 `GeometryReader` 的 `safeAreaInsets.top` 可能为 `0`。页面当前直接使用该值定位顶栏，因此没有避让刘海或灵动岛。

## 范围

- 只修复 `MyWorldLifeTrackStablePage` 中「完整经历」页的顶部安全区计算。
- 标题/年份、返回按钮、分享按钮和更多按钮共享同一顶部安全区基线。
- 不修改页面路由、页签状态、数据模型、RMP Engine 或 Prompt。
- 不修改当前工作区中其他未提交改动。

## 方案

在页面的 `GeometryReader` 中建立唯一的有效顶部安全区：

```swift
let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
```

将该值传入 `fullExperiencePage`，然后继续由 `fullExperienceHeader` 统一使用。这与项目内其他沉浸式 SwiftUI 页面的处理一致：Geometry 值有效时使用 Geometry 值，外层忽略安全区导致 Geometry 值丢失时，使用 key window 的真实 inset 兜底。

## 验证

1. 先添加源码回归测试，要求「完整经历」页必须计算 `max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())`，并把结果传入详情页。
2. 修改前运行该测试，确认它因缺少兜底而失败。
3. 实施最小修复后，运行该回归测试和相关「我的世界」测试。
4. 运行 iOS Debug Build，确认 SwiftUI 编译通过。

## 验收标准

- 在带刘海或灵动岛的 iPhone 上，页面标题和年份完整显示于顶部安全区下方。
- 左右按钮与中间标题共用同一垂直基线，且可点击。
- 无灵动岛设备不产生额外下移。
- 页签、时间线和滚动内容的相对布局保持不变。
