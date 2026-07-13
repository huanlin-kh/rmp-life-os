# Starter Guide Debug Skip Focus Design

**Date:** 2026-07-13
**Status:** Proposed
**Scope:** 新手远征页 Debug 测试按钮，用于跳过一分钟专注并立即进入完成奖励弹窗

## 1. 背景

新手远征页当前只能点击“开始第一局”进入行动模块的一分钟专注。真实专注完成后，Action 模块发送 starterGuideBeginnerExpeditionRewardRequested 通知；HomeView 清理专注呈现状态，StarterGuidePage 播放奖励动画并展示“新手远征完成”弹窗。

开发调试需要直接检查专注完成后的页面，但不能新增绕过现有完成事件的第二条状态路径。

## 2. 目标

- 在新手远征页增加“测试：跳过专注”按钮。
- 按钮仅在 Debug 构建中存在。
- 点击后复用现有完成通知，让 HomeView 和 StarterGuidePage 继续通过同一个入口闭环。
- Debug 跳过时立即展示完成奖励弹窗，不等待真实流程中的 3.1 秒动画延迟。
- 保留奖励撒花和完成视觉。
- 防止重复点击重复触发。

## 3. 非目标

- 不模拟或写入一分钟专注时长。
- 不增加 XP、竞技分、任务完成次数或正式专注记录。
- 不修改 Action 模块的真实计时和结算逻辑。
- 不在 Release 构建中暴露测试按钮。
- 不直接修改 HomeView 的专注状态变量。

## 4. 方案

采用复用现有完成通知的方案。

Debug 按钮发送 starterGuideBeginnerExpeditionRewardRequested，通知 object 增加 debugSkip=true 标记。HomeView 仍使用原有监听清理 beginnerExpeditionFocusActive 和 beginnerExpeditionFocusPresented。StarterGuidePage 的监听读取 debugSkip；普通完成调用原有延迟动画，Debug 跳过调用立即完成路径。

不直接设置 showBeginnerExpeditionCompletionDialog，因为这会绕过 HomeView 的状态清理。也不进入 Action 模块伪造计时完成，以免产生经验和统计副作用。

## 5. UI

按钮放在新手远征页底部现有按钮组内，位于“我已想好目标，生成专属路线”下方：

- 文案：测试：跳过专注
- 样式：小型半透明胶囊／文字按钮，视觉层级低于正式 CTA
- 可访问标签：测试：跳过专注并完成新手远征
- 编译条件：整个按钮放在 #if DEBUG / #endif 中

当奖励动画已经触发或完成弹窗已显示时，按钮禁用，避免重复通知。

## 6. 状态流

    点击 Debug 测试按钮
    → guard 尚未开始奖励流程
    → 发送既有完成通知，object 含 debugSkip=true
    → HomeView 使用既有监听清理专注呈现状态
    → StarterGuidePage 使用既有监听识别 Debug 标记
    → 立即触发撒花、晶石收集状态和完成弹窗
    → 用户从完成弹窗继续原有后续流程

真实专注完成发送的通知不含 debugSkip，继续使用当前的延迟动画与弹窗时间，不发生行为回归。

## 7. 实现边界

StarterGuidePage 增加两个小型入口：

    private func skipBeginnerFocusForTesting()
    private func triggerBeginnerExpeditionRewardCelebration(showDialogImmediately: Bool)

skipBeginnerFocusForTesting 仅负责 guard 和发送已有通知。triggerBeginnerExpeditionRewardCelebration 保持现有奖励状态重置；showDialogImmediately=true 时同步显示撒花、晶石领取和完成弹窗，false 时保留现有 DispatchQueue 延迟。

HomeView 不新增方法，仅继续监听相同通知。ActionPageLayout 不修改。

## 8. 测试

先写失败测试，再实现：

- StarterGuidePage 源码存在 Debug 条件编译按钮和指定文案。
- 按钮调用 skipBeginnerFocusForTesting。
- 测试入口发送 starterGuideBeginnerExpeditionRewardRequested。
- 通知携带 debugSkip=true。
- StarterGuidePage 监听读取 debugSkip 并传给 showDialogImmediately。
- Debug 跳过立即设置完成弹窗和奖励视觉状态。
- 测试入口不包含专注时长、XP、任务完成或 Action 状态写入。
- 现有新手引导合同测试全部通过。
- iOS Simulator Debug 构建通过。

## 9. 验收标准

1. Debug 构建的新手远征页可见“测试：跳过专注”。
2. 点击后不进入专注页，立即显示“新手远征完成”奖励弹窗。
3. HomeView 不保留进行中的新手专注状态。
4. 重复点击不会重复触发奖励流程。
5. 正常“开始第一局”流程与真实专注完成动画保持不变。
6. Release 编译不包含测试按钮。
7. 不产生正式专注、经验或任务结算数据。

