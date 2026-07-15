# 年度多条经历与重要小事同步设计

## 背景

当前每个年份只用 `quote`、`story`、`thoughts` 保存一条经历，编辑页无法在同一年内追加多条经历。`importantStories` 虽然已是数组，但编辑页没有新增和删除入口。年度故事页的“重要小事”仍读取 `importantMoments`，没有与结构化小事同步。

## 目标

- 一个年份可保存多条结构化经历。
- 编辑页可在当前模块内新增、删除经历和重要小事。
- 年度故事页直接读取同一份经历列表和重要小事列表。
- 旧版本已保存的单条经历自动迁移，不丢失用户数据。

## 数据模型

新增结构：

```swift
struct LifeExperienceContent: Codable, Equatable, Identifiable {
    var id: String
    var event: String
    var environment: String
    var feelings: String
}
```

`LifeExperienceRecord` 新增：

```swift
var experiences: [LifeExperienceContent]
```

`experiences` 是新编辑页和年度故事页的权威数据。旧 `quote`、`story`、`thoughts` 字段保留用于 JSON 向后兼容，不再作为新页面的读取入口。

## 迁移与持久化

- 解码旧 JSON 时，如果没有 `experiences`，使用 `quote`、`story`、`thoughts` 生成第一条经历。
- Repository 检测到缺失 `experiences` 后回写新 JSON，使迁移完成闭环。
- 编辑中的所有变更仅存在于 draft；点击“保存”时仍只通过 `LifeExperienceStore.update()` 写入。
- Store 保存前以 `experiences.first` 同步兼容字段 `quote`、`story`、`thoughts`；列表为空时将兼容字段置空。该同步只用于保持旧版分享和阶段页消费者不失效，不形成第二个编辑入口。
- 保存时过滤“发生了什么、当时环境、我的感受”全部为空的经历卡片，以及“事件、地点、意义”全部为空的小事卡片。
- 部分填写的卡片正常保存，不丢失用户输入。
- 点击“取消”丢弃 draft，不调用 Store。
- Store 写入失败时编辑页保持打开，继续使用现有 `errorMessage` 错误通道。

## 编辑页交互

### 经历内容

- 标题右侧增加蓝色“＋ 添加经历”按钮。
- 点击后在模块底部插入空白卡片，按当前顺序编号为“经历 1”、“经历 2”。
- 每张卡片包含“发生了什么、当时环境、我的感受”。
- 卡片右上角提供红色删除按钮，删除前弹出确认。
- 新增后将新卡片滚动到可见区域。

### 重要小事

- 标题右侧增加橙色“＋ 添加小事”按钮。
- 点击后在模块底部插入空白卡片。
- 卡片包含“事件、地点、意义”，并按顺序标记“事件 1”、“事件 2”。
- 每张卡片可确认后删除。

## 年度故事页（第四页）

- “那一年发生了什么”从 `experiences` 读取，按保存顺序显示独立卡片。
- 每张经历卡片完整显示“发生了什么、当时环境、我的感受”。
- “重要小事”改为从 `importantStories` 读取，显示事件、地点和意义，不再用 `importantMoments` 冒充。
- “我的关键词”继续从 `keywords` 读取。
- `importantMoments` 仍作为“年度故事 / 这一年发生”数据保存，但不在第四页的“重要小事”中显示。
- 列表为空时显示简洁空状态，不伪造默认内容。

## 范围边界

- 不建立远程后端或同步服务；继续使用 Closed Beta 本地 JSON Repository。
- 不修改 RMP M1–M6 Frozen 模块。
- 不增加经历排序、拖拽、搜索或跨年关联功能。
- 不改变年度故事页其他模块的视觉方向。

## 验证

- 模型测试：旧单条经历解码为一元素 `experiences`。
- 持久化测试：新增、删除多条经历和重要小事后，重建 Repository 仍可读取。
- 交互结构测试：新增按钮、数组绑定、删除确认和空卡片过滤存在。
- 同步测试：年度故事页仅从 `experiences` 和 `importantStories` 渲染对应模块。
- 保存边界测试：取消不写入，保存失败不关闭编辑页。
- 运行适用的 Vitest、Swift 持久化测试和 iOS Debug Build。
