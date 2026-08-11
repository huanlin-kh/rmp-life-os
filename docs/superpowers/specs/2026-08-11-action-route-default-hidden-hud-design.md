# 行动路径默认隐藏 HUD 设计

## 目标

行动路径的小人路径图首次显示时采用隐藏模式。用户点击地图空白处显示全部 HUD，再次点击空白处重新隐藏。

## 当前能力

`ActionExpeditionHomeReplica` 已由 `hudPanelsVisible` 统一控制顶部资料、今日计划、右侧工具、成长卡和世界入口，并通过 `toggleHUDPanels()` 响应地图空白点击。路径、小人、晶石和“开启你的第一步”提示不受该状态控制。

## 方案

将 `hudPanelsVisible` 的初始值从 `true` 改为 `false`，继续复用现有 `toggleHUDPanels()` 双向切换。不要在 `onAppear` 中重复重置状态，也不新增 `UserDefaults` 或 `AppStorage`。

## 行为

- 首次进入行动路径：HUD 隐藏。
- 点击地图空白处：HUD 显示。
- 再次点击地图空白处：HUD 隐藏。
- 弹窗打开时继续禁止切换，沿用现有保护条件。
- 顶部“问题解决 AI / 行动路径”页面切换器始终可点击。

## 范围

- 只修改行动路径 HUD 的初始显示状态。
- 不改变问题解决 AI 页面。
- 不改变路径、小人、晶石、弹窗和按钮业务流程。

## 验收

- 回归测试确认初始值为 `false`，空白点击仍调用 `toggleHUDPanels()`，函数仍使用 `.toggle()`。
- 模拟器首次进入时 HUD 隐藏；连续两次空白点击依次显示、隐藏。
- 全仓测试和 iOS Debug Build 通过。
