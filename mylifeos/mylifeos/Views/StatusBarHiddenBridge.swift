//
//  StatusBarHiddenBridge.swift
//  mylifeos
//
//  通过子 UIViewController 的 prefersStatusBarHidden 向系统声明状态栏显隐（联盟页全屏插画时隐藏时间栏）。
//

import SwiftUI
import UIKit

struct StatusBarHiddenBridge: UIViewControllerRepresentable {
    var hidden: Bool

    func makeUIViewController(context: Context) -> StatusBarForwardingController {
        StatusBarForwardingController(hidden: hidden)
    }

    func updateUIViewController(_ vc: StatusBarForwardingController, context: Context) {
        guard vc.hidden != hidden else { return }
        vc.hidden = hidden
        vc.setNeedsStatusBarAppearanceUpdate()
        vc.parent?.setNeedsStatusBarAppearanceUpdate()
    }

    final class StatusBarForwardingController: UIViewController {
        var hidden: Bool

        init(hidden: Bool) {
            self.hidden = hidden
            super.init(nibName: nil, bundle: nil)
            view.isUserInteractionEnabled = false
            view.backgroundColor = .clear
        }

        required init?(coder: NSCoder) { nil }

        override var prefersStatusBarHidden: Bool { hidden }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            parent?.setNeedsStatusBarAppearanceUpdate()
        }
    }
}
