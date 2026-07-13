//
//  ButtonSFXManager.swift
//  mylifeos
//
//  全局按钮点击音效：按模块切换不同声音（蓝图 / 认知 / 行动 / 荣耀 / 联盟）。
//  通过 hook `UIControl.sendAction` 拦截点击；除输入/滑条/开关/滚轮选择器等外，其余 UIControl 默认播放（覆盖 SwiftUI Button 的非 UIButton 桥接类名）。
//

import UIKit
import AVFoundation
import AudioToolbox
import ObjectiveC.runtime

enum ButtonSFXModule {
    case blueprint
    case insight
    case action
    case honor
    case alliance

    var candidates: [String] {
        switch self {
        case .blueprint: return ["sfx_blueprint_tap.wav", "sfx_blueprint_tap.mp3", "sfx_blueprint_tap.m4a"]
        case .insight: return ["sfx_insight_tap.wav", "sfx_insight_tap.mp3", "sfx_insight_tap.m4a"]
        case .action: return ["sfx_action_tap.wav", "sfx_action_tap.mp3", "sfx_action_tap.m4a"]
        case .honor: return ["sfx_honor_tap.wav", "sfx_honor_tap.mp3", "sfx_honor_tap.m4a"]
        case .alliance: return ["sfx_alliance_tap.wav", "sfx_alliance_tap.mp3", "sfx_alliance_tap.m4a"]
        }
    }

    var fallbackSystemSoundID: SystemSoundID {
        switch self {
        case .blueprint: return 1104
        case .insight: return 1105
        case .action: return 1103
        case .honor: return 1110
        case .alliance: return 1106
        }
    }
}

@MainActor
final class ButtonSFXManager {
    static let shared = ButtonSFXManager()

    var currentModule: ButtonSFXModule = .blueprint

    private var installed = false
    private var players: [String: AVAudioPlayer] = [:]
    private var lastPlayTime: TimeInterval = 0
    private let minInterval: TimeInterval = 0.045

    private init() {}

    /// 在 `App` 启动或主容器出现时调用一次即可；重复调用安全。
    func installIfNeeded() {
        guard !installed else { return }
        installed = true
        UIControl.swizzleSendActionForButtonSFX()
        UIView.swizzleAddGestureRecognizerForButtonSFX()
    }

    func playForCurrentModule() {
        let now = Date().timeIntervalSince1970
        if now - lastPlayTime < minInterval { return }
        lastPlayTime = now

        if playCustom(module: currentModule) { return }
        AudioServicesPlaySystemSound(currentModule.fallbackSystemSoundID)
    }

    private func playCustom(module: ButtonSFXModule) -> Bool {
        for file in module.candidates {
            let parts = file.split(separator: ".", maxSplits: 1).map(String.init)
            guard parts.count == 2,
                  let url = Bundle.main.url(forResource: parts[0], withExtension: parts[1]) else { continue }
            if let cached = players[file] {
                cached.currentTime = 0
                cached.play()
                return true
            }
            do {
                let p = try AVAudioPlayer(contentsOf: url)
                p.volume = 0.9
                p.prepareToPlay()
                p.play()
                players[file] = p
                return true
            } catch {
                continue
            }
        }
        return false
    }
}

// MARK: - UIControl hook（主路径）

private extension UIControl {
    static func swizzleSendActionForButtonSFX() {
        let original = #selector(UIControl.sendAction(_:to:for:))
        let swizzled = #selector(UIControl.buttonSFX_sendAction(_:to:for:))
        guard
            let m1 = class_getInstanceMethod(UIControl.self, original),
            let m2 = class_getInstanceMethod(UIControl.self, swizzled)
        else { return }
        method_exchangeImplementations(m1, m2)
    }

    @objc func buttonSFX_sendAction(_ action: Selector, to target: Any?, for event: UIEvent?) {
        if Self.shouldPlayButtonSFX(for: self) {
            ButtonSFXManager.shared.playForCurrentModule()
        }
        buttonSFX_sendAction(action, to: target, for: event)
    }

    static func shouldPlayButtonSFX(for control: UIControl) -> Bool {
        guard control.isUserInteractionEnabled, !control.isHidden, control.alpha > 0.02 else { return false }
        guard control.isEnabled else { return false }

        switch control {
        case is UITextField, is UITextView, is UISlider, is UISwitch, is UIDatePicker, is UIPageControl:
            return false
        case is UIButton, is UISegmentedControl:
            return true
        default:
            break
        }

        let name = NSStringFromClass(type(of: control))
        let lower = name.lowercased()

        // 明确排除：不应有「按键」触感的控件
        if lower.contains("slider") || lower.contains("switch") { return false }
        if lower.contains("textfield") || lower.contains("textview") || lower.contains("searchfield") { return false }
        if lower.contains("datepicker") || lower.contains("pagecontrol") { return false }
        if lower.contains("refreshcontrol") { return false }
        // 滚轮 / 列表选择器：拖动时会频繁触发 sendAction
        if lower.contains("picker"), !lower.contains("button") { return false }

        // 其余 UIControl（含 SwiftUI 桥接、非 UIButton 类名）：默认轻触声，避免漏掉大量 SwiftUI Button
        return true
    }
}

// MARK: - UITapGestureRecognizer hook（补齐 SwiftUI onTapGesture 路径）

private var buttonSFXTapHookInstalledKey: UInt8 = 0

private extension UIView {
    static func swizzleAddGestureRecognizerForButtonSFX() {
        let original = #selector(UIView.addGestureRecognizer(_:))
        let swizzled = #selector(UIView.buttonSFX_addGestureRecognizer(_:))
        guard
            let m1 = class_getInstanceMethod(UIView.self, original),
            let m2 = class_getInstanceMethod(UIView.self, swizzled)
        else { return }
        method_exchangeImplementations(m1, m2)
    }

    @objc func buttonSFX_addGestureRecognizer(_ gestureRecognizer: UIGestureRecognizer) {
        buttonSFX_addGestureRecognizer(gestureRecognizer)
        Self.attachButtonSFXTargetIfNeeded(to: gestureRecognizer)
    }

    static func attachButtonSFXTargetIfNeeded(to gestureRecognizer: UIGestureRecognizer) {
        guard let tap = gestureRecognizer as? UITapGestureRecognizer else { return }
        if (objc_getAssociatedObject(tap, &buttonSFXTapHookInstalledKey) as? Bool) == true { return }
        tap.addTarget(tap, action: #selector(UITapGestureRecognizer.buttonSFX_handleTapEnded))
        objc_setAssociatedObject(tap, &buttonSFXTapHookInstalledKey, true, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
}

private extension UITapGestureRecognizer {
    @objc func buttonSFX_handleTapEnded() {
        guard state == .ended else { return }
        guard let hostView = view else { return }
        guard hostView.isUserInteractionEnabled, !hostView.isHidden, hostView.alpha > 0.02 else { return }
        // UIControl 点击已在 sendAction 路径处理，避免双响。
        guard !(hostView is UIControl) else { return }
        ButtonSFXManager.shared.playForCurrentModule()
    }
}
