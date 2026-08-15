//
//  CognitiveCardDetailView.swift
//  mylifeos
//
//  认知库 · 卡牌详情：大卡纸架构 + 「一键装配」到行动任务。
//

import SwiftUI
import UIKit

struct CognitiveCardDetailView: View {
    let scale: CGFloat
    @Environment(\.applicationIntent) private var applicationIntent
    @ObservedObject var cognition: ApplicationCognitionIntentBoundary
    let card: InsightLibraryCardDTO
    let detail: InsightLibraryDetailContext
    let onClose: () -> Void

    @StateObject private var taskViewModel = TaskViewModel()
    @State private var showAssemblySheet = false
    @State private var showAssemblySuccess = false

    /// 运行时从主数据源读取最新烦恼名称与 SOP 步骤，避免详情页快照变成“死信息”。
    private var liveMonster: InsightTamingMonster? {
        cognition.tamingMonsters.first(where: { $0.id == card.id })
    }

    private var liveAttachSteps: [String] {
        let fromMonster = (liveMonster?.sopSteps ?? [])
            .map { $0.content.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if !fromMonster.isEmpty { return fromMonster }
        return detail.sopSteps
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private var cardNameForAssembly: String {
        // 装配名称统一用烦恼名称（detail.headline 已是烦恼名）
        let name = detail.headline.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "认知卡牌" : name
    }

    private var shareExportText: String {
        """
        【\(detail.headline)】
        \(detail.sourceSubtitle)

        ← 旧信念
        \(detail.oldBelief)

        新视角 →
        \(detail.newPerspective)

        核心洞察
        \(detail.coreInsight)

        关联 SOP
        \(detail.sopSteps.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n"))
        """
    }

    var body: some View {
        ZStack(alignment: .top) {
            Image("img_bg_main")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
            VStack(spacing: 0) {
                topChrome
                decorativePageTitleRow
                    .padding(.top, 2 * scale)
                    .padding(.bottom, 8 * scale)
                ScrollView(.vertical, showsIndicators: false) {
                    mainPaperStack
                        .padding(.horizontal, 16 * scale)
                        .padding(.bottom, 10 * scale)
                }
                .scrollContentBackground(.hidden)
                .background(Color.clear)
                attachToTaskCapsule
                    .padding(.horizontal, 22 * scale)
                    .padding(.top, 6 * scale)
                    .padding(.bottom, max(16 * scale, AppSafeAreaInset.keyWindowBottom() + 8 * scale))
                    .background(Color.clear)
            }
            .background(Color.clear)
            .padding(.top, AppSafeAreaInset.keyWindowTop() + 4 * scale)

            if showAssemblySuccess {
                VStack {
                    Spacer()
                    Text("已成功装配到所选任务")
                        .gameFont(.rowTitle, scale: scale)
                        .foregroundStyle(Color(red: 0.22, green: 0.38, blue: 0.18))
                        .padding(.horizontal, 22 * scale)
                        .padding(.vertical, 12 * scale)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color(red: 0.94, green: 0.99, blue: 0.90))
                                .shadow(color: .black.opacity(0.12), radius: 10, x: 0, y: 4)
                        )
                        .padding(.bottom, max(96 * scale, AppSafeAreaInset.keyWindowBottom() + 56 * scale))
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .background(Color.clear)
        .preferredColorScheme(.light)
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: showAssemblySuccess)
        .onAppear { taskViewModel.reloadFromStore() }
        .sheet(isPresented: $showAssemblySheet) {
            AssemblySheet(
                taskViewModel: taskViewModel,
                cardDisplayName: cardNameForAssembly,
                stepLines: liveAttachSteps,
                scale: scale,
                onCancel: { showAssemblySheet = false },
                onConfirmSuccess: {
                    withAnimation { showAssemblySuccess = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.1) {
                        withAnimation { showAssemblySuccess = false }
                    }
                }
            )
        }
    }

    private var topChrome: some View {
        HStack(spacing: 0) {
            chromeCircle(icon: "chevron.left") {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                onClose()
            }
            Spacer(minLength: 0)
            HStack(spacing: 12 * scale) {
                chromeCircle(icon: "arrow.triangle.2.circlepath") {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    cognition.reloadTamingMonstersFromStorage()
                }
                chromeShareCircle
            }
        }
        .padding(.horizontal, 12 * scale)
    }

    private var chromeShareCircle: some View {
        ShareLink(item: shareExportText) {
            Image(systemName: "square.and.arrow.up")
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(Color(red: 0.29, green: 0.56, blue: 0.92))
                .frame(width: 42 * scale, height: 42 * scale)
                .background(Circle().fill(Color.white.opacity(0.96)))
                .shadow(color: .black.opacity(0.10), radius: 7, x: 0, y: 3)
        }
        .simultaneousGesture(TapGesture().onEnded { UIImpactFeedbackGenerator(style: .light).impactOccurred() })
    }

    private func chromeCircle(icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .gameFont(.rowTitle, scale: scale)
                .foregroundStyle(Color(red: 0.29, green: 0.56, blue: 0.92))
                .frame(width: 42 * scale, height: 42 * scale)
                .background(Circle().fill(Color.white.opacity(0.96)))
                .shadow(color: .black.opacity(0.10), radius: 7, x: 0, y: 3)
        }
        .buttonStyle(.plain)
    }

    /// 文稿标题行：彩绘书图标 + 「认知库 · 卡牌详情」
    private var decorativePageTitleRow: some View {
        HStack(alignment: .center, spacing: 10 * scale) {
            ZStack {
                Image(systemName: "book.closed.fill")
                    .gameFont(.heroLarge, scale: scale)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                Color(red: 0.22, green: 0.52, blue: 0.92),
                                Color(red: 0.36, green: 0.72, blue: 0.95),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: "leaf.fill")
                    .gameFont(.bodyBold, scale: scale)
                    .foregroundStyle(Color(red: 0.35, green: 0.78, blue: 0.42))
                    .offset(x: 10 * scale, y: 8 * scale)
            }
            Text("认知库 · 卡牌详情")
                .gameFont(.statValue, scale: scale)
                .foregroundStyle(Color(red: 0.14, green: 0.32, blue: 0.62))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16 * scale)
    }

