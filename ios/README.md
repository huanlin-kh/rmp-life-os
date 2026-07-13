# Capacitor iOS（my-life-os）

## 必须用 Workspace 打开

`import Capacitor` 依赖 CocoaPods。请 **始终** 打开：

```
ios/App/App.xcworkspace
```

不要打开 `App.xcodeproj`，否则会出现 `Unable to find module dependency: 'Capacitor'`。

快捷方式：

```bash
./scripts/open-ios-xcode.sh
```

## 首次 / 克隆后

```bash
npm install
npm run build          # 生成 out/（capacitor webDir）
./scripts/ios-pod-install.sh
```

然后在 Xcode 中：**Product → Build**（⌘B）一次，索引错误会消失。

## 同步 Web 资源

```bash
npx cap sync ios
```
