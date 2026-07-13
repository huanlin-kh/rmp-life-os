//
//  ProMembershipStore.swift
//  mylifeos
//
//  Pro 会员状态（待接入 StoreKit 前用 UserDefaults 占位）。
//

import Foundation
import SwiftUI

enum ProMembershipStore {
    static let activeStorageKey = "pro_membership_active_v1"
    private static let activeKey = activeStorageKey

    /// 免费版蓝图领地槽位上限
    static let freeBlueprintTerritoryLimit = 4
    /// Pro 版蓝图领地槽位上限
    static let proBlueprintTerritoryLimit = 8

    /// 蓝图页全部 8 个领地槽（前两页各 4 块）
    static let allBlueprintTerritorySources: [TaskItemSource] = [
        .expedition, .cognitionBreakdown, .taskBreakdown, .reframe,
        .expeditionP2, .cognitionBreakdownP2, .taskBreakdownP2, .reframeP2,
    ]

    static var isPro: Bool {
        UserDefaults.standard.bool(forKey: activeKey)
    }

    static var maxBlueprintTerritories: Int {
        isPro ? proBlueprintTerritoryLimit : freeBlueprintTerritoryLimit
    }

    static func canCreateMoreTerritories(existingCount: Int) -> Bool {
        existingCount < maxBlueprintTerritories
    }

    static func activatePro() {
        UserDefaults.standard.set(true, forKey: activeKey)
        NotificationCenter.default.post(name: .proMembershipStatusChanged, object: nil)
    }

    static func deactivatePro() {
        UserDefaults.standard.set(false, forKey: activeKey)
        NotificationCenter.default.post(name: .proMembershipStatusChanged, object: nil)
    }

    #if DEBUG
    static func deactivateProForTesting() {
        deactivatePro()
    }
    #endif
}

extension Notification.Name {
    static let proMembershipStatusChanged = Notification.Name("pro_membership_status_changed_v1")
}

// MARK: - Pro 说明弹窗（预留 StoreKit 接入）

struct ProQuickDirectionReportUnlockSheet: View {
    let onActivate: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.42)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.98, green: 0.82, blue: 0.28),
                                    Color(red: 0.92, green: 0.58, blue: 0.12)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 56, height: 56)
                Image(systemName: "scope")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)
                }
                .padding(.top, 24)

                Text("AI 目标聚焦报告")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(Color(red: 0.10, green: 0.18, blue: 0.32))
                    .padding(.top, 16)

                Text("含聚焦目标、90 天验证标准与第一旗。开通 Pro 后可查看完整报告并生成蓝图。")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color(red: 0.38, green: 0.46, blue: 0.56))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 22)
                    .padding(.top, 10)

                Button(action: onActivate) {
                    Text("开通 Pro")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.98, green: 0.78, blue: 0.18),
                                            Color(red: 0.88, green: 0.52, blue: 0.08)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                        )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 22)
                .padding(.top, 22)

                Button(action: onDismiss) {
                    Text("暂时不用")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color(red: 0.48, green: 0.54, blue: 0.62))
                        .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
                .padding(.bottom, 8)
            }
            .frame(maxWidth: 340)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.2), radius: 32, y: 14)
            )
            .padding(.horizontal, 24)
        }
    }
}

struct ProBlueprintTerritoryUnlockSheet: View {
    let onActivate: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.42)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.98, green: 0.82, blue: 0.28),
                                    Color(red: 0.92, green: 0.58, blue: 0.12),
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 56, height: 56)
                    Image(systemName: "map.fill")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                }
                .padding(.top, 24)

                Text("解锁更多蓝图领地")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(Color(red: 0.10, green: 0.18, blue: 0.32))
                    .padding(.top, 16)

                Text("免费版最多创建 \(ProMembershipStore.freeBlueprintTerritoryLimit) 个领地。开通 Pro 后可解锁 \(ProMembershipStore.proBlueprintTerritoryLimit) 个领地，规划更多人生方向。")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color(red: 0.38, green: 0.46, blue: 0.56))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 22)
                    .padding(.top, 10)

                Button(action: onActivate) {
                    Text("开通 Pro")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.98, green: 0.78, blue: 0.18),
                                            Color(red: 0.88, green: 0.52, blue: 0.08),
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                        )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 22)
                .padding(.top, 22)

                Button(action: onDismiss) {
                    Text("暂时不用")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color(red: 0.48, green: 0.54, blue: 0.62))
                        .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
                .padding(.bottom, 8)
            }
            .frame(maxWidth: 340)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.2), radius: 32, y: 14)
            )
            .padding(.horizontal, 24)
        }
    }
}

struct ProResultClarificationDeepUnlockSheet: View {
    let onActivate: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.42)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.98, green: 0.82, blue: 0.28),
                                    Color(red: 0.92, green: 0.58, blue: 0.12),
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 56, height: 56)
                    Image(systemName: "sparkle.magnifyingglass")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                }
                .padding(.top, 24)

                Text("AI 结果深度分析")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(Color(red: 0.10, green: 0.18, blue: 0.32))
                    .padding(.top, 16)

                .buttonStyle(.plain)
                .padding(.bottom, 8)
            }
            .frame(maxWidth: 340)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.2), radius: 32, y: 14)
            )
            .padding(.horizontal, 24)
        }
    }
}

struct ProBlueprintDepthUnlockSheet: View {
    let onActivate: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.42)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.98, green: 0.82, blue: 0.28),
                                    Color(red: 0.92, green: 0.58, blue: 0.12),
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 56, height: 56)
                    Image(systemName: "map.fill")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                }
                .padding(.top, 24)

                Text("深度蓝图地图")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(Color(red: 0.10, green: 0.18, blue: 0.32))
                    .padding(.top, 16)

                Text("开通 Pro 后可查看完整证据阶段地图、关卡链路、风险预测、路线调整与长期复盘。")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color(red: 0.38, green: 0.46, blue: 0.56))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 22)
                    .padding(.top, 10)

                Button(action: onActivate) {
                    Text("开通 Pro")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.98, green: 0.78, blue: 0.18),
                                            Color(red: 0.88, green: 0.52, blue: 0.08),
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                        )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 22)
                .padding(.top, 22)

                Button(action: onDismiss) {
                    Text("暂时不用")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color(red: 0.48, green: 0.54, blue: 0.62))
                        .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
                .padding(.bottom, 8)
            }
            .frame(maxWidth: 340)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.2), radius: 32, y: 14)
            )
            .padding(.horizontal, 24)
        }
    }
}