    /// 居中白卡 + 四层分区 + 分割线
    private var mainPaperStack: some View {
        VStack(alignment: .leading, spacing: 0) {
            headlineAndSourceSection
            detailHairlineDivider()
                .padding(.vertical, 16 * scale)
            beliefTransformRow
            detailHairlineDivider()
                .padding(.vertical, 16 * scale)
            coreInsightSection
            detailHairlineDivider()
                .padding(.vertical, 16 * scale)
            linkedSOPSection
        }
        .padding(20 * scale)
        .background(
            RoundedRectangle(cornerRadius: 26 * scale, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.12), radius: 22 * scale, x: 0, y: 10 * scale)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26 * scale, style: .continuous)
                .stroke(Color.white.opacity(0.75), lineWidth: 1.2)
        )
    }

    private var headlineAndSourceSection: some View {
        HStack(alignment: .top, spacing: 14 * scale) {
            Image(systemName: "lightbulb.fill")
                .gameFont(.heroLarge, scale: scale)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(red: 1, green: 0.93, blue: 0.45), Color(red: 1, green: 0.78, blue: 0.18)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: Color.orange.opacity(0.35), radius: 4, x: 0, y: 2)
            VStack(alignment: .leading, spacing: 8 * scale) {
                Text(detail.headline)
                    .font(.system(size: 19 * scale, weight: .heavy))
                    .foregroundStyle(Color(red: 0.20, green: 0.22, blue: 0.26))
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail.sourceSubtitle)
                    .gameFont(.body, scale: scale)
                    .foregroundStyle(Color(red: 0.52, green: 0.55, blue: 0.58))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func detailHairlineDivider() -> some View {
        Rectangle()
            .fill(Color.black.opacity(0.07))
            .frame(height: 1 / max(scale, 0.001))
            .padding(.leading, -2)
    }

    private var beliefTransformRow: some View {
        HStack(alignment: .center, spacing: 8 * scale) {
            beliefPill(headerTitle: "← 旧信念", body: detail.oldBelief, colors: [
                Color(red: 0.86, green: 0.94, blue: 1.0),
                Color(red: 0.78, green: 0.90, blue: 0.99),
            ])
            .frame(maxWidth: .infinity, alignment: .leading)
            TransformChevronColumn(scale: scale)
                .fixedSize()
            beliefPill(headerTitle: "新视角 →", body: detail.newPerspective, colors: [
                Color(red: 0.88, green: 0.98, blue: 0.91),
                Color(red: 0.80, green: 0.95, blue: 0.86),
            ])
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func beliefPill(headerTitle: String, body: String, colors: [Color]) -> some View {
        VStack(alignment: .leading, spacing: 10 * scale) {
            HStack(spacing: 5 * scale) {
                Image(systemName: "leaf.fill")
                    .gameFont(.caption, scale: scale)
                    .foregroundStyle(Color(red: 0.42, green: 0.72, blue: 0.38))
                Text(headerTitle)
                    .gameFont(.captionHeavy, scale: scale)
                    .foregroundStyle(Color(red: 0.22, green: 0.45, blue: 0.68))
            }
            Text(body)
                .gameFont(.chip, scale: scale)
                .foregroundStyle(Color(red: 0.28, green: 0.30, blue: 0.34))
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(3 * scale)
        }
        .padding(14 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(
                    LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .stroke(Color.white.opacity(0.65), lineWidth: 1)
        )
    }

    private var coreInsightSection: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.97, green: 0.99, blue: 0.96),
                            Color(red: 0.88, green: 0.95, blue: 0.88).opacity(0.55),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            HStack(spacing: 0) {
                Spacer()
                Ellipse()
                    .fill(Color(red: 0.62, green: 0.84, blue: 0.55).opacity(0.35))
                    .frame(width: 120 * scale, height: 36 * scale)
                    .offset(x: 20 * scale, y: 52 * scale)
                Ellipse()
                    .fill(Color(red: 0.55, green: 0.78, blue: 0.50).opacity(0.28))
                    .frame(width: 90 * scale, height: 28 * scale)
                    .offset(x: 10 * scale, y: 58 * scale)
            }
            VStack(alignment: .leading, spacing: 10 * scale) {
                HStack(spacing: 8 * scale) {
                    Image(systemName: "brain.head.profile")
                        .gameFont(.section, scale: scale)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color(red: 1, green: 0.55, blue: 0.65), Color(red: 0.95, green: 0.35, blue: 0.55)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Text("核心洞察")
                        .gameFont(.subtitle, scale: scale)
                        .foregroundStyle(Color(red: 0.92, green: 0.30, blue: 0.45))
                }
                Text(detail.coreInsight)
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(Color(red: 0.22, green: 0.24, blue: 0.28))
                    .lineSpacing(5 * scale)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            .padding(18 * scale)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18 * scale, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18 * scale, style: .continuous)
                .stroke(Color(red: 0.72, green: 0.86, blue: 0.72).opacity(0.5), lineWidth: 1)
        )
    }

    private var linkedSOPSection: some View {
        VStack(alignment: .leading, spacing: 14 * scale) {
            HStack(spacing: 8 * scale) {
                Image(systemName: "list.clipboard.fill")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(Color(red: 0.72, green: 0.58, blue: 0.32))
                Text("关联 SOP（可一键调用）")
                    .gameFont(.rowTitle, scale: scale)
                    .foregroundStyle(Color(red: 0.62, green: 0.48, blue: 0.22))
                Image(systemName: "sparkles")
                    .gameFont(.bodyBold, scale: scale)
                    .foregroundStyle(Color(red: 1, green: 0.85, blue: 0.35))
                    .shadow(color: .yellow.opacity(0.5), radius: 2)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(liveAttachSteps.enumerated()), id: \.offset) { idx, line in
                    if idx > 0 {
                        DottedHairlineDivider()
                            .padding(.vertical, 10 * scale)
                    }
                    HStack(alignment: .center, spacing: 12 * scale) {
                        Text("\(idx + 1)")
                            .gameFont(.captionHeavy, scale: scale)
                            .foregroundStyle(Color(red: 0.32, green: 0.40, blue: 0.30))
                            .frame(width: 28 * scale, height: 28 * scale)
                        Text(line)
                            .gameFont(.chip, scale: scale)
                            .foregroundStyle(Color(red: 0.24, green: 0.26, blue: 0.30))
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Image(systemName: "sparkle")
                            .gameFont(.bodyBold, scale: scale)
                            .foregroundStyle(Color(red: 0.55, green: 0.88, blue: 0.55))
                    }
                    .padding(.vertical, 2 * scale)
                }
            }
        }
    }

    private struct DottedHairlineDivider: View {
        var body: some View {
            Rectangle()
                .fill(Color(red: 0.88, green: 0.90, blue: 0.88))
                .frame(height: 1)
                .opacity(0.65)
                .overlay(
                    GeometryReader { g in
                        Path { path in
                            let w = g.size.width
                            var x: CGFloat = 0
                            while x < w {
                                path.move(to: CGPoint(x: x, y: 0))
                                path.addLine(to: CGPoint(x: min(x + 4, w), y: 0))
                                x += 8
                            }
                        }
                        .stroke(Color(red: 0.82, green: 0.84, blue: 0.82).opacity(0.9), lineWidth: 1)
                    }
                )
        }
    }

    private struct TransformChevronColumn: View {
        let scale: CGFloat
        var body: some View {
            VStack(spacing: 2 * scale) {
                Image(systemName: "chevron.right")
                Image(systemName: "chevron.right")
                Image(systemName: "chevron.right")
            }
            .gameFont(.chip, scale: scale)
            .foregroundStyle(Color(red: 1, green: 0.78, blue: 0.12))
            .padding(.vertical, 40 * scale)
        }
    }

    private var attachToTaskCapsule: some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            taskViewModel.reloadFromStore()
            showAssemblySheet = true
        } label: {
            HStack(spacing: 10 * scale) {
                Image(systemName: "square.stack.3d.forward.dottedline.fill")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(.white)
                Text("装配到当前任务")
                    .gameFont(.section, scale: scale)
                    .foregroundStyle(.white)
                Image(systemName: "sparkles")
                    .gameFont(.bodyBold, scale: scale)
                    .foregroundStyle(Color.white.opacity(0.92))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15 * scale)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.96, green: 0.68, blue: 0.06),
                                Color(red: 0.98, green: 0.84, blue: 0.28),
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.55), lineWidth: 1.2)
            )
            .shadow(color: Color(red: 0.75, green: 0.45, blue: 0.06).opacity(0.42), radius: 14 * scale, x: 0, y: 8 * scale)
        }
        .buttonStyle(.plain)
        .opacity(liveAttachSteps.isEmpty ? 0.45 : 1)
        .disabled(liveAttachSteps.isEmpty)
    }
}
