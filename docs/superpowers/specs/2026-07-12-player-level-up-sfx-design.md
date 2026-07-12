# 玩家经验等级升级音效设计

## 目标

玩家经验等级从较低等级提升到较高等级时，播放 `shenxiao1.mp3`。音效仅用于 `Lv.1 → Lv.2` 这类玩家经验等级提升，不用于段位晋升或小屋升级。

## 现有入口

`ActionPageLayout.handleLevelUp(from:to:xpGainForDisplay:)` 是玩家经验等级提升后的统一庆祝入口。正常专注计时与“一键升级 1 级”调试操作都进入该方法。“直接跳到指定等级”调试操作刻意使用静默结算，不进入该方法。

## 设计

1. 新增独立的 `PlayerLevelUpSFX` 支持类型，专门从 App Bundle 加载并播放 `shenxiao1.mp3`。
2. 支持类持有静态 `AVAudioPlayer`，保证播放期间对象不被释放。
3. `handleLevelUp` 只在 `newLevel > oldLevel` 时调用支持类。一次升级事件即使跨越多级，也只播放一次。
4. 素材缺失或播放器初始化失败时，使用系统提示音作为退化，不中断升级状态闭环。
5. 将 `shenxiao1.mp3` 包含到主 App target 资源中，同时继续将它排除在 `DeepFocusMonitor` 扩展 target 之外。

## 状态与边界

音效是升级成功事件的副作用，不修改等级、经验、奖励或庆祝页状态。播放失败不得影响升级结算。段位与小屋升级入口不得调用 `PlayerLevelUpSFX`。

## 测试与验收

先写失败测试，再做最小实现。自动化检查至少覆盖：

- `shenxiao1.mp3` 素材存在。
- 主 App target 包含该素材，`DeepFocusMonitor` target 不包含。
- `handleLevelUp` 在真实等级提升时调用一次专用音效入口。
- 段位晋升和小屋升级不调用专用音效入口。
- 项目相关测试通过，主 App target 编译成功。

## 非目标

- 不改变升级动画、庆祝页、奖励公式或等级规则。
- 不新增音量设置或静音开关。
- 不将该音效用于段位、小屋或其他系统。
