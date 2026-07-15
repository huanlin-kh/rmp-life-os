# Personal Team 真机调试设计

## 目标

在不改动正式 `mylifeos` 与 `DeepFocusMonitor` 签名能力的前提下，提供一个可使用免费 Personal Team 安装到真机的调试入口。

## 已确认范围

- 新增独立 `mylifeosPersonal` App Target 和共享 Scheme。
- 复用现有 SwiftUI 源码、资源和普通业务功能。
- 不依赖、不构建、不嵌入 `DeepFocusMonitor.appex`。
- 不声明 `Family Controls` 和 `App Groups` entitlements。
- 使用免费个人团队 `UNN3YH7GFV` 自动签名。
- 使用独立 Bundle ID `com.hl.mylifeos.personal`，避免与正式安装冲突。
- 深度专注、应用限制和后台监控在该 Target 中不可用；本次不删除业务源码。

## 方案选择

### 采用：独立 Personal Target

新 Target 只共享 App 源码根目录，不复用正式 Target 的扩展依赖和 Embed App Extensions Build Phase。这使免费签名与正式能力物理隔离。

### 未采用：修改现有 Debug

会破坏正式 Target 的 Family Controls 真机联调入口，且容易误提交能力删除。

### 未采用：同 Target 条件复制扩展

Xcode 的 Embed App Extensions 阶段不适合仅依赖普通编译条件做安全切换，签名结果难以保证。

## 验收标准

1. `mylifeos Personal` Scheme 的 target 依赖图只包含 `mylifeosPersonal`。
2. Personal 产物的签名 entitlements 不包含 `com.apple.developer.family-controls` 和 `com.apple.security.application-groups`。
3. Personal App 包内不存在 `PlugIns/DeepFocusMonitor.appex`。
4. 在“黄琳的 iPhone”上完成 Debug build、install 和 launch。
5. 原 `mylifeos` Target 仍保留原 entitlements、扩展依赖和嵌入阶段。

## 验证策略

- 先增加一个项目结构回归检查，并确认它在 Target 存在前失败。
- 完成最小 Xcode 项目和 Scheme 修改后，让检查通过。
- 执行无签名 iOS Debug Build，排除编译回归。
- 执行 Personal Team 真机构建、安装与启动，并检查最终 App 包与签名权限。

## 不在本次范围

- 申请或配置付费 Apple Developer Program。
- 修改 `DeepFocusMonitor` 或深度专注业务实现。
- 修改 M1–M6 Frozen RMP 模块。
