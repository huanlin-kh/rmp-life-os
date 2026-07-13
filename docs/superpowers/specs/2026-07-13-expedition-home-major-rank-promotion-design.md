# 远征首页 Debug 大段位晋升设计

## 背景

远征首页紫色「晋升段位」调试按钮当前调用 `oneTapPromoteSubTierForPreview()`，因此从初始状态只会展示「青铜 III → 青铜 II」。按钮文案表达的是段位晋升，用户期望它用于验证下一个大段位，例如「青铜 → 白银」。

## 目标

将远征首页「晋升段位」Debug 按钮改为晋升到下一个大段位：

- 青铜任意小段 → 白银 III。
- 白银任意小段 → 黄金 III，依此类推。
- 晋升结果页的旧/新徽章、名称和奖励全部来自同一次大段位晋升快照。
- 关闭结果页后，首页徽章和名称立即显示新大段位。

## 状态与交互

1. `ActionExpeditionHomeReplica` 将调试回调的语义改为「晋升下一大段」，按钮可见文案仍为「晋升段位」。
2. `ActionPageLayout.expeditionHomeReplicaMount` 把该回调接入现有 `oneTapPromoteMajorRankForPreview()` 唯一入口。
3. 该入口从 `gameState.rankIndex` 读取当前段位，计算下一大段的起始索引，先冻结晋升快照并写入新 `rankIndex`，再打开现有晋升结果页。
4. 已达王者时保持现有保护：不修改状态，不展示伪晋升结果。
5. 小段晋升方法可供其他调试场景继续使用，不删除、不改动正式晋升规则。

## 范围

- 仅修改 Debug 首页按钮的意图回调、接线、可访问性文案和相关测试。
- 不修改 M1–M6 Engine、段位阈值、奖励公式或持久化结构。
- 不在 Release 构建中暴露调试入口。
- 不增加第二个段位调试按钮。

## 测试与验收

1. 先修改源码契约测试，使其因首页仍接入小段晋升而失败。
2. 验证首页回调调用 `oneTapPromoteMajorRankForPreview()`，不调用 `oneTapPromoteSubTierForPreview()`。
3. 验证从青铜任意小段触发时，目标索引为白银 III，结果页显示青铜徽章与白银徽章。
4. 验证关闭结果页后，首页徽章和名称与新 `rankIndex` 一致。
5. 运行相关 Vitest、Swift 段位边界测试和 iOS Simulator Debug 编译。
