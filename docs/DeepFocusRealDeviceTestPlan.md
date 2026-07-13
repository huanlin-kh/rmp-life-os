# Deep Focus 真机测试流程

## 1. Apple Developer 准备

1. 在 Apple Developer 的 Identifiers 中为以下两个 Bundle ID 开启 Family Controls：
   - `com.hl.mylifeos.dev`
   - `com.hl.mylifeos.dev.DeepFocusMonitor`
2. 为主 App 和 Extension 申请并确认 **Family Controls Distribution** entitlement。开发签名能安装不代表 Distribution 已获批。
3. 创建 App Group `group.com.hl.mylifeos.deepfocus`，并同时关联两个 Bundle ID。
4. 重新生成 Development/Distribution provisioning profiles。
5. 在 Xcode Signing & Capabilities 中确认主 App 与 `DeepFocusMonitor` 的 Team、Family Controls、App Groups 一致。

## 2. 测试环境

- 使用受支持的 iPhone 或 iPad 真机；不要以模拟器结果判断 Screen Time 是否有效。
- 登录正常 Apple ID，并确保系统“屏幕使用时间”可用。
- Debug 安装前删除旧 App，首次授权用例必须从干净状态开始。
- 准备至少两个可被选择器展示的第三方 App。

## 3. 首次授权与选择

1. 从行动主页点击“开始这一局”。
2. 验证启动页从 5、4、3、2、1 倒计时，并显示任务及 15 分钟。
3. 在授权说明页点“继续授权”。
4. 允许授权，确认进入 Apple 官方 App 选择器。
5. 选择至少一个 App 或类别，保存后验证进入“确认进入深渊”。
6. 强制退出并重新打开 RMP，再次进入时确认选择仍存在且不会读取或显示 bundle ID。

## 4. 权限失败

### 拒绝授权

1. 删除并重装 App，进入深渊流程后拒绝授权。
2. 验证页面保留在授权说明，显示友好错误，并提供“返回普通模式”。
3. 验证没有创建 `DeepFocusSession`、没有出现假倒计时、没有屏蔽任何 App。

### 中途撤销

1. 启动一局后到系统设置撤销 RMP 的屏幕使用时间权限。
2. 返回 RMP，验证限制被清理、本局保存为未完成，并显示权限已关闭提示。

## 5. 限制与到期解禁

1. 确认进入深渊后，立即打开已选择 App；应显示系统 shield。
2. 打开未选择 App；它不应被 RMP 限制。
3. 将 RMP 置于后台，保持到计划结束。
4. 到期后使用设备触发 DeviceActivity 生命周期，验证 `DeepFocusMonitor` 执行到期解禁。
5. 返回 RMP，验证剩余时间归零并进入结算页。
6. 杀掉 RMP 后重复一局，验证 Extension 仍能清理 named store；再次打开 RMP 时前台 reconciliation 不留下过期 shield。

> Apple 说明 `intervalDidEnd` 在设备随后被使用时调用，并不承诺在锁屏且完全未使用设备时精确到秒执行。测试报告应记录实际回调/解禁时间，不能写成“系统保证整点触发”。

## 6. 会话与结算

1. 验证进行中页面全屏、无底栏和其他功能入口，显示任务与 `MM:SS`。
2. 切后台一次再返回，结算战报的中断次数应加 1。
3. 到期结算显示：行动晶石 +30、世界推进 +1、经验值 +50。
4. 检查本地 `DeepFocusSession`：`id/startTime/endTime/duration/blockedApps/completed/interruptCount` 均存在。
5. `blockedApps` 只能保存匿名选择数量，不能保存应用名称、bundle ID 或从 token 反推身份。

## 7. 时长矩阵

分别验证 15、30、60 分钟：

- DeviceActivity schedule 的结束时间正确。
- shield 在会话中存在、到期后清除。
- session 的 `duration` 与所选时长一致。
- 主 App 被挂起、被杀、设备锁屏后恢复时状态能够闭环。

## 8. 发布前验收

- 在 Release + Distribution profile 下 Archive 成功。
- 主 App 与 Extension 的签名 entitlement 都包含 Family Controls 和同一个 App Group。
- App Store Connect/TestFlight 构建未报告 entitlement 不匹配。
- 隐私文案明确说明 Apple 系统选择器使用匿名 token；不宣称锁死手机。
