# 远征首页 Debug 成长按钮设计

## 目标

在行动远征首页右上角段位徽章下方增加「升级」和「晋升段位」两个测试按钮。按钮仅在 Debug 构建中显示，用于快速验证等级和小段位的成长交互。

## 交互

- 「升级」：调用现有 `oneTapLevelUpForPreview()`，等级增加 1，XP 归零，并继续走现有升级庆祝与奖励闭环。
- 「晋升段位」：调用现有 `oneTapPromoteSubTierForPreview()`，只晋升 1 个小段位，例如青铜 III 到青铜 II。
- 当前位于大段位晋级关口或已达最高段位时，沿用现有方法的保护逻辑，不强制跨大段。

## 架构与状态流

1. `ActionExpeditionHomeReplica` 新增 `onLevelUpForDebug` 和 `onPromoteSubTierForDebug` 两个意图回调。
2. 段位芯片与 Debug 按钮放入右上角纵向容器，不改变段位芯片原有点击详情行为。
3. Debug 按钮视图和预览参数用 `#if DEBUG` 限定，Release 构建不呈现测试入口。
4. `ActionPageLayout.expeditionHomeReplicaMount` 把两个回调分别接入现有的一键升级和小段位晋升方法。
5. 唯一状态源仍为 `GameState`，不新建成长状态或持久化路径。

## 视觉与可访问性

- 两个紧凑胶囊按钮纵向排列在段位芯片下方，分别使用绿色和紫色识别。
- 使用现有 `AEHRPressStyle` 提供按压反馈。
- 可访问性标签分别为「测试：升级 1 级」和「测试：晋升 1 个小段位」。

## 范围边界

- 不新增或修改等级、XP、段位、竞技分和晋升规则。
- 不修改 M1–M6 Frozen Engine。
- 不在 Release 构建中暴露快捷成长能力。
- 不增加清零、跨大段、跳级或填满竞技分等其他调试功能。

## 测试与验收

1. 先新增失败源码契约测试，要求两个回调、Debug 条件和两个按钮存在。
2. 新增失败测试，要求两个回调分别接入 `oneTapLevelUpForPreview()` 和 `oneTapPromoteSubTierForPreview()`。
3. 实现最小变更后，运行定向测试、相邻远征首页回归和 iOS Simulator Debug 编译。
4. 验收标准：Debug 首页可见两个按钮；升级触发现有升级闭环；晋升段位只前进 1 个小段；Release 不显示按钮；原有段位详情入口保持可用。
