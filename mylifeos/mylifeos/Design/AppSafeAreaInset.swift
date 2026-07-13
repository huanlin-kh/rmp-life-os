//
//  AppSafeAreaInset.swift
//  mylifeos
//
//  全屏 `ignoresSafeArea` 时从 keyWindow 读取安全边距。
//

import UIKit

enum AppSafeAreaInset {
    private static func firstWindowInsets() -> UIEdgeInsets? {
        for scene in UIApplication.shared.connectedScenes {
            guard let ws = scene as? UIWindowScene else { continue }
            if let key = ws.windows.first(where: \.isKeyWindow) {
                return key.safeAreaInsets
            }
        }
        if let ws = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let first = ws.windows.first
        {
            return first.safeAreaInsets
        }
        return nil
    }

    /// 刘海 / 状态栏顶端安全区高度（点）
    static func keyWindowTop() -> CGFloat {
        if let e = firstWindowInsets() { return max(e.top, 0) }
        return 54
    }

    /// Home Indicator / 底部安全区高度（点）
    static func keyWindowBottom() -> CGFloat {
        if let e = firstWindowInsets() { return max(e.bottom, 0) }
        return 34
    }
}
