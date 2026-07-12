# 远征首页段位详情入口设计

## 目标

用户点击行动远征首页右上角的当前段位徽章后，打开已有的完整「段位详情」全屏页。页面数据必须继续以 `GameState` 为唯一状态来源，并随用户进度实时更新。

## 范围

- 将 `ActionExpeditionHomeReplica` 的段位徽章芯片设为可点击按钮。
- 通过显式的 `onOpenRankDetail` 回调把点击事件传回 `ActionPageLayout`。
- 在现有唯一页面入口中设置 `showActionRankDetailSheet = true`，复用已有 `ActionRankDetailPage` 和其 `fullScreenCover`。
- 保留已有返回、系统分享、纵向滚动、晋级条件和晋级挑战交互。

## 不在范围

- 不复制或重写 `ActionRankDetailPage`。
- 不新建段位状态、缓存或持久化逻辑。
- 不修改 `GameState` 的竞技分、活跃天数、里程碑或晋级规则。
- 不修改 M1–M6 Frozen Engine。

## 组件与数据流

1. `ActionExpeditionHomeReplica.rankBadgeChip` 接收用户点击。
2. `ActionExpeditionHomeReplica.onOpenRankDetail` 传递导航意图。
3. `ActionPageLayout.expeditionHomeReplicaMount` 关闭冲突的等级页状态，清理待处理的晋级挑战标记，然后打开已有段位详情 `fullScreenCover`。
4. `ActionRankDetailPage` 直接通过 `@EnvironmentObject` 读取同一个 `GameState`；不传递数据快照。

## 交互与可访问性

- 徽章保持现有外观、按压反馈和布局尺寸。
- 按钮的可访问性标签为「打开段位详情，当前段位：<段位名>」。
- 返回按钮关闭全屏页并回到远征首页。
- 分享按钮继续使用 `ShareLink`，分享当前实时段位和竞技分。

## 状态闭环与异常处理

- 唯一入口是 `ActionPageLayout` 已有的 `showActionRankDetailSheet`。
- 唯一数据源是已有 `GameState`。
- 详情页关闭时沿用已有的晋级引导和待挑战状态收口逻辑。
- 本改动不引入网络请求，因此无新增加载或失败状态。

## 测试与验收

1. 先新增失败测试，要求远征首页的段位芯片具有按钮语义并调用 `onOpenRankDetail`。
2. 新增失败测试，要求 `ActionPageLayout` 将该回调接入已有 `showActionRankDetailSheet`。
3. 实现最小改动后运行定向测试，再运行相关行动远征回归测试。
4. 验收标准：点击首页段位徽章能打开完整段位详情页；页面显示当前 `GameState` 数据；返回和分享可用；原有首页功能无回归。
