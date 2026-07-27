//
//  MyWorldOverviewPage.swift
//  mylifeos
//
//  「查看我的世界」进入的总览页。背景素材 d0cf，地图素材 19ed。
//

import SwiftUI

private enum MyWorldUI {
    static let refW: CGFloat = 430
    static let refH: CGFloat = 932
    static let ink = Color(red: 0.06, green: 0.14, blue: 0.31)
    static let muted = Color(red: 0.20, green: 0.27, blue: 0.40)
    static let blue = Color(red: 0.25, green: 0.55, blue: 0.94)

    /// 三张进度卡在设计稿中的纵向中心（上方信息区）
    static let progressCardCenters: [CGFloat] = [652, 738, 822]
    static let bottomNavHeight: CGFloat = 96

    static func scale(_ width: CGFloat, _ height: CGFloat) -> CGFloat {
        min(width / refW, height / refH)
    }
}

private enum MyWorldLifeTrackUI {
    static let refW: CGFloat = 853
    static let refH: CGFloat = 1844
    static let ink = Color(red: 0.05, green: 0.11, blue: 0.28)
    static let ocean = Color(red: 0.08, green: 0.45, blue: 0.78)
    static let softBlue = Color(red: 0.87, green: 0.96, blue: 1.0)
    static let cardStroke = Color(red: 0.64, green: 0.83, blue: 0.94)
    static let deepBlue = Color(red: 0.03, green: 0.23, blue: 0.50)
    static let gold = Color(red: 0.92, green: 0.58, blue: 0.12)

    static func scale(_ width: CGFloat, _ height: CGFloat) -> CGFloat {
        min(width / refW, height / refH)
    }
}

private enum MyWorldLifeSection: String, Identifiable {
    case track
    case record
    case insight
    case archive

    var id: String { rawValue }
}

#if DEBUG
private enum MyWorldLayoutDebug {
    private static var lastContainerSignature = ""
    private static var lastFrameSignatureByLabel: [String: String] = [:]

    static func logContainer(
        width: CGFloat,
        height: CGFloat,
        screenHeight: CGFloat,
        safeTop: CGFloat,
        safeBottom: CGFloat,
        scale: CGFloat,
        backgroundHeight: CGFloat,
        backgroundYOffset: CGFloat,
        canvasOriginY: CGFloat,
        canvasHeight: CGFloat
    ) {
        let signature = [
            width.debugRounded,
            height.debugRounded,
            screenHeight.debugRounded,
            safeTop.debugRounded,
            safeBottom.debugRounded,
            scale.debugRounded,
            backgroundHeight.debugRounded,
            backgroundYOffset.debugRounded,
            canvasOriginY.debugRounded,
            canvasHeight.debugRounded,
        ].joined(separator: "|")

        guard signature != lastContainerSignature else { return }
        lastContainerSignature = signature

        print("""
        [MyWorldLayoutDebug] container \
        geo=(w:\(width.debugRounded), h:\(height.debugRounded)) \
        screenH=\(screenHeight.debugRounded) \
        safeTop=\(safeTop.debugRounded) safeBottom=\(safeBottom.debugRounded) \
        scale=\(scale.debugRounded) \
        backgroundH=\(backgroundHeight.debugRounded) backgroundYOffset=\(backgroundYOffset.debugRounded) \
        canvasY=\(canvasOriginY.debugRounded) canvasH=\(canvasHeight.debugRounded)
        """)
    }

    static func logFrame(label: String, frame: CGRect) {
        let signature = "\(frame.minX.debugRounded)|\(frame.minY.debugRounded)|\(frame.width.debugRounded)|\(frame.height.debugRounded)"
        guard lastFrameSignatureByLabel[label] != signature else { return }
        lastFrameSignatureByLabel[label] = signature

        print("""
        [MyWorldLayoutDebug] frame label=\(label) \
        minX=\(frame.minX.debugRounded) minY=\(frame.minY.debugRounded) \
        maxX=\(frame.maxX.debugRounded) maxY=\(frame.maxY.debugRounded) \
        width=\(frame.width.debugRounded) height=\(frame.height.debugRounded)
        """)
    }
}

private extension CGFloat {
    var debugRounded: String {
        String(format: "%.2f", Double(self))
    }
}

private struct MyWorldDebugFrameProbe: View {
    let label: String

    var body: some View {
        GeometryReader { proxy in
            Color.clear
                .allowsHitTesting(false)
                .onAppear {
                    MyWorldLayoutDebug.logFrame(label: label, frame: proxy.frame(in: .global))
                }
                .onChange(of: proxy.frame(in: .global)) { _, newFrame in
                    MyWorldLayoutDebug.logFrame(label: label, frame: newFrame)
                }
        }
    }
}
#endif

@ViewBuilder
private func topChromeCroppedImage(_ asset: String, width: CGFloat, height: CGFloat, topCrop: CGFloat) -> some View {
    switch asset {
    case "bc16":
        Image("bc16")
            .renderingMode(.original)
            .resizable()
            .scaledToFit()
            .frame(width: width, height: height + topCrop, alignment: .top)
            .offset(y: -topCrop)
            .frame(width: width, height: height, alignment: .top)
            .clipped()
    case "698":
        Image("698")
            .renderingMode(.original)
            .resizable()
            .scaledToFill()
            .frame(width: width, height: height + topCrop, alignment: .top)
            .offset(y: -topCrop)
            .frame(width: width, height: height, alignment: .top)
            .clipped()
    case "3b0":
        Image("3b0")
            .renderingMode(.original)
            .resizable()
            .scaledToFill()
            .frame(width: width, height: height + topCrop, alignment: .top)
            .offset(y: -topCrop)
            .frame(width: width, height: height, alignment: .top)
            .clipped()
    case "39f1":
        Image("39f1")
            .renderingMode(.original)
            .resizable()
            .scaledToFill()
            .frame(width: width, height: height + topCrop, alignment: .top)
            .offset(y: -topCrop)
            .frame(width: width, height: height, alignment: .top)
            .clipped()
    case "51a":
        Image("51a")
            .renderingMode(.original)
            .resizable()
            .scaledToFill()
            .frame(width: width, height: height + topCrop, alignment: .top)
            .offset(y: -topCrop)
            .frame(width: width, height: height, alignment: .top)
            .clipped()
    default:
        Image(asset)
            .renderingMode(.original)
            .resizable()
            .scaledToFill()
            .frame(width: width, height: height + topCrop, alignment: .top)
            .offset(y: -topCrop)
            .frame(width: width, height: height, alignment: .top)
            .clipped()
    }
}

struct MyWorldOverviewPage: View {
    let onBack: () -> Void
    let onOpenSecondaryPage: (MainTab) -> Void
    let onOpenBackpack: () -> Void
    let onStartAction: () -> Void
    let onOpenShop: () -> Void
    @State private var presentedWorldLifeSection: MyWorldLifeSection?
    @State private var selectedIsland = 0
    @State private var showAppearanceSettingsSheet = false
    @State private var showAllianceComingSoon = false
    @State private var showWorldMap = false
    @AppStorage(AppAppearanceStore.modeKey) private var appearanceModeRaw = AppAppearanceMode.dark.rawValue

    private var appearanceMode: AppAppearanceMode {
        AppAppearanceMode(rawValue: appearanceModeRaw) ?? .dark
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let screenH = max(h, UIScreen.main.bounds.height)
            let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
            let safeBottom = max(geo.safeAreaInsets.bottom, AppSafeAreaInset.keyWindowBottom())
            let s = MyWorldUI.scale(w, screenH)
            let backgroundBottomBleed = safeBottom + 26 * s
            let backgroundH = screenH + safeTop + backgroundBottomBleed
            let backgroundYOffset = min(0, 46 * s - safeTop)
            let contentTopOffset = max(72 * s, safeTop + 18 * s)
            let canvasW = MyWorldUI.refW * s
            let canvasH = MyWorldUI.refH * s
            let ox = (w - canvasW) / 2
            let oy = (screenH - canvasH) / 2
            let bottomNavVisualBottomInset = 10 * s
#if DEBUG
            let _ = MyWorldLayoutDebug.logContainer(
                width: w,
                height: h,
                screenHeight: screenH,
                safeTop: safeTop,
                safeBottom: safeBottom,
                scale: s,
                backgroundHeight: backgroundH,
                backgroundYOffset: backgroundYOffset,
                canvasOriginY: oy,
                canvasHeight: canvasH
            )
#endif

            if w <= 1 || h <= 1 {
                Color.clear
                    .frame(width: max(w, 1), height: max(h, 1))
                    .allowsHitTesting(false)
            } else {
                ZStack(alignment: .topLeading) {
                ZStack(alignment: .topLeading) {
                    Image("myWorldOceanBackground")
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFill()
                        .frame(width: w, height: backgroundH)
                        .clipped()
                        .offset(y: backgroundYOffset)
                        .ignoresSafeArea()

                    worldContent(
                        scale: s,
                        contentTopOffset: contentTopOffset,
                        backgroundWidth: w,
                        backgroundHeight: backgroundH,
                        backgroundYOffset: backgroundYOffset,
                        canvasOriginX: ox,
                        canvasOriginY: oy
                    )
                        .frame(width: canvasW, height: canvasH, alignment: .topLeading)
                        .offset(x: ox, y: oy)
                }
                .frame(width: w, height: screenH)
                .overlay(alignment: .bottom) {
                    bottomNav(scale: s, onOpenBackpack: onOpenBackpack, onStartAction: onStartAction, onOpenShop: onOpenShop)
                        .padding(.bottom, bottomNavVisualBottomInset)
#if DEBUG
                        .background(MyWorldDebugFrameProbe(label: "bottomNavPinned"))
#endif
                }
            }
            .frame(width: w, height: screenH)
            .ignoresSafeArea()
            }
        }
        .fullScreenCover(item: $presentedWorldLifeSection) { section in
            MyWorldLifePortalPage(
                initialSection: section,
                onDismiss: { presentedWorldLifeSection = nil }
            )
        }
        .fullScreenCover(isPresented: $showWorldMap) {
            WorldMapReplicaPage(onDismiss: { showWorldMap = false })
        }
        .sheet(isPresented: $showAppearanceSettingsSheet) {
            appearanceSettingsSheet
        }
        .alert("联盟建设中", isPresented: $showAllianceComingSoon) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text("联盟功能正在准备中，敬请期待。")
        }
    }

    private var appearanceSettingsSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("外观")
                .font(.system(size: 24, weight: .black))
                .foregroundStyle(Color(red: 0.12, green: 0.14, blue: 0.18))

            Text("只影响行动页「我的成长」详情弹层")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color(red: 0.45, green: 0.48, blue: 0.55))

            ForEach(AppAppearanceMode.allCases, id: \.rawValue) { mode in
                Button {
                    AppAppearanceStore.setMode(mode)
                    appearanceModeRaw = mode.rawValue
                } label: {
                    HStack {
                        Text(mode.title)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Color(red: 0.12, green: 0.14, blue: 0.18))
                        Spacer(minLength: 0)
                        if appearanceMode == mode {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color(red: 0.55, green: 0.40, blue: 0.92))
                        }
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(
                                        appearanceMode == mode
                                            ? Color(red: 0.55, green: 0.40, blue: 0.92)
                                            : Color.black.opacity(0.06),
                                        lineWidth: appearanceMode == mode ? 2 : 1
                                    )
                            )
                    )
                }
                .buttonStyle(.plain)
            }

            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(red: 0.94, green: 0.96, blue: 0.98).ignoresSafeArea())
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    private func worldContent(
        scale s: CGFloat,
        contentTopOffset: CGFloat,
        backgroundWidth: CGFloat,
        backgroundHeight: CGFloat,
        backgroundYOffset: CGFloat,
        canvasOriginX: CGFloat,
        canvasOriginY: CGFloat
    ) -> some View {
        ZStack(alignment: .topLeading) {
            Group {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 24 * s, weight: .black))
                        .foregroundStyle(MyWorldUI.ink)
                        .frame(width: 32 * s, height: 32 * s)
                        .background(Circle().fill(Color.white.opacity(0.96)))
                        .shadow(color: Color.black.opacity(0.08), radius: 7 * s, y: 3 * s)
                }
                .buttonStyle(.plain)
                .position(x: 36 * s, y: 72 * s)

                HStack(spacing: 7 * s) {
                    HStack(spacing: 7 * s) {
                        coinIcon(scale: s)
                        Text("1280")
                            .font(.system(size: 14 * s, weight: .black))
                            .foregroundStyle(MyWorldUI.ink)
                    }
                    .padding(.horizontal, 10 * s)
                    .frame(height: 32 * s)
                    .background(Capsule().fill(Color.white.opacity(0.96)))
                    .shadow(color: Color.black.opacity(0.07), radius: 7 * s, y: 3 * s)

                    Button(action: { showAppearanceSettingsSheet = true }) {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 18 * s, weight: .bold))
                            .foregroundStyle(MyWorldUI.blue)
                            .frame(width: 32 * s, height: 32 * s)
                            .background(Circle().fill(Color.white.opacity(0.96)))
                            .shadow(color: Color.black.opacity(0.07), radius: 7 * s, y: 3 * s)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("外观设置")
                }
                .position(x: 355 * s, y: 72 * s)

                VStack(spacing: 2 * s) {
                    Text("我的世界 🌴")
                        .font(.system(size: 26 * s, weight: .black))
                        .foregroundStyle(MyWorldUI.ink)
                }
                .frame(width: 210 * s)
                .position(x: 215 * s, y: 93 * s)

                islandPager(
                    scale: s,
                    backgroundWidth: backgroundWidth,
                    backgroundHeight: backgroundHeight,
                    backgroundYOffset: backgroundYOffset,
                    pagerOriginX: canvasOriginX,
                    pagerOriginY: canvasOriginY + contentTopOffset + 105 * s
                )
                    .frame(width: MyWorldUI.refW * s, height: 390 * s)
                    .position(x: 215 * s, y: 300 * s)
            }
            .offset(y: contentTopOffset)

            islandPageDots(scale: s)
                .position(x: 215 * s, y: 590 * s)

            todayProgressCard(scale: s)
                .position(x: 215 * s, y: MyWorldUI.progressCardCenters[0] * s)
            streakCard(scale: s)
                .position(x: 215 * s, y: MyWorldUI.progressCardCenters[1] * s)
            explorationCard(scale: s, onOpenWorldMap: { showWorldMap = true })
                .position(x: 215 * s, y: MyWorldUI.progressCardCenters[2] * s)
        }
    }

    private func islandPager(
        scale s: CGFloat,
        backgroundWidth: CGFloat,
        backgroundHeight: CGFloat,
        backgroundYOffset: CGFloat,
        pagerOriginX: CGFloat,
        pagerOriginY: CGFloat
    ) -> some View {
        TabView(selection: $selectedIsland) {
            ZStack {
                islandArtwork(
                    backgroundWidth: backgroundWidth,
                    backgroundHeight: backgroundHeight,
                    backgroundYOffset: backgroundYOffset,
                    pagerOriginX: pagerOriginX,
                    pagerOriginY: pagerOriginY
                )
                firstIslandModules(scale: s)
            }
            .tag(0)

            ZStack {
                islandArtwork(
                    backgroundWidth: backgroundWidth,
                    backgroundHeight: backgroundHeight,
                    backgroundYOffset: backgroundYOffset,
                    pagerOriginX: pagerOriginX,
                    pagerOriginY: pagerOriginY
                )
                secondIslandModules(scale: s)
            }
            .tag(1)
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .clipped() // Keep duplicated artwork inside the island viewport.
    }

    private func islandArtwork(
        backgroundWidth: CGFloat,
        backgroundHeight: CGFloat,
        backgroundYOffset: CGFloat,
        pagerOriginX: CGFloat,
        pagerOriginY: CGFloat
    ) -> some View {
        GeometryReader { _ in
            Image("myWorldIsland")
                .renderingMode(.original)
                .resizable()
                .scaledToFill()
                .frame(width: backgroundWidth, height: backgroundHeight)
                .position(
                    x: backgroundWidth / 2 - pagerOriginX,
                    y: backgroundHeight / 2 + backgroundYOffset - pagerOriginY
                )
        }
        .clipped()
    }

    private func firstIslandModules(scale s: CGFloat) -> some View {
        ZStack {
            modulePill(icon: "🗺️", title: "蓝图", subtitle: "规划你的未来", scale: s, action: { onOpenSecondaryPage(.blueprint) })
                .position(x: 279 * s, y: 88 * s)
            modulePill(icon: "❤️", title: "认知", subtitle: "升级你的思维", scale: s, action: { onOpenSecondaryPage(.insight) })
                .position(x: 115 * s, y: 181 * s)
            modulePill(icon: "🏆", title: "荣耀", subtitle: "见证你的成长", scale: s, action: { onOpenSecondaryPage(.honor) })
                .position(x: 349 * s, y: 227 * s)
            modulePill(icon: "🏠", title: "小屋基地", subtitle: "打造你的家园", scale: s, width: 118, action: { onOpenSecondaryPage(.base) })
                .position(x: 215 * s, y: 302 * s)
        }
    }

    private func secondIslandModules(scale s: CGFloat) -> some View {
        ZStack {
            displayModulePill(icon: "📝", title: "复盘", subtitle: "回顾你的进步", scale: s)
                .position(x: 130 * s, y: 150 * s)
            displayModulePill(icon: "⚔️", title: "竞技", subtitle: "挑战你的极限", scale: s)
                .position(x: 300 * s, y: 150 * s)
            modulePill(icon: "🏛️", title: "人生沉淀", subtitle: "留下什么", scale: s, action: { presentedWorldLifeSection = .track })
                .accessibilityLabel("进入人生沉淀")
                .position(x: 130 * s, y: 225 * s)
            modulePill(icon: "🤝", title: "联盟", subtitle: "一起成长", scale: s, action: { showAllianceComingSoon = true })
                .accessibilityLabel("打开联盟")
                .position(x: 300 * s, y: 225 * s)
        }
    }

    private func islandPageDots(scale s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            ForEach(0..<2, id: \.self) { index in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedIsland = index
                    }
                } label: {
                    Circle()
                        .fill(index == selectedIsland ? MyWorldUI.blue : Color.white.opacity(0.65))
                        .frame(width: 8 * s, height: 8 * s)
                        .frame(width: 44 * s, height: 44 * s)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("第 \(index + 1) 座岛")
            }
        }
    }

    private func modulePill(icon: String, title: String, subtitle: String, scale s: CGFloat, width: CGFloat = 118, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            modulePillContent(icon: icon, title: title, subtitle: subtitle, scale: s, width: width)
        }
        .buttonStyle(.plain)
    }

    private func displayModulePill(icon: String, title: String, subtitle: String, scale s: CGFloat) -> some View {
        modulePillContent(icon: icon, title: title, subtitle: subtitle, scale: s, width: 118)
    }

    private func modulePillContent(icon: String, title: String, subtitle: String, scale s: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2 * s) {
            HStack(spacing: 5 * s) {
                Text(icon)
                    .font(.system(size: 16 * s))
                Text(title)
                    .font(.system(size: 13 * s, weight: .black))
                    .foregroundStyle(MyWorldUI.ink)
            }
            Text(subtitle)
                .font(.system(size: 11 * s, weight: .medium))
                .foregroundStyle(MyWorldUI.muted)
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 10 * s)
        .padding(.vertical, 8 * s)
        .frame(width: width * s, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8 * s, style: .continuous)
                .fill(Color.white.opacity(0.92))
        )
        .shadow(color: Color.black.opacity(0.08), radius: 8 * s, y: 3 * s)
    }

    private func todayProgressCard(scale s: CGFloat) -> some View {
        HStack(spacing: 12 * s) {
            VStack(alignment: .leading, spacing: 0) {
                Text("🚩 今日进度")
                    .font(.system(size: 14 * s, weight: .black))
                    .foregroundStyle(MyWorldUI.ink)
                Text("完成 2/6 个关键行动")
                    .font(.system(size: 11 * s, weight: .medium))
                    .foregroundStyle(MyWorldUI.ink)
                    .padding(.top, 7 * s)
                HStack(spacing: 9 * s) {
                    progressBar(width: 170, progress: 0.51, scale: s)
                    Text("33%")
                        .font(.system(size: 11 * s, weight: .black))
                        .foregroundStyle(Color(red: 0.34, green: 0.72, blue: 0.62))
                }
                .padding(.top, 5 * s)
            }
            Spacer(minLength: 0)
            HStack(spacing: 8 * s) {
                Text("🎁")
                    .font(.system(size: 23 * s))
                VStack(alignment: .leading, spacing: 1 * s) {
                    Text("打开宝箱")
                        .font(.system(size: 11 * s, weight: .black))
                        .foregroundStyle(Color(red: 0.24, green: 0.50, blue: 0.80))
                    Text("还差1次行动")
                        .font(.system(size: 9 * s, weight: .medium))
                        .foregroundStyle(MyWorldUI.ink)
                }
            }
            .frame(width: 98 * s, height: 44 * s)
            .background(
                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                    .fill(Color(red: 0.88, green: 0.94, blue: 1.0))
            )
        }
        .padding(.horizontal, 15 * s)
        .frame(width: 394 * s, height: 72 * s)
        .background(cardBackground(scale: s))
    }

    private func streakCard(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("🔥 连续行动天数")
                .font(.system(size: 12 * s, weight: .black))
                .foregroundStyle(MyWorldUI.ink)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4 * s) {
                    HStack(alignment: .lastTextBaseline, spacing: 5 * s) {
                        Text("12")
                            .font(.system(size: 19 * s, weight: .black))
                            .foregroundStyle(MyWorldUI.ink)
                        Text("天")
                            .font(.system(size: 10 * s, weight: .medium))
                            .foregroundStyle(MyWorldUI.ink)
                    }
                    Text("太棒了，继续保持！")
                        .font(.system(size: 8.5 * s, weight: .medium))
                        .foregroundStyle(Color(red: 0.42, green: 0.45, blue: 0.52))
                }
                Spacer()
                HStack(spacing: 9 * s) {
                    ForEach(["一", "二", "三", "四", "五", "六"], id: \.self) { day in
                        VStack(spacing: 4 * s) {
                            Text("✓")
                                .font(.system(size: 13 * s, weight: .black))
                                .foregroundStyle(.white)
                                .frame(width: 16 * s, height: 16 * s)
                                .background(Circle().fill(Color(red: 0.37, green: 0.80, blue: 0.69)))
                            Text(day)
                                .font(.system(size: 9 * s, weight: .medium))
                                .foregroundStyle(Color.gray)
                        }
                    }
                    VStack(spacing: 4 * s) {
                        Circle()
                            .fill(Color(red: 0.93, green: 0.94, blue: 0.96))
                        .frame(width: 16 * s, height: 16 * s)
                        Text("日")
                            .font(.system(size: 9 * s, weight: .medium))
                            .foregroundStyle(Color.gray)
                    }
                    Text("🎁")
                        .font(.system(size: 16 * s))
                        .frame(width: 21 * s, height: 21 * s)
                        .background(Circle().fill(Color(red: 1.0, green: 0.53, blue: 0.56)))
                        .offset(y: -8 * s)
                }
            }
            .padding(.top, 7 * s)
        }
        .padding(.horizontal, 15 * s)
        .frame(width: 394 * s, height: 80 * s, alignment: .topLeading)
        .background(cardBackground(scale: s))
    }

    private func explorationCard(scale s: CGFloat, onOpenWorldMap: @escaping () -> Void) -> some View {
        ZStack(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 0) {
                Text("🌐 世界探索度")
                    .font(.system(size: 12 * s, weight: .black))
                    .foregroundStyle(MyWorldUI.ink)
                Text("Lv.3  初级开拓者")
                    .font(.system(size: 14 * s, weight: .black))
                    .foregroundStyle(MyWorldUI.ink)
                    .padding(.top, 10 * s)
                HStack(spacing: 14 * s) {
                    progressBar(width: 104, progress: 0.65, scale: s)
                    Text("320 / 800")
                        .font(.system(size: 10 * s, weight: .medium))
                        .foregroundStyle(Color(red: 0.42, green: 0.45, blue: 0.52))
                }
                .padding(.top, 7 * s)
            }
            .padding(.leading, 15 * s)
            .padding(.top, 10 * s)

            Image("0c72")
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: 98 * s, height: 50 * s)
                .position(x: 268 * s, y: 29 * s)

            Button(action: onOpenWorldMap) {
                Text("查看世界地图 ›")
                    .font(.system(size: 11 * s, weight: .black))
                    .foregroundStyle(MyWorldUI.ink)
                    .padding(.horizontal, 14 * s)
                    .padding(.vertical, 7 * s)
                    .background(Capsule().fill(Color.white.opacity(0.96)))
                    .shadow(color: Color.black.opacity(0.06), radius: 6 * s, y: 2 * s)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("查看世界地图")
                .position(x: 291 * s, y: 50 * s)
        }
        .frame(width: 394 * s, height: 78 * s)
        .background(cardBackground(scale: s))
    }

    private func bottomNav(scale s: CGFloat, onOpenBackpack: @escaping () -> Void, onStartAction: @escaping () -> Void, onOpenShop: @escaping () -> Void) -> some View {
        HStack(alignment: .bottom, spacing: 50 * s) {
            bottomNavCircle(icon: "🎒", title: "背包", scale: s, emphasized: false, action: onOpenBackpack)
            bottomNavCircle(icon: "✦", title: "开始行动", scale: s, emphasized: true, action: onStartAction)
            bottomNavCircle(icon: "🏪", title: "商城", scale: s, emphasized: false, action: onOpenShop)
        }
        .frame(height: MyWorldUI.bottomNavHeight * s)
    }

    private func bottomNavCircle(icon: String, title: String, scale s: CGFloat, emphasized: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5 * s) {
                Text(icon)
                    .font(.system(size: (emphasized ? 34 : 26) * s, weight: .black))
                    .foregroundStyle(emphasized ? Color.white : MyWorldUI.ink)
                    .frame(width: (emphasized ? 68 : 56) * s, height: (emphasized ? 68 : 56) * s)
                    .background(Circle().fill(emphasized ? MyWorldUI.blue : Color.white.opacity(0.96)))
                    .overlay {
                        if emphasized {
                            Circle().strokeBorder(Color.white, lineWidth: 4 * s)
                        }
                    }
                    .shadow(color: Color.black.opacity(emphasized ? 0.14 : 0.08), radius: 13 * s, y: 6 * s)
                Text(title)
                    .font(.system(size: 12 * s, weight: .medium))
                    .foregroundStyle(MyWorldUI.ink)
            }
        }
        .buttonStyle(.plain)
    }

    private func progressBar(width: CGFloat, progress: CGFloat, scale s: CGFloat) -> some View {
        Capsule()
            .fill(Color(red: 0.94, green: 0.95, blue: 0.97))
            .frame(width: width * s, height: 7 * s)
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(LinearGradient(colors: [MyWorldUI.blue, Color(red: 0.38, green: 0.85, blue: 0.80)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: width * progress * s, height: 7 * s)
            }
    }

    private func cardBackground(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 17 * s, style: .continuous)
            .fill(Color.white.opacity(0.94))
            .shadow(color: Color(red: 0.20, green: 0.54, blue: 0.70).opacity(0.16), radius: 12 * s, y: 4 * s)
    }

    private func coinIcon(scale s: CGFloat) -> some View {
        Circle()
            .fill(LinearGradient(colors: [Color(red: 1.0, green: 0.85, blue: 0.26), Color(red: 1.0, green: 0.56, blue: 0.05)], startPoint: .top, endPoint: .bottom))
            .frame(width: 21 * s, height: 21 * s)
            .overlay(Text("★").font(.system(size: 11 * s, weight: .black)).foregroundStyle(Color.white.opacity(0.80)))
            .shadow(color: Color.orange.opacity(0.35), radius: 3 * s, y: 1 * s)
    }
}

private struct MyWorldLifePortalPage: View {
    let onDismiss: () -> Void
    @State private var selectedSection: MyWorldLifeSection

    init(initialSection: MyWorldLifeSection, onDismiss: @escaping () -> Void) {
        self.onDismiss = onDismiss
        _selectedSection = State(initialValue: initialSection)
    }

    var body: some View {
        Group {
            switch selectedSection {
            case .track:
                MyWorldLifeTrackStablePage(
                    onBack: onDismiss,
                    onOpenRecord: { selectedSection = .record },
                    onOpenAIInsight: { selectedSection = .insight },
                    onOpenArchive: { selectedSection = .archive }
                )
            case .record:
                MyWorldLifeRecordPage(
                    onBack: { selectedSection = .track },
                    onOpenAIInsight: { selectedSection = .insight }
                )
            case .insight:
                MyWorldAIInsightPage(
                    onOpenTrack: { selectedSection = .track },
                    onOpenRecord: { selectedSection = .record },
                    onOpenArchive: { selectedSection = .archive }
                )
            case .archive:
                MyWorldLifeArchivePage(
                    onBack: { selectedSection = .track },
                    onOpenTrack: { selectedSection = .track },
                    onOpenRecord: { selectedSection = .record },
                    onOpenAIInsight: { selectedSection = .insight }
                )
            }
        }
        .ignoresSafeArea()
        .overlay(StatusBarHiddenBridge(hidden: true).frame(width: 0, height: 0).allowsHitTesting(false))
    }
}

private struct MyWorldLifeTrackStablePage: View {
    let onBack: () -> Void
    let onOpenRecord: () -> Void
    let onOpenAIInsight: () -> Void
    let onOpenArchive: () -> Void

    @State private var expandedRecordIDs: Set<String> = []
    @State private var showStableLifeTrackSearch = false
    @State private var stableLifeTrackSearchText = ""
    @State private var showAddLifeNodeSheet = false
    @State private var stableLifeRecords: [StableLifeRecord] = MyWorldLifeTrackStablePage.defaultStableLifeRecords
    @State private var pendingDeleteRecordID: String?
    @State private var fullExperienceRecordID: String?
    @State private var fullExperienceTab = "时间线"
    @StateObject private var lifeExperienceStore = LifeExperienceStore()
    @State private var selectedExperienceID: String?
    @State private var locatedExperienceID: String?
    @State private var editingRecordID: String?
    @State private var editDraftTitle = ""
    @State private var editDraftSubtitle = ""
    @State private var editDraftYear = ""
    @State private var editDraftDate = ""
    @State private var editDraftDetailTitle = ""
    @State private var editDraftEvent = ""
    @State private var editDraftThought = ""
    @State private var editDraftChoice = ""
    @State private var editDraftLater = ""
    @State private var editDraftIdentity = ""
    @State private var editDraftWorks = ""

    private struct StableLifeRecord: Identifiable {
        let id: String
        var year: String
        let image: String
        var title: String
        var subtitle: String
        var tag: String
        var date: String
        var detailTitle: String
        var event: String
        var thoughtThen: String
        var choice: String
        var laterUnderstanding: String
        var formedIdentity: String
        var leftoverWorks: String
    }

    private static var defaultStableLifeRecords: [StableLifeRecord] {
        [
            StableLifeRecord(
                id: "2001-birth",
                year: "2001",
                image: "6eb",
                title: "出生于江西",
                subtitle: "在充满烟火气的小城里",
                tag: "人生起点",
                date: "2001.08.12",
                detailTitle: "来到这个世界，落脚江西小城。",
                event: "在江西的一座小城出生，家人把我带进烟火气很足的日常。",
                thoughtThen: "那时候还没有想法，只有被接住的安全感。",
                choice: "家人选择在熟悉的土地上把我养大。",
                laterUnderstanding: "故乡给了我最初的归属感，也成了我后来每次回头的坐标。",
                formedIdentity: "小城孩子 / 被爱着长大的人",
                leftoverWorks: "家里的老照片、方言口音、节日里的味道。"
            ),
            StableLifeRecord(
                id: "2023-university",
                year: "2023",
                image: "517f",
                title: "考上大学",
                subtitle: "开启了全新生活的新篇章",
                tag: "成长阶段",
                date: "2023.09.01",
                detailTitle: "拿到录取，踏上陌生又期待的校园。",
                event: "考入大学，离开熟悉的环境，开始独立生活。",
                thoughtThen: "兴奋里夹着紧张，想证明自己也怕跟不上。",
                choice: "接受录取，按时入学，认真对待新阶段。",
                laterUnderstanding: "入学不只是学历起点，更是第一次真正为自己负责。",
                formedIdentity: "大学生 / 远行者",
                leftoverWorks: "录取通知书、入学日记、第一堂课的笔记。"
            ),
            StableLifeRecord(
                id: "2023-travel",
                year: "2023",
                image: "e8e",
                title: "第一次独自旅行",
                subtitle: "重新认识了自己和世界",
                tag: "重要经历",
                date: "2023.12.25",
                detailTitle: "一个人出发，把世界和自己看得更清楚。",
                event: "第一次独自规划并完成一场短途旅行。",
                thoughtThen: "既想逃开喧哗，也想确认自己能不能扛住未知。",
                choice: "自己买票、订宿、安排行程，把决定权留在自己手里。",
                laterUnderstanding: "独处并不等于孤独，它让我学会和自己相处。",
                formedIdentity: "旅行者 / 独自做事的人",
                leftoverWorks: "旅途照片、手绘路线图、写给自己的几行话。"
            ),
            StableLifeRecord(
                id: "2024-work",
                year: "2024",
                image: "3642",
                title: "开始工作",
                subtitle: "步入社会，全新起点",
                tag: "转折时刻",
                date: "2024.04.01",
                detailTitle: "第一份工作，正式走进社会节奏。",
                event: "入职第一份工作，开始用劳动交换成长与收入。",
                thoughtThen: "既盼望自立，又担心做得不够好。",
                choice: "接受 offer，按时到岗，把任务当作练习场。",
                laterUnderstanding: "职场教会我交付、协作，以及把情绪和结果分开。",
                formedIdentity: "职场新人 / 实践者",
                leftoverWorks: "第一份工资截图、项目复盘、同事留下的反馈。"
            ),
            StableLifeRecord(
                id: "2025-product",
                year: "2025",
                image: "d874",
                title: "开始做自己的产品",
                subtitle: "RMP Life OS 开发启动",
                tag: "蜕变阶段",
                date: "2025.02.20",
                detailTitle: "把想法落成产品，动手建造 RMP Life OS。",
                event: "正式启动自己的人生操作系统产品开发。",
                thoughtThen: "兴奋又忐忑，怕做不出，更怕半途而废。",
                choice: "每天推进一点点，用可运行的版本代替空想。",
                laterUnderstanding: "创造比等待更可靠，产品是把自己看得更清楚的镜子。",
                formedIdentity: "创造者 / 建造者 / 长期主义者",
                leftoverWorks: "产品原型、开发日志、第一版可运行构建。"
            ),
        ]
    }

    private func toggleStableRecordDetail(_ id: String) {
        withAnimation(.easeInOut(duration: 0.22)) {
            if expandedRecordIDs.contains(id) {
                expandedRecordIDs.remove(id)
            } else {
                expandedRecordIDs.insert(id)
            }
        }
    }

    private func stableRecord(_ id: String) -> StableLifeRecord? {
        stableLifeRecords.first { $0.id == id }
    }

    private func beginEditingRecord(_ id: String) {
        guard let record = stableRecord(id) else { return }
        editDraftTitle = record.title
        editDraftSubtitle = record.subtitle
        editDraftYear = record.year
        editDraftDate = record.date
        editDraftDetailTitle = record.detailTitle
        editDraftEvent = record.event
        editDraftThought = record.thoughtThen
        editDraftChoice = record.choice
        editDraftLater = record.laterUnderstanding
        editDraftIdentity = record.formedIdentity
        editDraftWorks = record.leftoverWorks
        editingRecordID = id
    }

    private func saveEditedRecord() {
        guard let id = editingRecordID, let index = stableLifeRecords.firstIndex(where: { $0.id == id }) else {
            editingRecordID = nil
            return
        }
        func apply(_ draft: String, _ write: (String) -> Void) {
            let value = draft.trimmingCharacters(in: .whitespacesAndNewlines)
            if !value.isEmpty { write(value) }
        }
        apply(editDraftTitle) { stableLifeRecords[index].title = $0 }
        apply(editDraftSubtitle) { stableLifeRecords[index].subtitle = $0 }
        apply(editDraftYear) { stableLifeRecords[index].year = $0 }
        apply(editDraftDate) { stableLifeRecords[index].date = $0 }
        apply(editDraftDetailTitle) { stableLifeRecords[index].detailTitle = $0 }
        apply(editDraftEvent) { stableLifeRecords[index].event = $0 }
        apply(editDraftThought) { stableLifeRecords[index].thoughtThen = $0 }
        apply(editDraftChoice) { stableLifeRecords[index].choice = $0 }
        apply(editDraftLater) { stableLifeRecords[index].laterUnderstanding = $0 }
        apply(editDraftIdentity) { stableLifeRecords[index].formedIdentity = $0 }
        apply(editDraftWorks) { stableLifeRecords[index].leftoverWorks = $0 }
        editingRecordID = nil
    }

    private func locateExperienceOnTimeline(_ id: String) {
        fullExperienceTab = "时间线"
        locatedExperienceID = id
        selectedExperienceID = nil
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.6))
            if locatedExperienceID == id {
                withAnimation(.easeOut(duration: 0.25)) { locatedExperienceID = nil }
            }
        }
    }

    private func confirmDeleteRecord() {
        guard let id = pendingDeleteRecordID else { return }
        withAnimation(.easeInOut(duration: 0.22)) {
            stableLifeRecords.removeAll { $0.id == id }
            expandedRecordIDs.remove(id)
        }
        pendingDeleteRecordID = nil
    }

    private var filteredStableLifeRecords: [StableLifeRecord] {
        let keyword = stableLifeTrackSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard showStableLifeTrackSearch, !keyword.isEmpty else { return stableLifeRecords }
        return stableLifeRecords.filter { record in
            record.title.localizedCaseInsensitiveContains(keyword)
                || record.subtitle.localizedCaseInsensitiveContains(keyword)
                || record.tag.localizedCaseInsensitiveContains(keyword)
                || record.year.localizedCaseInsensitiveContains(keyword)
                || record.event.localizedCaseInsensitiveContains(keyword)
        }
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = max(geo.size.height, UIScreen.main.bounds.height)
            let s = min(w / 393, h / 852)
            let fullExperienceSafeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())

            ZStack(alignment: .top) {
                Color(red: 0.985, green: 0.975, blue: 0.945)
                    .ignoresSafeArea()

                lifeTrackTopBar(scale: s, safeTop: geo.safeAreaInsets.top)
                    .zIndex(20)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 0) {
                        lifeTrackOverview(scale: s)
                            .padding(.top, geo.safeAreaInsets.top + 184 * s)
                        lifeTrackTimeline(scale: s)
                            .padding(.top, 18 * s)
                    }
                    .frame(width: w, alignment: .top)
                    .padding(.bottom, max(148 * s, geo.safeAreaInsets.bottom + 118 * s))
                }
                .frame(width: w, height: h)

                lifeTrackBottomNav(scale: s)
                    .position(x: w / 2, y: h - max(62 * s, geo.safeAreaInsets.bottom + 50 * s))

                if showStableLifeTrackSearch {
                    stableLifeTrackSearchBar(scale: s)
                        .position(x: w / 2, y: max(geo.safeAreaInsets.top, 54) + 100 * s)
                        .zIndex(40)
                }

                if showAddLifeNodeSheet {
                    addLifeNodeSheet(scale: s, width: w, height: h)
                        .zIndex(50)
                }

                if editingRecordID != nil {
                    editLifeNodeSheet(scale: s, width: w, height: h)
                        .zIndex(60)
                }

                if let fullRecord = fullExperienceRecordID.flatMap(stableRecord) {
                    fullExperiencePage(record: fullRecord, scale: s, width: w, height: h, safeTop: fullExperienceSafeTop, safeBottom: geo.safeAreaInsets.bottom)
                        .zIndex(80)
                }

                if let selectedExperienceID,
                   lifeExperienceStore.record(id: selectedExperienceID) != nil {
                    LifeExperienceDetailPage(
                        recordID: selectedExperienceID,
                        store: lifeExperienceStore,
                        onBack: { self.selectedExperienceID = nil },
                        onLocateTimeline: locateExperienceOnTimeline,
                        onSelectRelated: { self.selectedExperienceID = $0 },
                        onDeleted: { self.selectedExperienceID = nil }
                    )
                    .zIndex(90)
                }
            }
            .ignoresSafeArea(.keyboard)
            .alert(
                "确认删除该人生节点？",
                isPresented: Binding(
                    get: { pendingDeleteRecordID != nil },
                    set: { if !$0 { pendingDeleteRecordID = nil } }
                ),
                presenting: pendingDeleteRecordID
            ) { _ in
                Button("删除", role: .destructive) { confirmDeleteRecord() }
                Button("取消", role: .cancel) { pendingDeleteRecordID = nil }
            } message: { _ in
                Text("删除后该节点将从人生时间线移除，无法恢复。")
            }
        }
    }

    private func stableLifeTrackSearchBar(scale s: CGFloat) -> some View {
        HStack(spacing: 10 * s) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16 * s, weight: .bold))
                .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.58))
            TextField("搜索人生节点、事件、年份", text: $stableLifeTrackSearchText)
                .font(.system(size: 15 * s, weight: .semibold))
                .foregroundStyle(MyWorldLifeTrackUI.ink)
                .textInputAutocapitalization(.never)
            Button(action: {
                stableLifeTrackSearchText = ""
                showStableLifeTrackSearch = false
            }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 18 * s, weight: .bold))
                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.30))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16 * s)
        .frame(width: 348 * s, height: 46 * s)
        .background(
            RoundedRectangle(cornerRadius: 15 * s, style: .continuous)
                .fill(Color.white.opacity(0.97))
                .shadow(color: Color.black.opacity(0.14), radius: 12 * s, y: 6 * s)
        )
    }

    private func addLifeNodeSheet(scale s: CGFloat, width w: CGFloat, height h: CGFloat) -> some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture { showAddLifeNodeSheet = false }

            VStack(alignment: .leading, spacing: 18 * s) {
                HStack(alignment: .center) {
                    Text("新增人生节点")
                        .font(.system(size: 20 * s, weight: .black))
                        .foregroundStyle(MyWorldLifeTrackUI.ink)
                    Spacer()
                    Button(action: { showAddLifeNodeSheet = false }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 14 * s, weight: .black))
                            .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.58))
                            .frame(width: 32 * s, height: 32 * s)
                            .background(Circle().fill(Color.black.opacity(0.05)))
                    }
                    .buttonStyle(.plain)
                }

                VStack(spacing: 10 * s) {
                    addLifeNodeOption(emoji: "⭐", title: "重要人生事件", subtitle: "记录改变你的重要经历", scale: s)
                    addLifeNodeOption(emoji: "🔄", title: "人生转折点", subtitle: "记录方向改变的关键时刻", scale: s)
                    addLifeNodeOption(emoji: "📌", title: "手动添加节点", subtitle: "自由记录任意人生节点", scale: s)
                }
            }
            .padding(22 * s)
            .frame(width: 330 * s, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                    .fill(Color.white.opacity(0.98))
                    .shadow(color: Color.black.opacity(0.18), radius: 22 * s, y: 10 * s)
            )
            .position(x: w / 2, y: h / 2)
        }
    }

    private func editLifeNodeSheet(scale s: CGFloat, width w: CGFloat, height h: CGFloat) -> some View {
        lifeNodeFormSheet(
            title: "编辑人生节点",
            fields: [
                ("标题事件", $editDraftTitle),
                ("小字内容", $editDraftSubtitle),
                ("年份", $editDraftYear),
                ("日期", $editDraftDate),
                ("详情标题", $editDraftDetailTitle),
                ("事件", $editDraftEvent),
                ("当时想法", $editDraftThought),
                ("我的选择", $editDraftChoice),
                ("后来理解", $editDraftLater),
                ("形成的身份", $editDraftIdentity),
                ("留下的作品", $editDraftWorks),
            ],
            scale: s, width: w, height: h,
            onCancel: { editingRecordID = nil },
            onSave: saveEditedRecord
        )
    }

    private func fullExperiencePage(record: StableLifeRecord, scale s: CGFloat, width w: CGFloat, height h: CGFloat, safeTop: CGFloat, safeBottom: CGFloat) -> some View {
        let headerHeight = 176 * s + safeTop
        return ZStack(alignment: .top) {
            Color(red: 0.93, green: 0.96, blue: 0.99)
                .ignoresSafeArea()

            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 0) {
                    fullExperienceTabs(scale: s)
                        .padding(.top, headerHeight + 14 * s)

                    if fullExperienceTab == "时间线" {
                        VStack(spacing: 26 * s) {
                            ForEach(lifeExperienceStore.records) { entry in
                                Button(action: { selectedExperienceID = entry.id }) {
                                    fullExperienceRow(entry, scale: s)
                                }
                                .buttonStyle(.plain)
                                .id(entry.id)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 13 * s, style: .continuous)
                                        .stroke(
                                            locatedExperienceID == entry.id ? MyWorldLifeTrackUI.ocean : Color.clear,
                                            lineWidth: 3 * s
                                        )
                                )
                            }
                        }
                        .padding(.top, 24 * s)
                        .padding(.horizontal, 20 * s)
                    } else {
                        Text("阶段总结整理中")
                            .font(.system(size: 14 * s, weight: .semibold))
                            .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.5))
                            .frame(maxWidth: .infinity, minHeight: 200 * s, alignment: .center)
                    }

                    Button(action: { showAddLifeNodeSheet = true }) {
                        HStack(spacing: 7 * s) {
                            Image(systemName: "plus")
                                .font(.system(size: 14 * s, weight: .bold))
                            Text("添加年份经历")
                                .font(.system(size: 15 * s, weight: .semibold))
                        }
                        .foregroundStyle(MyWorldLifeTrackUI.ocean)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48 * s)
                        .background(Capsule().fill(Color(red: 0.88, green: 0.94, blue: 0.99)))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 20 * s)
                    .padding(.top, 30 * s)
                    .padding(.bottom, safeBottom + 28 * s)
                    }
                    .frame(width: w)
                }
                .frame(width: w, height: h)
                .onChange(of: locatedExperienceID) { _, locatedID in
                    guard let locatedID else { return }
                    withAnimation(.easeInOut(duration: 0.35)) {
                        proxy.scrollTo(locatedID, anchor: .center)
                    }
                }
            }

            fullExperienceHeader(record: record, scale: s, width: w, safeTop: safeTop, headerHeight: headerHeight)
        }
        .frame(width: w, height: h)
    }

    private func fullExperienceHeader(record: StableLifeRecord, scale s: CGFloat, width w: CGFloat, safeTop: CGFloat, headerHeight: CGFloat) -> some View {
        ZStack {
            Image("105fa")
                .renderingMode(.original)
                .resizable()
                .scaledToFill()
                .frame(width: w, height: headerHeight)
                .clipped()

            Button(action: { fullExperienceRecordID = nil }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17 * s, weight: .bold))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
                    .frame(width: 40 * s, height: 40 * s)
                    .background(Circle().fill(Color.white.opacity(0.85)))
            }
            .buttonStyle(.plain)
            .position(x: 36 * s, y: safeTop + 40 * s)

            HStack(spacing: 12 * s) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 15 * s, weight: .semibold))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
                    .frame(width: 40 * s, height: 40 * s)
                    .background(Circle().fill(Color.white.opacity(0.85)))
                Image(systemName: "ellipsis")
                    .font(.system(size: 15 * s, weight: .semibold))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
                    .frame(width: 40 * s, height: 40 * s)
                    .background(Circle().fill(Color.white.opacity(0.85)))
            }
            .position(x: w - 62 * s, y: safeTop + 40 * s)

            VStack(spacing: 5 * s) {
                HStack(spacing: 6 * s) {
                    Text(record.title)
                        .font(.system(size: 20 * s, weight: .black))
                        .foregroundStyle(MyWorldLifeTrackUI.ink)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12 * s, weight: .bold))
                        .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.7))
                }
                Text("2001 - 2023")
                    .font(.system(size: 12 * s, weight: .medium))
                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.68))
            }
            .position(x: w / 2, y: safeTop + 44 * s)
        }
        .frame(width: w, height: headerHeight)
    }

    private func fullExperienceTabs(scale s: CGFloat) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                fullExperienceTab("时间线", scale: s)
                fullExperienceTab("阶段总结", scale: s)
            }
            Rectangle()
                .fill(Color.black.opacity(0.06))
                .frame(height: 1)
        }
        .background(Color.white.opacity(0.65))
    }

    private func fullExperienceTab(_ title: String, scale s: CGFloat) -> some View {
        let selected = fullExperienceTab == title
        return Button(action: {
            withAnimation(.easeInOut(duration: 0.18)) { fullExperienceTab = title }
        }) {
            VStack(spacing: 8 * s) {
                Text(title)
                    .font(.system(size: 15 * s, weight: selected ? .black : .semibold))
                    .foregroundStyle(selected ? MyWorldLifeTrackUI.ocean : MyWorldLifeTrackUI.ink.opacity(0.55))
                Capsule()
                    .fill(selected ? MyWorldLifeTrackUI.ocean : Color.clear)
                    .frame(width: 28 * s, height: 3 * s)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 12 * s)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func fullExperienceRow(_ entry: LifeExperienceRecord, scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 12 * s) {
            VStack(spacing: 3 * s) {
                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 14 * s, height: 14 * s)
                    Circle()
                        .stroke(MyWorldLifeTrackUI.ocean, lineWidth: 3 * s)
                        .frame(width: 11 * s, height: 11 * s)
                }
                Text(entry.year)
                    .font(.system(size: 15 * s, weight: .black))
                    .foregroundStyle(MyWorldLifeTrackUI.deepBlue)
                if !entry.yearSub.isEmpty {
                    Text(entry.yearSub)
                        .font(.system(size: 10 * s, weight: .medium))
                        .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.42))
                }
            }
            .frame(width: 44 * s)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(Color(red: 0.79, green: 0.88, blue: 0.96))
                    .frame(width: 2 * s)
                    .offset(y: 16 * s)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .allowsHitTesting(false)
            }

            Image(entry.heroAssetName)
                .renderingMode(.original)
                .resizable()
                .scaledToFill()
                .frame(width: 64 * s, height: 64 * s)
                .clipShape(RoundedRectangle(cornerRadius: 12 * s, style: .continuous))

            VStack(alignment: .leading, spacing: 6 * s) {
                Text(entry.title)
                    .font(.system(size: 15 * s, weight: .black))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
                Text(entry.summary)
                    .font(.system(size: 12 * s, weight: .medium))
                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.62))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 12 * s) {
                    HStack(spacing: 3 * s) {
                        Image(systemName: "doc.text")
                            .font(.system(size: 10 * s, weight: .medium))
                        Text("\(entry.documentCount)")
                            .font(.system(size: 10 * s, weight: .semibold))
                    }
                    HStack(spacing: 3 * s) {
                        Image(systemName: "photo")
                            .font(.system(size: 10 * s, weight: .medium))
                        Text("\(entry.photoCount)")
                            .font(.system(size: 10 * s, weight: .semibold))
                    }
                }
                .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.45))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "chevron.right")
                .font(.system(size: 13 * s, weight: .semibold))
                .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.32))
                .padding(.top, 24 * s)
        }
    }

    private func lifeNodeFormSheet(
        title: String,
        fields: [(label: String, text: Binding<String>)],
        scale s: CGFloat,
        width w: CGFloat,
        height h: CGFloat,
        onCancel: @escaping () -> Void,
        onSave: @escaping () -> Void
    ) -> some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture(perform: onCancel)

            VStack(alignment: .leading, spacing: 16 * s) {
                Text(title)
                    .font(.system(size: 20 * s, weight: .black))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 10 * s) {
                        ForEach(fields.indices, id: \.self) { index in
                            VStack(alignment: .leading, spacing: 5 * s) {
                                Text(fields[index].label)
                                    .font(.system(size: 11 * s, weight: .bold))
                                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.56))
                                TextField(fields[index].label, text: fields[index].text, axis: .vertical)
                                    .font(.system(size: 14 * s, weight: .semibold))
                                    .foregroundStyle(MyWorldLifeTrackUI.ink)
                                    .lineLimit(1...4)
                                    .padding(.horizontal, 12 * s)
                                    .padding(.vertical, 11 * s)
                                    .frame(minHeight: 42 * s)
                                    .background(
                                        RoundedRectangle(cornerRadius: 11 * s, style: .continuous)
                                            .fill(Color.black.opacity(0.04))
                                    )
                            }
                        }
                    }
                }
                .frame(maxHeight: fields.count > 3 ? 380 * s : nil)

                HStack(spacing: 10 * s) {
                    Button(action: onCancel) {
                        Text("取消")
                            .font(.system(size: 14 * s, weight: .bold))
                            .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.62))
                            .frame(maxWidth: .infinity)
                            .frame(height: 44 * s)
                            .background(
                                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                                    .fill(Color.black.opacity(0.05))
                            )
                    }
                    .buttonStyle(.plain)
                    Button(action: onSave) {
                        Text("保存")
                            .font(.system(size: 14 * s, weight: .black))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44 * s)
                            .background(
                                RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
                                    .fill(MyWorldLifeTrackUI.ocean)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(22 * s)
            .frame(width: 320 * s, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                    .fill(Color.white.opacity(0.98))
                    .shadow(color: Color.black.opacity(0.18), radius: 22 * s, y: 10 * s)
            )
            .position(x: w / 2, y: h / 2 - 20 * s)
        }
    }

    private func addLifeNodeOption(emoji: String, title: String, subtitle: String, scale s: CGFloat) -> some View {
        Button(action: { showAddLifeNodeSheet = false }) {
            HStack(spacing: 13 * s) {
                Text(emoji)
                    .font(.system(size: 21 * s))
                    .frame(width: 42 * s, height: 42 * s)
                    .background(RoundedRectangle(cornerRadius: 11 * s, style: .continuous).fill(Color.black.opacity(0.045)))
                VStack(alignment: .leading, spacing: 4 * s) {
                    Text(title)
                        .font(.system(size: 15 * s, weight: .black))
                        .foregroundStyle(MyWorldLifeTrackUI.ink)
                    Text(subtitle)
                        .font(.system(size: 11 * s, weight: .semibold))
                        .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.56))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12 * s, weight: .black))
                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.26))
            }
            .padding(.horizontal, 13 * s)
            .frame(height: 62 * s)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 13 * s, style: .continuous).fill(Color.black.opacity(0.025)))
        }
        .buttonStyle(.plain)
    }

    private func lifeTrackTopBar(scale s: CGFloat, safeTop: CGFloat) -> some View {
        ZStack {
            Image("105fa")
                .renderingMode(.original)
                .resizable()
                .scaledToFill()
                .frame(height: 176 * s + safeTop)
                .clipped()

            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20 * s, weight: .bold))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
                    .frame(width: 44 * s, height: 44 * s)
                    .background(Circle().fill(Color.white.opacity(0.70)))
            }
            .buttonStyle(.plain)
            .position(x: 34 * s, y: safeTop + 44 * s)

            HStack(spacing: 14 * s) {
                Button(action: { showStableLifeTrackSearch = true }) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 19 * s, weight: .semibold))
                        .foregroundStyle(MyWorldLifeTrackUI.ink)
                        .frame(width: 40 * s, height: 40 * s)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Button(action: { showAddLifeNodeSheet = true }) {
                    Image(systemName: "plus")
                        .font(.system(size: 22 * s, weight: .semibold))
                        .foregroundStyle(MyWorldLifeTrackUI.ink)
                        .frame(width: 40 * s, height: 40 * s)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .position(x: 346 * s, y: safeTop + 44 * s)

            VStack(spacing: 10 * s) {
                Text("人生轨迹")
                    .font(.system(size: 30 * s, weight: .black))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
                Text("记录时间，记录你的人生旅程")
                    .font(.system(size: 13 * s, weight: .medium))
                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.68))
            }
            .position(x: 196.5 * s, y: safeTop + 88 * s)
        }
        .frame(height: 176 * s + safeTop)
    }

    private func lifeTrackOverview(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 20 * s) {
            Text("人生概览")
                .font(.system(size: 18 * s, weight: .black))
                .foregroundStyle(MyWorldLifeTrackUI.ink)
                .padding(.leading, 22 * s)

            HStack(spacing: 0) {
                stableStat(icon: "calendar", value: "25", label: "人生年数", scale: s)
                stableStat(icon: "flag", value: "28", label: "重要事件", scale: s)
                stableStat(icon: "arrow.triangle.branch", value: "5", label: "人生转折点", scale: s)
                stableStat(icon: "chart.bar", value: "3", label: "重要成就", scale: s)
            }
        }
        .padding(.vertical, 20 * s)
        .frame(width: 348 * s)
        .background(
            RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .shadow(color: Color.black.opacity(0.08), radius: 16 * s, y: 8 * s)
        )
    }

    private func stableStat(icon: String, value: String, label: String, scale s: CGFloat) -> some View {
        VStack(spacing: 7 * s) {
            HStack(spacing: 7 * s) {
                Image(systemName: icon)
                    .font(.system(size: 15 * s, weight: .semibold))
                    .foregroundStyle(MyWorldLifeTrackUI.ocean)
                Text(value)
                    .font(.system(size: 22 * s, weight: .black))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
            }
            Text(label)
                .font(.system(size: 10 * s, weight: .medium))
                .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.68))
        }
        .frame(width: 87 * s)
    }

    private func lifeTrackTimeline(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 18 * s) {
            HStack {
                Text("人生时间线")
                    .font(.system(size: 19 * s, weight: .black))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
                Spacer()
                Text("筛选")
                    .font(.system(size: 14 * s, weight: .semibold))
                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.72))
            }
            .padding(.horizontal, 20 * s)

            if filteredStableLifeRecords.isEmpty {
                Text("没有找到匹配的人生节点")
                    .font(.system(size: 13 * s, weight: .semibold))
                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.56))
                    .frame(maxWidth: .infinity, minHeight: 80 * s, alignment: .center)
            }

            VStack(spacing: 13 * s) {
                ForEach(filteredStableLifeRecords) { record in
                    VStack(spacing: 8 * s) {
                        // 点击=查看详情；编辑入口在详情面板头部。
                        Button(action: { toggleStableRecordDetail(record.id) }) {
                            stableLifeNode(
                                year: record.year,
                                image: record.image,
                                title: record.title,
                                subtitle: record.subtitle,
                                tag: record.tag,
                                date: record.date,
                                scale: s
                            )
                        }
                        .buttonStyle(.plain)

                        if expandedRecordIDs.contains(record.id) {
                            stableLifeNodeDetail(record: record, scale: s)
                        }
                    }
                }
            }
        }
        .frame(width: 365 * s)
    }

    private func stableLifeNode(year: String, image: String, title: String, subtitle: String, tag: String, date: String, scale s: CGFloat) -> some View {
        HStack(spacing: 12 * s) {
            VStack(spacing: 2 * s) {
                Circle()
                    .fill(Color(red: 0.88, green: 0.95, blue: 1.0))
                    .frame(width: 12 * s, height: 12 * s)
                Text(year)
                    .font(.system(size: 14 * s, weight: .black))
                    .foregroundStyle(MyWorldLifeTrackUI.deepBlue)
            }
            .frame(width: 48 * s)

            Image(image)
                .renderingMode(.original)
                .resizable()
                .scaledToFill()
                .frame(width: 70 * s, height: 54 * s)
                .clipShape(RoundedRectangle(cornerRadius: 10 * s, style: .continuous))

            VStack(alignment: .leading, spacing: 6 * s) {
                Text(title)
                    .font(.system(size: 14 * s, weight: .black))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
                Text(subtitle)
                    .font(.system(size: 10 * s, weight: .medium))
                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.68))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 8 * s) {
                Text(tag)
                    .font(.system(size: 9 * s, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8 * s)
                    .frame(height: 19 * s)
                    .background(Capsule().fill(MyWorldLifeTrackUI.ocean.opacity(0.80)))
                Text(date)
                    .font(.system(size: 10 * s, weight: .medium))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
            }
        }
        .padding(.horizontal, 10 * s)
        .frame(width: 365 * s, height: 72 * s)
        .background(
            RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .shadow(color: Color.black.opacity(0.06), radius: 8 * s, y: 4 * s)
        )
    }

    private func stableLifeNodeDetail(record: StableLifeRecord, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 10 * s) {
                Text(record.detailTitle)
                    .font(.system(size: 15 * s, weight: .bold))
                    .foregroundStyle(MyWorldLifeTrackUI.deepBlue)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8 * s)
                Button(action: { fullExperienceRecordID = record.id }) {
                    Text("完整经历")
                        .font(.system(size: 11 * s, weight: .black))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10 * s)
                        .frame(height: 26 * s)
                        .background(Capsule().fill(MyWorldLifeTrackUI.ocean))
                }
                .buttonStyle(.plain)
                Button(action: { beginEditingRecord(record.id) }) {
                    Image(systemName: "pencil")
                        .font(.system(size: 13 * s, weight: .bold))
                        .foregroundStyle(MyWorldLifeTrackUI.ocean)
                        .frame(width: 28 * s, height: 28 * s)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                // 详情页内的删除，仍走同一个二次确认。
                Button(action: { pendingDeleteRecordID = record.id }) {
                    Image(systemName: "trash")
                        .font(.system(size: 13 * s, weight: .bold))
                        .foregroundStyle(Color(red: 0.85, green: 0.28, blue: 0.25))
                        .frame(width: 28 * s, height: 28 * s)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16 * s)
            .padding(.top, 16 * s)
            .padding(.bottom, 12 * s)

            VStack(spacing: 0) {
                stableDetailRow(icon: "doc.text", label: "事件", value: record.event, scale: s)
                Divider().overlay(MyWorldLifeTrackUI.softBlue.opacity(0.55))
                stableDetailRow(icon: "bubble.left", label: "当时想法", value: record.thoughtThen, scale: s)
                Divider().overlay(MyWorldLifeTrackUI.softBlue.opacity(0.55))
                stableDetailRow(icon: "pencil", label: "我的选择", value: record.choice, scale: s)
                Divider().overlay(MyWorldLifeTrackUI.softBlue.opacity(0.55))
                stableDetailRow(icon: "lightbulb", label: "后来理解", value: record.laterUnderstanding, scale: s)
                Divider().overlay(MyWorldLifeTrackUI.softBlue.opacity(0.55))
                stableDetailRow(icon: "person", label: "形成的身份", value: record.formedIdentity, scale: s)
                Divider().overlay(MyWorldLifeTrackUI.softBlue.opacity(0.55))
                stableDetailRow(icon: "book", label: "留下的作品", value: record.leftoverWorks, scale: s)
            }
            .padding(.horizontal, 12 * s)
            .padding(.vertical, 4 * s)
            .background(
                RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
                    .fill(Color.white)
            )
            .padding(.horizontal, 12 * s)
            .padding(.bottom, 14 * s)
        }
        .frame(width: 365 * s, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                .fill(Color(red: 0.97, green: 0.98, blue: 1.0))
                .shadow(color: Color.black.opacity(0.06), radius: 10 * s, y: 4 * s)
        )
        .overlay(alignment: .topLeading) {
            SpeechBubblePointer()
                .fill(Color(red: 0.97, green: 0.98, blue: 1.0))
                .frame(width: 14 * s, height: 10 * s)
                .offset(x: 28 * s, y: -8 * s)
        }
    }

    private func stableDetailRow(icon: String, label: String, value: String, scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 10 * s) {
            Image(systemName: icon)
                .font(.system(size: 14 * s, weight: .semibold))
                .foregroundStyle(MyWorldLifeTrackUI.ocean)
                .frame(width: 18 * s, alignment: .center)
                .padding(.top, 2 * s)
            Text(label)
                .font(.system(size: 12 * s, weight: .bold))
                .foregroundStyle(MyWorldLifeTrackUI.deepBlue)
                .frame(width: 72 * s, alignment: .leading)
            Text(value)
                .font(.system(size: 12 * s, weight: .medium))
                .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.82))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 11 * s)
        .padding(.horizontal, 8 * s)
    }

    private struct SpeechBubblePointer: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
            return path
        }
    }

    private func lifeTrackBottomNav(scale s: CGFloat) -> some View {
        HStack(spacing: 26 * s) {
            stableNavItem(asset: "7a74", title: "人生轨迹", selected: true, scale: s, action: {})
            stableNavItem(asset: "abd4e", title: "人生记录", selected: false, scale: s, action: onOpenRecord)
            stableNavItem(asset: "0b0", title: "AI洞察", selected: false, scale: s, action: onOpenAIInsight)
            stableNavItem(asset: "0256", title: "人生档案", selected: false, scale: s, action: onOpenArchive)
        }
        .frame(width: 372 * s, height: 76 * s)
        .background(
            RoundedRectangle(cornerRadius: 24 * s, style: .continuous)
                .fill(Color.white.opacity(0.90))
                .shadow(color: Color.black.opacity(0.08), radius: 14 * s, y: 5 * s)
        )
    }

    private func stableNavItem(asset: String, title: String, selected: Bool, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4 * s) {
                Image(asset)
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 25 * s, height: 25 * s)
                    .opacity(selected ? 1 : 0.62)
                Text(title)
                    .font(.system(size: 11 * s, weight: selected ? .black : .semibold))
                    .foregroundStyle(selected ? MyWorldLifeTrackUI.ocean : MyWorldLifeTrackUI.ink.opacity(0.75))
            }
            .frame(width: 70 * s, height: 58 * s)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct MyWorldLifeTrackPage: View {
    let onBack: () -> Void
    let onOpenRecords: () -> Void
    let onOpenAIInsight: () -> Void
    let onOpenArchive: () -> Void

    @State private var expandedLifeNodeYear: String? = nil
    @State private var is2023NodeExpanded = false
    @State private var showLifeRecordPage = false
    @State private var showLifeArchivePage = false
    @State private var showAIInsightPage = false
    @State private var showLifeTrackRecordSheet = false
    @State private var showLifeTrackSearch = false
    @State private var lifeTrackSearchText = ""

    var body: some View {
        AnyView(lifeTrackBody)
    }

    private var lifeTrackBody: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let rawH = geo.size.height
            let h = max(rawH, UIScreen.main.bounds.height)
            let s = MyWorldLifeTrackUI.scale(w, h)
            let canvasW = MyWorldLifeTrackUI.refW * s
            let canvasH = MyWorldLifeTrackUI.refH * s
            let ox = (w - canvasW) / 2
            let oy = (h - canvasH) / 2

            if w <= 1 || rawH <= 1 {
                Color.clear
                    .frame(width: max(w, 1), height: max(rawH, 1))
                    .allowsHitTesting(false)
            } else {
                ZStack(alignment: .topLeading) {
                newBackground(scale: s, width: w, height: h)

                ZStack(alignment: .topLeading) {
                    lifeTrackHeroAsset(scale: s)
                    newStatsPanel(scale: s)
                    newTimelineHeader(scale: s)
                    newLifeTimeline(scale: s)
                }
                .frame(width: canvasW, height: canvasH, alignment: .topLeading)
                .contentShape(Rectangle())
                .offset(x: ox, y: max(0, oy))

                if !showLifeRecordPage && !showLifeArchivePage && !showAIInsightPage {
                    newHeaderChrome(scale: s)
                        .offset(x: ox, y: max(0, oy))
                        .zIndex(40)
                }

                if showLifeRecordPage {
                    MyWorldLifeRecordPage(
                        onBack: { showLifeRecordPage = false },
                        onOpenAIInsight: {
                            showLifeRecordPage = false
                            showAIInsightPage = true
                        }
                    )
                        .frame(width: w, height: h)
                        .transition(.opacity)
                        .zIndex(20)
                }

                if showLifeArchivePage {
                    MyWorldLifeArchivePage(
                        onBack: { showLifeArchivePage = false },
                        onOpenTrack: { showLifeArchivePage = false },
                        onOpenRecord: {
                            showLifeArchivePage = false
                            showLifeRecordPage = true
                        },
                        onOpenAIInsight: {
                            showLifeArchivePage = false
                            showAIInsightPage = true
                        }
                    )
                        .frame(width: w, height: h)
                        .transition(.opacity)
                        .zIndex(25)
                }

                if showAIInsightPage {
                    MyWorldAIInsightPage(
                        onOpenTrack: { showAIInsightPage = false },
                        onOpenRecord: {
                            showAIInsightPage = false
                            showLifeRecordPage = true
                        },
                        onOpenArchive: {
                            showAIInsightPage = false
                            showLifeArchivePage = true
                        }
                    )
                    .frame(width: w, height: h)
                    .transition(.opacity)
                    .zIndex(30)
                }

                if showLifeTrackRecordSheet {
                    Color.black.opacity(0.32)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .onTapGesture { showLifeTrackRecordSheet = false }
                        .zIndex(80)

                    lifeTrackRecordSheet(scale: s)
                        .position(x: w / 2, y: h / 2)
                        .zIndex(90)
                }

                if showLifeTrackSearch {
                    Color.black.opacity(0.28)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .onTapGesture { showLifeTrackSearch = false }
                        .zIndex(82)

                    lifeTrackSearchOverlay(scale: s)
                        .position(x: w / 2, y: max(170 * s, geo.safeAreaInsets.top + 116 * s))
                        .zIndex(92)
                }
            }
            .frame(width: w, height: h)
            .overlay(StatusBarHiddenBridge(hidden: true).frame(width: 0, height: 0).allowsHitTesting(false))
            .overlay(alignment: .bottom) {
                if !showLifeRecordPage && !showLifeArchivePage && !showAIInsightPage {
                    newBottomNav(scale: s)
                        .padding(.bottom, max(18 * s, geo.safeAreaInsets.bottom + 8 * s))
                        .zIndex(10)
                }
            }
            .ignoresSafeArea()
            }
        }
    }

    private func toggleLifeNodeDetail(_ year: String) {
        expandedLifeNodeYear = expandedLifeNodeYear == year ? nil : year
    }

    private func newBackground(scale s: CGFloat, width: CGFloat, height: CGFloat) -> some View {
        ZStack(alignment: .top) {
            Color(red: 0.985, green: 0.975, blue: 0.945)

            LinearGradient(
                colors: [
                    Color(red: 0.80, green: 0.92, blue: 0.98),
                    Color(red: 0.90, green: 0.96, blue: 0.98),
                    Color(red: 0.985, green: 0.975, blue: 0.945)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(width: width, height: 430 * s)

        }
        .frame(width: width, height: height)
        .ignoresSafeArea()
    }

    private func lifeTrackHeroAsset(scale s: CGFloat) -> some View {
        let heroHeight = 337.34 * s
        let heroTopInset = 108 * s
        return topChromeCroppedImage("bc16", width: 853 * s, height: heroHeight, topCrop: 0 * s)
            .frame(width: 853 * s, height: heroHeight)
            .clipped()
            .position(x: 426.5 * s, y: heroHeight / 2 + heroTopInset)
    }

    private func newHeaderChrome(scale s: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            lifeTrackHeaderHotspot(scale: s, action: onBack)
                .position(x: 63 * s, y: 202 * s)
            lifeTrackHeaderHotspot(scale: s, action: { showLifeTrackSearch = true })
                .position(x: 700 * s, y: 202 * s)
            lifeTrackHeaderHotspot(scale: s, action: { showLifeTrackRecordSheet = true })
                .position(x: 790 * s, y: 202 * s)
        }
    }

    private func lifeTrackHeaderHotspot(scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Color.clear
                .frame(width: 78 * s, height: 78 * s)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }

    private func newHeroTitle(scale s: CGFloat) -> some View {
        VStack(alignment: .center, spacing: 26 * s) {
            Text("人生轨迹")
                .font(.custom("Songti SC", size: 64 * s).weight(.black))
                .foregroundStyle(MyWorldLifeTrackUI.ink)
            Text("沿着时间，记录你的人生旅程")
                .font(.system(size: 25 * s, weight: .medium))
                .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.66))
        }
        .frame(width: 520 * s, alignment: .center)
        .position(x: 426.5 * s, y: 232 * s)
    }

    private func newHeroIsland(scale s: CGFloat) -> some View {
        Color.clear
            .frame(width: 1 * s, height: 1 * s)
            .position(x: 618 * s, y: 245 * s)
    }

    private func newStatsPanel(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 24 * s) {
            HStack(spacing: 11 * s) {
                Text("人生概览")
                    .font(.custom("Songti SC", size: 32 * s).weight(.black))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
                Image(systemName: "info.circle")
                    .font(.system(size: 22 * s, weight: .medium))
                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.55))
            }
            .padding(.leading, 34 * s)

            HStack(spacing: 0) {
                newStatCell(icon: "calendar", value: "25", label: "人生年数", scale: s)
                newStatCell(icon: "flag", value: "28", label: "重要事件", scale: s)
                newStatCell(icon: "arrow.triangle.branch", value: "5", label: "人生转折点", scale: s)
                newStatCell(icon: "chart.bar", value: "3", label: "重要成就", scale: s)
            }
        }
        .padding(.top, 30 * s)
        .frame(width: 690 * s, height: 184 * s, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 26 * s, style: .continuous)
                .fill(Color.white.opacity(0.92))
                .shadow(color: Color.black.opacity(0.10), radius: 24 * s, y: 12 * s)
        )
        .position(x: 426.5 * s, y: 538 * s)
    }

    private func newStatCell(icon: String, value: String, label: String, scale s: CGFloat) -> some View {
        VStack(spacing: 8 * s) {
            HStack(alignment: .firstTextBaseline, spacing: 16 * s) {
            Image(systemName: icon)
                .font(.system(size: 30 * s, weight: .semibold))
                .foregroundStyle(MyWorldLifeTrackUI.ocean)
                    .frame(width: 42 * s, height: 42 * s)
                Text(value)
                    .font(.custom("Georgia", size: 44 * s).weight(.bold))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
            }
                Text(label)
                .font(.system(size: 16 * s, weight: .medium))
                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.74))
        }
        .frame(width: 162 * s, height: 90 * s, alignment: .center)
    }

    private func newStatDivider(scale s: CGFloat) -> some View {
        Rectangle()
            .fill(Color.white.opacity(0.16))
            .frame(width: 1 * s, height: 96 * s)
    }

    private func newTimelineHeader(scale s: CGFloat) -> some View {
        HStack(alignment: .center) {
            HStack(spacing: 11 * s) {
                Image(systemName: "wrench.and.screwdriver")
                    .font(.system(size: 27 * s, weight: .black))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
                Text("人生时间线")
                    .font(.custom("Songti SC", size: 32 * s).weight(.black))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
            }

            Spacer()

            HStack(spacing: 9 * s) {
                Text("筛选")
                    .font(.system(size: 23 * s, weight: .medium))
                Image(systemName: "line.3.horizontal.decrease")
                    .font(.system(size: 22 * s, weight: .regular))
            }
            .foregroundStyle(MyWorldLifeTrackUI.ink)
        }
        .frame(width: 746 * s, height: 48 * s)
        .position(x: 426.5 * s, y: 714 * s)
        .zIndex(3)
    }

    private func newLifeTimeline(scale s: CGFloat) -> some View {
        return ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Color(red: 0.76, green: 0.84, blue: 0.92).opacity(0.52))
                .frame(width: 2 * s, height: 778 * s)
                .position(x: 68 * s, y: 411 * s)

            VStack(spacing: 30 * s) {
                if expandedLifeNodeYear == "2001" {
                    expandedLifeNode(year: "2001", phase: "出生", image: "6eb", title: "出生于江西", subtitle: "在充满烟火气的小城里", tag: "人生起点", date: "2001.08.12", marker: .active, scale: s, action: { toggleLifeNodeDetail("2001") })
                } else {
                    lifeNodeCard(year: "2001", phase: "出生", image: "6eb", title: "出生于江西", subtitle: "在充满烟火气的小城里", tag: "人生起点", date: "2001.08.12", marker: .hollow, scale: s, action: { toggleLifeNodeDetail("2001") })
                }

                if expandedLifeNodeYear == "2023-school" {
                    expandedLifeNode(year: "2023", phase: "22岁", image: "517f", title: "考上大学", subtitle: "开启了全新生活的新篇章", tag: "成长阶段", date: "2023.09.01", marker: .active, scale: s, action: { toggleLifeNodeDetail("2023-school") })
                } else {
                    lifeNodeCard(year: "2023", phase: "22岁", image: "517f", title: "考上大学", subtitle: "开启了全新生活的新篇章", tag: "成长阶段", date: "2023.09.01", marker: .filled, scale: s, action: { toggleLifeNodeDetail("2023-school") })
                }

                if expandedLifeNodeYear == "2023" {
                    expandedLifeNode(year: "2023", phase: "22岁末", image: "e8e", title: "第一次独自旅行", subtitle: "重新认识了自己和世界", tag: "重要经历", date: "2023.12.25", marker: .active, scale: s, action: { toggleLifeNodeDetail("2023") })
                } else {
                    lifeNodeCard(year: "2023", phase: "22岁末", image: "e8e", title: "第一次独自旅行", subtitle: "重新认识了自己和世界", tag: "重要经历", date: "2023.12.25", marker: .active, scale: s, action: { toggleLifeNodeDetail("2023") })
                }

                if expandedLifeNodeYear == "2024" {
                    expandedLifeNode(year: "2024", phase: "23岁初", image: "3642", title: "开始工作", subtitle: "步入社会，全新起点", tag: "转折时刻", date: "2024.04.01", marker: .active, scale: s, action: { toggleLifeNodeDetail("2024") })
                } else {
                    lifeNodeCard(year: "2024", phase: "23岁初", image: "3642", title: "开始工作", subtitle: "步入社会，全新起点", tag: "转折时刻", date: "2024.04.01", marker: .hollow, scale: s, action: { toggleLifeNodeDetail("2024") })
                }

                if expandedLifeNodeYear == "2025" {
                    expandedLifeNode(year: "2025", phase: "24岁初", image: "d874", title: "开始做自己的产品", subtitle: "RMP Life OS 开发启动", tag: "蜕变阶段", date: "2025.02.20", marker: .active, scale: s, action: { toggleLifeNodeDetail("2025") })
                } else {
                    lifeNodeCard(year: "2025", phase: "24岁初", image: "d874", title: "开始做自己的产品", subtitle: "RMP Life OS 开发启动", tag: "蜕变阶段", date: "2025.02.20", marker: .hollow, scale: s, action: { toggleLifeNodeDetail("2025") })
                }
            }
            .position(x: 426.5 * s, y: 418 * s)
        }
        .frame(width: 815 * s, height: 842 * s)
        .position(x: 426.5 * s, y: 1186 * s)
    }

    private enum NewTimelineMarker {
        case hollow
        case filled
        case active
    }

    private func lifeNodeCard(year: String, phase: String, image: String, title: String, subtitle: String, tag: String, date: String, marker: NewTimelineMarker, scale s: CGFloat, action: (() -> Void)? = nil) -> some View {
        HStack(alignment: .top, spacing: 18 * s) {
            timelineYearColumn(year: year, phase: phase, marker: marker, scale: s)
            HStack(spacing: 20 * s) {
                newLifeThumbnailImage(image)
                    .frame(width: 154 * s, height: 108 * s)
                    .clipShape(RoundedRectangle(cornerRadius: 13 * s, style: .continuous))

                VStack(alignment: .leading, spacing: 13 * s) {
                    Text(title)
                        .font(.system(size: 30 * s, weight: .black))
                        .foregroundStyle(MyWorldLifeTrackUI.ink)
                    Text(subtitle)
                        .font(.system(size: 22 * s, weight: .medium))
                        .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.75))
                }
                .frame(width: 272 * s, alignment: .leading)

                VStack(alignment: .trailing, spacing: 17 * s) {
                    Text(tag)
                        .font(.system(size: 18 * s, weight: .bold))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 15 * s)
                        .frame(height: 30 * s)
                        .background(Capsule().fill(tagGradient(tag)))
                    Text(date)
                        .font(.system(size: 21 * s, weight: .medium))
                        .foregroundStyle(MyWorldLifeTrackUI.ink)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                .frame(width: 138 * s, alignment: .trailing)

                if let action {
                    Button(action: action) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 22 * s, weight: .bold))
                            .foregroundStyle(MyWorldLifeTrackUI.deepBlue.opacity(0.80))
                            .frame(width: 42 * s, height: 86 * s)
                    }
                    .buttonStyle(.plain)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 22 * s, weight: .bold))
                        .foregroundStyle(MyWorldLifeTrackUI.deepBlue.opacity(0.80))
                        .frame(width: 42 * s, height: 86 * s)
                }
            }
            .padding(.horizontal, 17 * s)
            .frame(width: 666 * s, height: 143 * s)
            .background(nodeCardBackground(scale: s))
        }
        .frame(width: 794 * s, height: 143 * s, alignment: .topLeading)
    }

    private func expandedLifeNode(year: String, phase: String, image: String, title: String, subtitle: String, tag: String, date: String, marker: NewTimelineMarker, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        HStack(alignment: .top, spacing: 18 * s) {
            timelineYearColumn(year: year, phase: phase, marker: marker, scale: s)
            VStack(spacing: 18 * s) {
                HStack(spacing: 20 * s) {
                    newLifeThumbnailImage(image)
                        .frame(width: 154 * s, height: 108 * s)
                        .clipShape(RoundedRectangle(cornerRadius: 13 * s, style: .continuous))

                    VStack(alignment: .leading, spacing: 13 * s) {
                        Text(title)
                            .font(.system(size: 30 * s, weight: .black))
                            .foregroundStyle(MyWorldLifeTrackUI.ink)
                        Text(subtitle)
                            .font(.system(size: 22 * s, weight: .medium))
                            .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.75))
                    }
                    .frame(width: 286 * s, alignment: .leading)

                    VStack(alignment: .trailing, spacing: 18 * s) {
                        Text(tag)
                            .font(.system(size: 18 * s, weight: .bold))
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 15 * s)
                            .frame(height: 30 * s)
                            .background(Capsule().fill(tagGradient(tag)))
                        HStack(spacing: 28 * s) {
                            Text(date)
                                .font(.system(size: 21 * s, weight: .medium))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                            Button(action: action) {
                                Image(systemName: "chevron.up")
                                    .font(.system(size: 18 * s, weight: .bold))
                                    .frame(width: 42 * s, height: 42 * s)
                            }
                            .buttonStyle(.plain)
                        }
                        .foregroundStyle(MyWorldLifeTrackUI.ink)
                    }
                    .frame(width: 138 * s, alignment: .trailing)
                }

                nodeDetailTable(scale: s)
            }
            .padding(.horizontal, 17 * s)
            .padding(.vertical, 18 * s)
            .frame(width: 666 * s, height: 414 * s, alignment: .top)
            .background(
                RoundedRectangle(cornerRadius: 23 * s, style: .continuous)
                    .fill(Color(red: 0.98, green: 0.995, blue: 1.0))
                    .overlay(RoundedRectangle(cornerRadius: 23 * s, style: .continuous).stroke(Color(red: 0.70, green: 0.88, blue: 0.96).opacity(0.70), lineWidth: 1 * s))
                    .shadow(color: MyWorldLifeTrackUI.deepBlue.opacity(0.10), radius: 13 * s, y: 6 * s)
            )
        }
        .frame(width: 794 * s, height: 414 * s, alignment: .topLeading)
    }

    private func nodeDetailTable(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12 * s) {
                Image(systemName: "doc.text")
                    .font(.system(size: 24 * s, weight: .semibold))
                Text("节点详情")
                    .font(.system(size: 24 * s, weight: .black))
            }
            .foregroundStyle(MyWorldLifeTrackUI.ocean)
            .padding(.horizontal, 22 * s)
            .frame(height: 58 * s, alignment: .leading)

            VStack(spacing: 0) {
                detailTableRow(label: "发生了什么", value: "因长期情绪低落与身心状态问题，选择退学回家休整。", scale: s)
                detailTableRow(label: "当时想法", value: "很迷茫，也有点害怕，但觉得自己必须停下来。", scale: s)
                detailTableRow(label: "我的选择", value: "主动向家人坦白，办理退学，回家专注修养和阅读。", scale: s)
                detailTableRow(label: "后来影响", value: "那是一段必要的空白期，让我重新听见自己。", scale: s)
                detailTableRow(label: "留下的东西", value: "阅读笔记、日记，对自我认知的新线索。", scale: s)
            }
            .padding(.horizontal, 16 * s)
            .padding(.bottom, 16 * s)
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: "water.waves")
                    .font(.system(size: 55 * s, weight: .light))
                    .foregroundStyle(MyWorldLifeTrackUI.ocean.opacity(0.16))
                    .offset(x: -14 * s, y: -8 * s)
            }
        }
        .frame(width: 626 * s, height: 244 * s, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
                .fill(Color(red: 0.97, green: 0.995, blue: 1.0))
                .overlay(RoundedRectangle(cornerRadius: 18 * s, style: .continuous).stroke(MyWorldLifeTrackUI.cardStroke.opacity(0.62), lineWidth: 1 * s))
        )
    }

    private func detailTableRow(label: String, value: String, scale s: CGFloat) -> some View {
        HStack(alignment: .center, spacing: 0) {
            Text(label)
                .font(.system(size: 20 * s, weight: .black))
                .foregroundStyle(MyWorldLifeTrackUI.ink)
                .frame(width: 132 * s, height: 38 * s, alignment: .leading)
                .padding(.leading, 14 * s)

            Rectangle()
                .fill(Color.black.opacity(0.08))
                .frame(width: 1 * s, height: 38 * s)

            Text(value)
                .font(.system(size: 19 * s, weight: .medium))
                .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.82))
                .lineLimit(1)
                .minimumScaleFactor(0.82)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 18 * s)
        }
        .frame(height: 38 * s)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.black.opacity(0.08))
                .frame(height: 1 * s)
        }
    }

    private func timelineYearColumn(year: String, phase: String, marker: NewTimelineMarker, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 16 * s) {
            Circle()
                .fill(marker == .filled ? Color(red: 0.76, green: 0.84, blue: 0.93) : Color.white.opacity(0.94))
                .frame(width: 22 * s, height: 22 * s)
                .overlay(Circle().stroke(Color(red: 0.82, green: 0.89, blue: 0.96), lineWidth: 3 * s))
                .offset(x: 13 * s)

            Text(year)
                .font(.system(size: 31 * s, weight: .black))
                .foregroundStyle(MyWorldLifeTrackUI.deepBlue)
            Text(phase)
                .font(.system(size: 20 * s, weight: .bold))
                .foregroundStyle(MyWorldLifeTrackUI.deepBlue.opacity(0.85))
                .lineLimit(1)
        }
        .frame(width: 110 * s, alignment: .topLeading)
        .padding(.top, marker == .active ? -2 * s : 20 * s)
    }

    private func detailPill(icon: String, text: String, scale s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            Image(systemName: icon)
                .font(.system(size: 16 * s, weight: .bold))
            Text(text)
                .font(.system(size: 15 * s, weight: .bold))
        }
        .foregroundStyle(Color(red: 0.49, green: 0.30, blue: 0.06))
        .padding(.horizontal, 17 * s)
        .frame(height: 36 * s)
        .background(Capsule().fill(Color(red: 1.0, green: 0.93, blue: 0.76).opacity(0.62)))
    }

    private func tagGradient(_ tag: String) -> LinearGradient {
        switch tag {
        case "成长阶段":
            return LinearGradient(colors: [Color(red: 0.61, green: 0.86, blue: 0.68), Color(red: 0.30, green: 0.73, blue: 0.48)], startPoint: .leading, endPoint: .trailing)
        case "探索阶段", "转折时刻":
            return LinearGradient(colors: [Color(red: 0.68, green: 0.40, blue: 0.96), Color(red: 0.36, green: 0.59, blue: 0.96)], startPoint: .leading, endPoint: .trailing)
        case "创造阶段", "蜕变阶段":
            return LinearGradient(colors: [Color(red: 0.17, green: 0.66, blue: 0.91), Color(red: 0.37, green: 0.50, blue: 0.95)], startPoint: .leading, endPoint: .trailing)
        case "重要经历":
            return LinearGradient(colors: [Color(red: 0.39, green: 0.66, blue: 0.97), Color(red: 0.30, green: 0.55, blue: 0.92)], startPoint: .leading, endPoint: .trailing)
        default:
            return LinearGradient(colors: [Color(red: 0.40, green: 0.76, blue: 0.98), Color(red: 0.28, green: 0.51, blue: 0.92)], startPoint: .leading, endPoint: .trailing)
        }
    }

    private func nodeCardBackground(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
            .fill(Color(red: 0.98, green: 0.995, blue: 1.0))
            .overlay(RoundedRectangle(cornerRadius: 22 * s, style: .continuous).stroke(Color.white.opacity(0.92), lineWidth: 1 * s))
            .shadow(color: MyWorldLifeTrackUI.deepBlue.opacity(0.10), radius: 11 * s, y: 5 * s)
    }

    private func newBottomNav(scale s: CGFloat) -> some View {
        HStack(spacing: 52 * s) {
            lifeTrackNavItem(asset: "7a74", title: "人生轨迹", selected: true, scale: s, action: {})
            lifeTrackNavItem(asset: "abd4e", title: "人生记录", selected: false, scale: s, action: { showLifeRecordPage = true })
            lifeTrackNavItem(asset: "0b0", title: "AI洞察", selected: false, scale: s, action: { showAIInsightPage = true })
            lifeTrackNavItem(asset: "0256", title: "人生档案", selected: false, scale: s, action: { showLifeArchivePage = true })
        }
        .frame(width: 813 * s, height: 124 * s)
        .background(
            RoundedRectangle(cornerRadius: 38 * s, style: .continuous)
                .fill(Color.white.opacity(0.82))
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 38 * s, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 38 * s, style: .continuous).stroke(Color.white.opacity(0.74), lineWidth: 1 * s))
                .shadow(color: MyWorldLifeTrackUI.deepBlue.opacity(0.14), radius: 20 * s, y: 8 * s)
        )
    }

    private func lifeTrackNavItem(asset: String, title: String, selected: Bool, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6 * s) {
                newLifeAssetImage(asset)
                    .frame(width: 58 * s, height: 58 * s)
                    .opacity(selected ? 1 : 0.64)
                    .shadow(color: selected ? Color.blue.opacity(0.30) : Color.clear, radius: 9 * s, y: 4 * s)
                Text(title)
                    .font(.system(size: 25 * s, weight: selected ? .black : .semibold))
                    .foregroundStyle(selected ? Color(red: 0.05, green: 0.45, blue: 0.85) : MyWorldLifeTrackUI.ink.opacity(0.84))
            }
            .frame(width: 132 * s, height: 98 * s)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func lifeTrackRecordSheet(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 28 * s) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 9 * s) {
                    Text("今天想记录什么？")
                        .font(.system(size: 34 * s, weight: .black))
                        .foregroundStyle(MyWorldLifeTrackUI.ink)
                    Text("选择一种类型，沉淀此刻的自己")
                        .font(.system(size: 22 * s, weight: .semibold))
                        .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.58))
                }
                Spacer()
                Button(action: { showLifeTrackRecordSheet = false }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 20 * s, weight: .black))
                        .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.58))
                        .frame(width: 48 * s, height: 48 * s)
                        .background(Circle().fill(Color.black.opacity(0.05)))
                }
                .buttonStyle(.plain)
            }

            VStack(spacing: 12 * s) {
                lifeTrackRecordOption(icon: "sparkle.magnifyingglass", title: "人生节点", subtitle: "记录改变你的重要经历", tint: Color(red: 0.36, green: 0.55, blue: 0.86), scale: s)
                lifeTrackRecordOption(icon: "lightbulb", title: "思想变化", subtitle: "记录你改变的想法", tint: Color(red: 0.96, green: 0.62, blue: 0.10), scale: s)
                lifeTrackRecordOption(icon: "safari", title: "关键选择", subtitle: "记录影响方向的决定", tint: Color(red: 0.36, green: 0.42, blue: 0.60), scale: s)
                lifeTrackRecordOption(icon: "person.2", title: "重要关系", subtitle: "记录影响你的人", tint: Color(red: 0.20, green: 0.64, blue: 0.51), scale: s)
                lifeTrackRecordOption(icon: "trophy", title: "人生作品", subtitle: "记录你留下的东西", tint: Color(red: 0.95, green: 0.61, blue: 0.08), scale: s)
            }
        }
        .padding(34 * s)
        .frame(width: 700 * s, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 28 * s, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .shadow(color: Color.black.opacity(0.18), radius: 28 * s, y: 12 * s)
        )
    }

    private func lifeTrackRecordOption(icon: String, title: String, subtitle: String, tint: Color, scale s: CGFloat) -> some View {
        Button(action: { showLifeTrackRecordSheet = false }) {
            HStack(spacing: 18 * s) {
                Image(systemName: icon)
                    .font(.system(size: 27 * s, weight: .black))
                    .foregroundStyle(tint)
                    .frame(width: 58 * s, height: 58 * s)
                    .background(RoundedRectangle(cornerRadius: 14 * s, style: .continuous).fill(tint.opacity(0.12)))
                VStack(alignment: .leading, spacing: 7 * s) {
                    Text(title)
                        .font(.system(size: 25 * s, weight: .black))
                        .foregroundStyle(MyWorldLifeTrackUI.ink)
                    Text(subtitle)
                        .font(.system(size: 20 * s, weight: .semibold))
                        .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.56))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 18 * s, weight: .black))
                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.26))
            }
            .padding(.horizontal, 18 * s)
            .frame(width: 632 * s, height: 84 * s)
            .background(RoundedRectangle(cornerRadius: 16 * s, style: .continuous).fill(Color.black.opacity(0.025)))
        }
        .buttonStyle(.plain)
    }

    private func lifeTrackSearchOverlay(scale s: CGFloat) -> some View {
        HStack(spacing: 15 * s) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 25 * s, weight: .bold))
                .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.58))
            TextField("搜索人生节点、事件、年份", text: $lifeTrackSearchText)
                .font(.system(size: 24 * s, weight: .semibold))
                .textInputAutocapitalization(.never)
            Button(action: {
                lifeTrackSearchText = ""
                showLifeTrackSearch = false
            }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 28 * s, weight: .bold))
                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.30))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 24 * s)
        .frame(width: 720 * s, height: 72 * s)
        .background(
            RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                .fill(Color.white.opacity(0.96))
                .shadow(color: Color.black.opacity(0.14), radius: 18 * s, y: 8 * s)
        )
    }

    private func newCircleButton(systemName: String, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 34 * s, weight: .regular))
                .foregroundStyle(MyWorldLifeTrackUI.ink)
                .frame(width: 64 * s, height: 64 * s)
                .background(
                    Circle()
                        .fill(Color.white.opacity(0.46))
                        .shadow(color: Color.black.opacity(0.08), radius: 9 * s, y: 4 * s)
                )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func newLifeAssetImage(_ asset: String) -> some View {
        switch asset {
        case "724c":
            Image("724c").renderingMode(.original).resizable().scaledToFit()
        case "ed66":
            Image("ed66").renderingMode(.original).resizable().scaledToFit()
        case "fcfcd":
            Image("fcfcd").renderingMode(.original).resizable().scaledToFit()
        case "7e63":
            Image("7e63").renderingMode(.original).resizable().scaledToFit()
        case "7a74":
            Image("7a74").renderingMode(.original).resizable().scaledToFit()
        case "abd4e":
            Image("abd4e").renderingMode(.original).resizable().scaledToFit()
        case "0b0":
            Image("0b0").renderingMode(.original).resizable().scaledToFit()
        case "0256":
            Image("0256").renderingMode(.original).resizable().scaledToFit()
        default:
            Image(asset).renderingMode(.original).resizable().scaledToFit()
        }
    }

    @ViewBuilder
    private func newLifeThumbnailImage(_ image: String) -> some View {
        switch image {
        case "6eb":
            Image("6eb").renderingMode(.original).resizable().scaledToFill()
        case "517f":
            Image("517f").renderingMode(.original).resizable().scaledToFill()
        case "e8e":
            Image("e8e").renderingMode(.original).resizable().scaledToFill()
        case "3642":
            Image("3642").renderingMode(.original).resizable().scaledToFill()
        case "d874":
            Image("d874").renderingMode(.original).resizable().scaledToFill()
        default:
            Image(image).renderingMode(.original).resizable().scaledToFill()
        }
    }

    private func heroTitle(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 18 * s) {
            Text("人生轨迹")
                .font(.custom("Songti SC", size: 71 * s).weight(.black))
                .foregroundStyle(Color.white)
                .shadow(color: MyWorldLifeTrackUI.ink.opacity(0.26), radius: 5 * s, y: 3 * s)
            Text("沿着时间，看见自己如何成为现在的自己")
                .font(.system(size: 25 * s, weight: .medium))
                .foregroundStyle(Color.white)
                .shadow(color: MyWorldLifeTrackUI.ink.opacity(0.24), radius: 4 * s, y: 2 * s)
        }
        .frame(width: 730 * s, alignment: .leading)
        .position(x: 419 * s, y: 244 * s)
    }

    private func overviewCard(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 16 * s) {
            HStack(spacing: 11 * s) {
                Text("人生概览")
                    .font(.custom("Songti SC", size: 32 * s).weight(.black))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
                Image(systemName: "info.circle")
                    .font(.system(size: 22 * s, weight: .medium))
                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.55))
            }
            .padding(.leading, 39 * s)

            HStack(spacing: 0) {
                statCell(icon: "calendar", value: "25", label: "年人生", scale: s)
                statCell(icon: "flag", value: "28", label: "个人生节点", scale: s)
                statCell(icon: "arrow.triangle.branch", value: "5", label: "关键里程碑", scale: s)
                statCell(icon: "books.vertical", value: "3", label: "个作品沉淀", scale: s)
            }
        }
        .padding(.top, 22 * s)
        .frame(width: 766 * s, height: 194 * s, alignment: .topLeading)
        .background(glassCard(cornerRadius: 24, scale: s))
    }

    private func statCell(icon: String, value: String, label: String, scale s: CGFloat) -> some View {
        HStack(spacing: 14 * s) {
            Image(systemName: icon)
                .font(.system(size: 30 * s, weight: .semibold))
                .foregroundStyle(MyWorldLifeTrackUI.ocean)
                .frame(width: 48 * s, height: 48 * s)
                .background(Circle().fill(Color.white.opacity(0.60)))
            VStack(alignment: .leading, spacing: 6 * s) {
                Text(value)
                    .font(.custom("Georgia", size: 44 * s).weight(.bold))
                    .foregroundStyle(MyWorldLifeTrackUI.ink)
                Text(label)
                    .font(.system(size: 17 * s, weight: .medium))
                    .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.74))
            }
        }
        .padding(.leading, 28 * s)
        .frame(width: 186 * s, height: 84 * s, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
                .fill(Color.white.opacity(0.34))
                .overlay(RoundedRectangle(cornerRadius: 18 * s, style: .continuous).stroke(Color.white.opacity(0.45), lineWidth: 1 * s))
        )
    }

    private func sectionTitle(_ title: String, scale s: CGFloat) -> some View {
        HStack(spacing: 12 * s) {
            Image(systemName: "sparkle")
                .font(.system(size: 24 * s, weight: .black))
                .foregroundStyle(MyWorldLifeTrackUI.ocean)
            Text(title)
                .font(.custom("Songti SC", size: 31 * s).weight(.black))
                .foregroundStyle(MyWorldLifeTrackUI.ink)
        }
    }

    private func chapterTabs(scale s: CGFloat) -> some View {
        HStack(spacing: 12 * s) {
            chapterChip(icon: "leaf", title: "成长", selected: true, scale: s, action: {})
            chapterChip(icon: "graduationcap", title: "求学", selected: false, scale: s, action: {})
            chapterChip(icon: "arrow.left.arrow.right", title: "转折", selected: false, scale: s, action: {})
            chapterChip(icon: "sprout", title: "重建", selected: false, scale: s, action: {})
            chapterChip(icon: "star", title: "创造", selected: false, scale: s, action: {})
        }
    }

    private func chapterChip(icon: String, title: String, selected: Bool, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14 * s) {
                Image(systemName: icon)
                    .font(.system(size: 29 * s, weight: .semibold))
                Text(title)
                    .font(.system(size: 24 * s, weight: .bold))
            }
            .foregroundStyle(selected ? Color.white : MyWorldLifeTrackUI.ink)
            .frame(width: selected ? 164 * s : 146 * s, height: 72 * s)
            .background(
                Capsule()
                    .fill(selected ? MyWorldLifeTrackUI.ocean : Color.white.opacity(0.82))
                    .shadow(color: selected ? MyWorldLifeTrackUI.ocean.opacity(0.32) : Color.black.opacity(0.06), radius: 10 * s, y: 5 * s)
            )
        }
        .buttonStyle(.plain)
    }

    private func timeline(scale s: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(MyWorldLifeTrackUI.ocean.opacity(0.50))
                .frame(width: 3 * s, height: 650 * s)
                .position(x: 38 * s, y: 330 * s)

            VStack(spacing: 12 * s) {
                timelineRow(year: "2001", title: "出生于江西", expanded: false, active: false, scale: s)
                timelineRow(year: "2019", title: "考上大学", expanded: false, active: false, scale: s)
                timelineRow(year: "2023", title: "退学回家修养", expanded: is2023NodeExpanded, active: true, scale: s, action: { is2023NodeExpanded.toggle() })
                timelineRow(year: "2024", title: "开始工作", expanded: false, active: false, scale: s)
                timelineRow(year: "2025", title: "开始做自己的产品", expanded: false, active: false, scale: s)
            }
            .position(x: 427 * s, y: 330 * s)

            VStack(spacing: 47 * s) {
                ForEach(0..<5, id: \.self) { index in
                    Circle()
                        .fill(index == 2 ? MyWorldLifeTrackUI.ocean : MyWorldLifeTrackUI.softBlue)
                        .frame(width: index == 2 ? 34 * s : 23 * s, height: index == 2 ? 34 * s : 23 * s)
                        .overlay(Circle().stroke(MyWorldLifeTrackUI.ocean.opacity(0.72), lineWidth: 4 * s))
                }
            }
            .position(x: 38 * s, y: 331 * s)
        }
        .frame(width: 760 * s, height: 704 * s)
    }

    private func timelineRow(year: String, title: String, expanded: Bool, active: Bool, scale s: CGFloat, action: (() -> Void)? = nil) -> some View {
        VStack(spacing: 0) {
            Button(action: { action?() }) {
                HStack(spacing: 26 * s) {
                    Text(year)
                        .font(.system(size: 26 * s, weight: .bold))
                        .foregroundStyle(MyWorldLifeTrackUI.ocean)
                        .frame(width: 100 * s, alignment: .leading)
                    Rectangle()
                        .fill(Color.black.opacity(0.06))
                        .frame(width: 1 * s, height: 34 * s)
                    Text(title)
                        .font(.system(size: 22 * s, weight: .medium))
                        .foregroundStyle(MyWorldLifeTrackUI.ink)
                    Spacer()
                    Image(systemName: expanded ? "chevron.up" : "chevron.right")
                        .font(.system(size: 20 * s, weight: .bold))
                        .foregroundStyle(expanded ? MyWorldLifeTrackUI.ocean : Color.gray)
                }
                .padding(.horizontal, 24 * s)
                .frame(width: 690 * s, height: 60 * s)
            }
            .buttonStyle(.plain)

            if expanded {
                detailPanel(scale: s)
                    .padding(.top, 12 * s)
            }
        }
        .frame(width: 690 * s, height: expanded ? 357 * s : 60 * s, alignment: .top)
    }

    private func detailPanel(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 14 * s) {
            HStack(spacing: 10 * s) {
                Image(systemName: "doc.text")
                    .font(.system(size: 25 * s, weight: .semibold))
                Text("节点详情")
                    .font(.system(size: 25 * s, weight: .bold))
            }
            .foregroundStyle(MyWorldLifeTrackUI.ocean)

            VStack(spacing: 0) {
                detailLine(label: "发生了什么", value: "因长期情绪低落与身心状态问题，选择退学回家休整。", scale: s)
                detailLine(label: "当时想法", value: "很迷茫，也有点害怕，但觉得自己必须停下来。", scale: s)
                detailLine(label: "我的选择", value: "主动向家人坦白，办理退学，回家专注修养和阅读。", scale: s)
                detailLine(label: "后来影响", value: "那是一段必要的空白期，让我重新听见自己。", scale: s)
                detailLine(label: "留下的东西", value: "阅读笔记、日记，对自我认知的新线索。", scale: s)
            }
            .background(Color.white.opacity(0.50))
            .clipShape(RoundedRectangle(cornerRadius: 10 * s, style: .continuous))
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: "water.waves")
                    .font(.system(size: 63 * s, weight: .light))
                    .foregroundStyle(MyWorldLifeTrackUI.ocean.opacity(0.18))
                    .offset(x: -12 * s, y: -4 * s)
            }
        }
        .padding(.horizontal, 24 * s)
        .padding(.vertical, 16 * s)
        .frame(width: 650 * s, height: 270 * s, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 15 * s, style: .continuous)
                .fill(MyWorldLifeTrackUI.softBlue.opacity(0.62))
                .overlay(RoundedRectangle(cornerRadius: 15 * s, style: .continuous).stroke(MyWorldLifeTrackUI.cardStroke.opacity(0.70), lineWidth: 1 * s))
        )
    }

    private func detailLine(label: String, value: String, scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 16 * s) {
            Text(label)
                .font(.system(size: 20 * s, weight: .black))
                .foregroundStyle(MyWorldLifeTrackUI.ink)
                .frame(width: 104 * s, alignment: .leading)
            Rectangle()
                .fill(Color.black.opacity(0.08))
                .frame(width: 1 * s)
            Text(value)
                .font(.system(size: 19 * s, weight: .medium))
                .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.82))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14 * s)
        .frame(height: 42 * s)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.black.opacity(0.08))
                .frame(height: 1 * s)
        }
    }

    private func recentRecord(title: String, icon: String, scale s: CGFloat) -> some View {
        HStack(spacing: 16 * s) {
            Image(systemName: icon)
                .font(.system(size: 34 * s, weight: .semibold))
                .foregroundStyle(MyWorldLifeTrackUI.ocean)
                .frame(width: 72 * s, height: 72 * s)
                .background(Circle().fill(MyWorldLifeTrackUI.softBlue.opacity(0.90)))
            Text(title)
                .font(.system(size: 22 * s, weight: .bold))
                .foregroundStyle(MyWorldLifeTrackUI.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 22 * s, weight: .bold))
                .foregroundStyle(MyWorldLifeTrackUI.ink.opacity(0.50))
        }
        .padding(.horizontal, 22 * s)
        .frame(width: 368 * s, height: 102 * s)
        .background(glassCard(cornerRadius: 14, scale: s))
    }

    private func bottomLifeTrackNav(scale s: CGFloat) -> some View {
        HStack(spacing: 54 * s) {
            lifeTrackNavItem(icon: "safari", title: "人生轨迹", selected: true, scale: s, action: {})
            lifeTrackNavItem(icon: "book.closed", title: "人生记录", selected: false, scale: s, action: { showLifeRecordPage = true })
            lifeTrackNavItem(icon: "sparkles", title: "AI洞察", selected: false, scale: s, action: onOpenAIInsight)
            lifeTrackNavItem(icon: "shippingbox", title: "人生档案", selected: false, scale: s, action: onOpenArchive)
        }
        .frame(width: 822 * s, height: 118 * s)
        .background(
            RoundedRectangle(cornerRadius: 38 * s, style: .continuous)
                .fill(Color.white.opacity(0.76))
                .overlay(RoundedRectangle(cornerRadius: 38 * s, style: .continuous).stroke(Color.white.opacity(0.70), lineWidth: 1 * s))
                .shadow(color: MyWorldLifeTrackUI.ocean.opacity(0.18), radius: 16 * s, y: 5 * s)
        )
    }

    private func lifeTrackNavItem(icon: String, title: String, selected: Bool, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7 * s) {
                Image(systemName: icon)
                    .font(.system(size: 38 * s, weight: .semibold))
                    .foregroundStyle(selected ? MyWorldLifeTrackUI.ocean : MyWorldLifeTrackUI.ink.opacity(0.70))
                    .frame(width: 72 * s, height: 54 * s)
                Text(title)
                    .font(.system(size: 19 * s, weight: selected ? .black : .medium))
                    .foregroundStyle(selected ? MyWorldLifeTrackUI.ocean : MyWorldLifeTrackUI.ink)
            }
            .frame(width: 132 * s, height: 92 * s)
        }
        .buttonStyle(.plain)
    }

    private func circleIconButton(systemName: String, size: CGFloat, iconSize: CGFloat, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: iconSize * s, weight: .medium))
                .foregroundStyle(MyWorldLifeTrackUI.ink)
                .frame(width: size * s, height: size * s)
                .background(Circle().fill(Color.white.opacity(0.82)))
                .shadow(color: Color.black.opacity(0.10), radius: 8 * s, y: 4 * s)
        }
        .buttonStyle(.plain)
    }

    private func glassCard(cornerRadius: CGFloat, scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius * s, style: .continuous)
            .fill(Color.white.opacity(0.78))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius * s, style: .continuous).stroke(Color.white.opacity(0.70), lineWidth: 1 * s))
            .shadow(color: MyWorldLifeTrackUI.ocean.opacity(0.12), radius: 13 * s, y: 5 * s)
    }

    private func contentMist(scale s: CGFloat) -> some View {
        Rectangle()
            .fill(Color(red: 0.92, green: 0.98, blue: 1.0).opacity(0.88))
            .frame(width: 863 * s, height: 1050 * s)
            .blur(radius: 30 * s)
    }
}

private struct MyWorldLifeRecordPage: View {
    let onBack: () -> Void
    let onOpenAIInsight: () -> Void

    private enum RecordViewMode {
        case timeline
        case month
        case map
    }

    @State private var selectedRecordViewMode: RecordViewMode? = nil
    @State private var showRecordTimelinePage = false
    @State private var showLifeArchivePage = false
    @State private var showRecordTypeSheet = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = max(geo.size.height, UIScreen.main.bounds.height)
            let s = min(w / 853, h / 1844)
            let canvasW = 853 * s
            let canvasH = 1580 * s
            let ox = (w - canvasW) / 2
            let oy = (h - canvasH) / 2
            let navBottomPadding = max(18 * s, geo.safeAreaInsets.bottom + 8 * s)
            let recordHeaderVerticalOffset = 140 * s
            let recordContentAdditionalOffset = 50 * s
            let recordModuleGap = 34 * s
            let recordTypePanelHeight = 326 * s
            let recordStatsHeight = 146 * s
            let recordCategoryHeight = 514 * s
            let recordViewHeight = 214 * s
            let recordTypePanelY = 314 * s
            let recordStatsY = recordTypePanelY + recordTypePanelHeight / 2 + recordModuleGap + recordStatsHeight / 2
            let recordCategoryY = recordStatsY + recordStatsHeight / 2 + recordModuleGap + recordCategoryHeight / 2
            let recordViewY = recordCategoryY + recordCategoryHeight / 2 + recordModuleGap + recordViewHeight / 2

            ZStack(alignment: .topLeading) {
                recordLibraryBackground(scale: s, width: w, height: h, verticalOffset: recordHeaderVerticalOffset)

                ScrollView(.vertical, showsIndicators: false) {
                    ZStack(alignment: .topLeading) {
                        recordTypePanel(height: recordTypePanelHeight, scale: s)
                            .position(x: 426.5 * s, y: recordTypePanelY)
                        recordLibraryStats(height: recordStatsHeight, scale: s)
                            .position(x: 426.5 * s, y: recordStatsY)
                        recordCategoryPanel(height: recordCategoryHeight, scale: s)
                            .position(x: 426.5 * s, y: recordCategoryY)
                        recordViewPanel(height: recordViewHeight, scale: s)
                            .position(x: 426.5 * s, y: recordViewY)
                    }
                    .frame(width: 853 * s, height: 1844 * s + recordHeaderVerticalOffset + recordContentAdditionalOffset)
                    .offset(x: ox, y: oy + recordHeaderVerticalOffset + recordContentAdditionalOffset)
                }
                .frame(width: w, height: h)

                if !showRecordTimelinePage && !showLifeArchivePage {
                    recordLibraryBackButton(scale: s, action: onBack)
                        .position(x: max(54 * s, geo.safeAreaInsets.leading + 36 * s), y: max(94 * s, geo.safeAreaInsets.top + 72 * s) + recordHeaderVerticalOffset)
                        .zIndex(70)
                        .allowsHitTesting(true)

                    recordLibraryTopRightPlusButton(scale: s)
                        .position(x: w - max(72 * s, geo.safeAreaInsets.trailing + 58 * s), y: max(94 * s, geo.safeAreaInsets.top + 72 * s) + recordHeaderVerticalOffset)
                        .zIndex(70)
                        .allowsHitTesting(true)
                }

                if showRecordTimelinePage {
                    MyWorldRecordTimelinePage(onBack: { showRecordTimelinePage = false })
                        .frame(width: w, height: h)
                        .transition(.opacity)
                        .zIndex(30)
                }

                if showLifeArchivePage {
                    MyWorldLifeArchivePage(
                        onBack: { showLifeArchivePage = false },
                        onOpenTrack: {
                            showLifeArchivePage = false
                            onBack()
                        },
                        onOpenRecord: { showLifeArchivePage = false },
                        onOpenAIInsight: onOpenAIInsight
                    )
                        .frame(width: w, height: h)
                        .transition(.opacity)
                        .zIndex(35)
                }

                if !showRecordTimelinePage && !showLifeArchivePage {
                    recordLibraryBottomNav(scale: s)
                        .position(x: w / 2, y: h - navBottomPadding - 62 * s)
                        .zIndex(50)
                        .allowsHitTesting(true)
                }

                if showRecordTypeSheet {
                    Color.black.opacity(0.34)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .onTapGesture { showRecordTypeSheet = false }
                        .zIndex(80)

                    recordTypeSheet(scale: s)
                        .position(x: w / 2, y: h / 2)
                        .zIndex(90)
                }
            }
            .frame(width: w, height: h)
            .ignoresSafeArea()
        }
    }

    private func recordLibraryBackground(scale s: CGFloat, width: CGFloat, height: CGFloat, verticalOffset: CGFloat) -> some View {
        let islandSkyBlue = Color(red: 0.852, green: 0.928, blue: 0.982)

        return ZStack(alignment: .top) {
            Color(red: 0.985, green: 0.975, blue: 0.945)
                .frame(width: width, height: height)

            Rectangle()
                .fill(islandSkyBlue)
                .frame(width: width, height: verticalOffset + 4 * s)

            topChromeCroppedImage("39f1", width: width, height: width * 790 / 1991, topCrop: 0)
                .offset(y: verticalOffset)
        }
        .frame(width: width, height: height, alignment: .top)
        .ignoresSafeArea()
    }

    private func recordLibraryBackButton(scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Color.clear
                .frame(width: max(44, 72 * s), height: max(44, 72 * s))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("返回")
    }

    private func recordLibraryTopRightPlusButton(scale s: CGFloat) -> some View {
        Button(action: { showRecordTypeSheet = true }) {
            Color.clear
                .frame(width: max(44, 101 * s), height: max(44, 101 * s))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("新增记录")
        .contentShape(Circle())
    }

    private func recordTypeSheet(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 30 * s) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 10 * s) {
                    Text("今天想记录什么？")
                        .font(.system(size: 34 * s, weight: .black))
                        .foregroundStyle(Color.black.opacity(0.90))
                    Text("选择一种记录类型，留下这一刻。")
                        .font(.system(size: 21 * s, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.52))
                }
                Spacer()
                Button(action: { showRecordTypeSheet = false }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 20 * s, weight: .black))
                        .foregroundStyle(Color.black.opacity(0.54))
                        .frame(width: 48 * s, height: 48 * s)
                        .background(Circle().fill(Color.black.opacity(0.05)))
                }
                .buttonStyle(.plain)
            }

            VStack(spacing: 18 * s) {
                recordTypeSheetOption(icon: "star.fill", title: "人生节点", subtitle: "记录改变你的重要经历", tint: Color(red: 0.95, green: 0.66, blue: 0.12), scale: s)
                recordTypeSheetOption(icon: "lightbulb.fill", title: "思想变化", subtitle: "记录你改变的想法", tint: Color(red: 0.90, green: 0.60, blue: 0.12), scale: s)
                recordTypeSheetOption(icon: "safari.fill", title: "关键选择", subtitle: "记录影响方向的决定", tint: Color(red: 0.32, green: 0.42, blue: 0.70), scale: s)
                recordTypeSheetOption(icon: "person.2.fill", title: "重要关系", subtitle: "记录影响你的人", tint: Color(red: 0.20, green: 0.62, blue: 0.50), scale: s)
                recordTypeSheetOption(icon: "trophy.fill", title: "人生作品", subtitle: "记录你留下的东西", tint: Color(red: 0.90, green: 0.58, blue: 0.14), scale: s)
            }
        }
        .padding(34 * s)
        .frame(width: 700 * s, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 26 * s, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.20), radius: 24 * s, y: 12 * s)
        )
    }

    private func recordTypeSheetOption(icon: String, title: String, subtitle: String, tint: Color, scale s: CGFloat) -> some View {
        HStack(spacing: 22 * s) {
            Image(systemName: icon)
                .font(.system(size: 27 * s, weight: .black))
                .foregroundStyle(tint)
                .frame(width: 58 * s, height: 58 * s)
                .background(RoundedRectangle(cornerRadius: 14 * s, style: .continuous).fill(tint.opacity(0.12)))

            VStack(alignment: .leading, spacing: 7 * s) {
                Text(title)
                    .font(.system(size: 25 * s, weight: .black))
                    .foregroundStyle(Color.black.opacity(0.88))
                Text(subtitle)
                    .font(.system(size: 20 * s, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.52))
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 18 * s, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.28))
        }
        .padding(.horizontal, 18 * s)
        .frame(width: 632 * s, height: 84 * s)
        .background(
            RoundedRectangle(cornerRadius: 16 * s, style: .continuous)
                .fill(Color.black.opacity(0.025))
        )
    }

    private func recordTypePanel(height recordTypePanelHeight: CGFloat, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 30 * s) {
            VStack(alignment: .leading, spacing: 14 * s) {
                Text("今天想记录什么？")
                    .font(.system(size: 36 * s, weight: .black))
                    .foregroundStyle(Color.black.opacity(0.86))
                Text("记录此刻，沉淀未来的自己")
                    .font(.system(size: 25 * s, weight: .bold))
                    .foregroundStyle(Color.gray.opacity(0.86))
            }

            HStack(spacing: 36 * s) {
                recordLibraryType(icon: "star.bubble", title: "人生节点", tint: Color(red: 0.34, green: 0.38, blue: 0.48), scale: s)
                recordLibraryType(icon: "lightbulb", title: "思想变化", tint: Color(red: 0.87, green: 0.58, blue: 0.13), scale: s)
                recordLibraryType(icon: "safari", title: "关键选择", tint: Color(red: 0.35, green: 0.38, blue: 0.50), scale: s)
                recordLibraryType(icon: "person.2", title: "重要关系", tint: Color(red: 0.18, green: 0.62, blue: 0.49), scale: s)
                recordLibraryType(icon: "trophy", title: "人生作品", tint: Color(red: 0.88, green: 0.63, blue: 0.15), scale: s)
            }
        }
        .padding(.leading, 43 * s)
        .padding(.top, 32 * s)
        .frame(width: 760 * s, height: recordTypePanelHeight, alignment: .topLeading)
        .background(recordWhiteCard(cornerRadius: 25, scale: s))
    }

    private func recordLibraryType(icon: String, title: String, tint: Color, scale s: CGFloat) -> some View {
        VStack(spacing: 13 * s) {
            Image(systemName: icon)
                .font(.system(size: 42 * s, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 88 * s, height: 88 * s)
                .background(
                    RoundedRectangle(cornerRadius: 17 * s, style: .continuous)
                        .fill(tint.opacity(0.08))
                )
            Text(title)
                .font(.system(size: 24 * s, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.72))
                .lineLimit(1)
                .minimumScaleFactor(0.76)
        }
        .frame(width: 110 * s)
    }

    private func recordLibraryStats(height recordStatsHeight: CGFloat, scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            recordLibraryStatus(label: "记录天数", value: "429", unit: "天", selected: false, scale: s)
            recordLibraryDivider(scale: s)
            recordLibraryStatus(label: "记录数量", value: "1,268", unit: "条", selected: false, scale: s)
            recordLibraryDivider(scale: s)
            recordLibraryStatus(label: "人生阶段", value: "探索期", unit: "", selected: true, scale: s)
            recordLibraryDivider(scale: s)
            recordLibraryStatus(label: "最近记录", value: "今天", unit: "", selected: true, scale: s)
        }
        .frame(width: 760 * s, height: recordStatsHeight)
        .background(recordWhiteCard(cornerRadius: 25, scale: s))
    }

    private func recordLibraryStatus(label: String, value: String, unit: String, selected: Bool, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 18 * s) {
            Text(label)
                .font(.system(size: 22 * s, weight: .bold))
                .foregroundStyle(Color.gray.opacity(0.84))
            HStack(alignment: .firstTextBaseline, spacing: 8 * s) {
                Text(value)
                    .font(.system(size: 32 * s, weight: .black))
                    .foregroundStyle(selected ? Color(red: 0.25, green: 0.40, blue: 0.72) : Color.black.opacity(0.88))
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 20 * s, weight: .bold))
                        .foregroundStyle(Color.black.opacity(0.72))
                }
            }
        }
        .frame(width: 174 * s, height: 98 * s, alignment: .leading)
        .padding(.leading, 14 * s)
    }

    private func recordLibraryDivider(scale s: CGFloat) -> some View {
        Rectangle()
            .fill(Color.black.opacity(0.05))
            .frame(width: 1 * s, height: 82 * s)
    }

    private func recordCategoryPanel(height recordCategoryHeight: CGFloat, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 20 * s) {
            Text("记录分类")
                .font(.system(size: 35 * s, weight: .black))
                .foregroundStyle(Color.black.opacity(0.88))
            VStack(spacing: 18 * s) {
                recordCategory(icon: "rectangle.stack", title: "全部记录", count: "1,268", tint: Color.gray, scale: s)
                recordCategory(icon: "star.bubble", title: "人生节点", count: "268", tint: Color(red: 0.36, green: 0.54, blue: 0.58), scale: s)
                recordCategory(icon: "lightbulb", title: "思想变化", count: "356", tint: Color(red: 0.85, green: 0.62, blue: 0.12), scale: s)
                recordCategory(icon: "safari", title: "关键选择", count: "187", tint: Color(red: 0.43, green: 0.38, blue: 0.69), scale: s)
                recordCategory(icon: "person.2", title: "重要关系", count: "213", tint: Color(red: 0.82, green: 0.52, blue: 0.10), scale: s)
                recordCategory(icon: "trophy", title: "人生作品", count: "244", tint: Color(red: 0.16, green: 0.57, blue: 0.45), scale: s)
            }
        }
        .padding(.horizontal, 45 * s)
        .padding(.top, 30 * s)
        .frame(width: 760 * s, height: recordCategoryHeight, alignment: .topLeading)
        .background(recordWhiteCard(cornerRadius: 25, scale: s))
    }

    private func recordCategory(icon: String, title: String, count: String, tint: Color, scale s: CGFloat) -> some View {
        HStack(spacing: 26 * s) {
            Image(systemName: icon)
                .font(.system(size: 27 * s, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 36 * s, height: 36 * s)
            Text(title)
                .font(.system(size: 27 * s, weight: .black))
                .foregroundStyle(Color.black.opacity(0.86))
            Spacer()
            Text(count)
                .font(.system(size: 23 * s, weight: .semibold))
                .foregroundStyle(Color.gray.opacity(0.78))
            Image(systemName: "chevron.right")
                .font(.system(size: 20 * s, weight: .semibold))
                .foregroundStyle(Color.gray.opacity(0.50))
        }
        .frame(width: 670 * s, height: 42 * s)
    }

    private func recordViewPanel(height recordViewHeight: CGFloat, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 18 * s) {
            HStack(alignment: .center) {
                Text("时间视图")
                    .font(.system(size: 35 * s, weight: .black))
                    .foregroundStyle(Color.black.opacity(0.88))
                Spacer()
                recordViewEnterButton(enabled: selectedRecordViewMode == .timeline, scale: s)
            }
            HStack(spacing: 29 * s) {
                recordViewMode(icon: "point.3.connected.trianglepath.dotted", title: "时间线", mode: .timeline, selected: selectedRecordViewMode == .timeline, scale: s)
                recordViewMode(icon: "calendar", title: "月视图", mode: .month, selected: selectedRecordViewMode == .month, scale: s)
                recordViewMode(icon: "map", title: "地图视图", mode: .map, selected: selectedRecordViewMode == .map, scale: s)
            }
        }
        .padding(.horizontal, 45 * s)
        .padding(.top, 28 * s)
        .frame(width: 760 * s, height: recordViewHeight, alignment: .topLeading)
        .background(recordWhiteCard(cornerRadius: 25, scale: s))
    }

    private func recordViewMode(icon: String, title: String, mode: RecordViewMode, selected: Bool, scale s: CGFloat) -> some View {
        Button(action: { selectedRecordViewMode = mode }) {
            HStack(spacing: 17 * s) {
                Image(systemName: icon)
                    .font(.system(size: 27 * s, weight: .semibold))
                Text(title)
                    .font(.system(size: 26 * s, weight: .bold))
            }
            .foregroundStyle(selected ? Color(red: 0.33, green: 0.46, blue: 0.78) : Color.black.opacity(0.64))
            .frame(width: selected ? 190 * s : 170 * s, height: 74 * s)
            .background(
                RoundedRectangle(cornerRadius: 4 * s, style: .continuous)
                    .fill(selected ? Color(red: 0.90, green: 0.95, blue: 1.0).opacity(0.92) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }

    private func recordViewEnterButton(enabled: Bool, scale s: CGFloat) -> some View {
        Button(action: {
            guard selectedRecordViewMode == .timeline else { return }
            showRecordTimelinePage = true
        }) {
            HStack(spacing: 9 * s) {
                Text("进入")
                    .font(.system(size: 22 * s, weight: .black))
                Image(systemName: "arrow.right")
                    .font(.system(size: 18 * s, weight: .black))
            }
            .foregroundStyle(Color.white)
            .frame(width: 112 * s, height: 50 * s)
            .background(
                Capsule()
                    .fill(enabled ? Color(red: 0.23, green: 0.48, blue: 0.86) : Color.gray.opacity(0.35))
            )
        }
        .buttonStyle(.plain)
        .opacity(enabled ? 1 : 0.58)
    }

    private func recordWhiteCard(cornerRadius: CGFloat, scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius * s, style: .continuous)
            .fill(Color.white.opacity(0.91))
            .shadow(color: Color.black.opacity(0.06), radius: 13 * s, y: 5 * s)
    }

    private func recordLibraryBottomNav(scale s: CGFloat) -> some View {
        HStack(spacing: 52 * s) {
            recordLibraryNavItem(asset: "7a74", title: "人生轨迹", selected: false, scale: s, action: onBack)
            recordLibraryNavItem(asset: "abd4e", title: "人生记录", selected: true, scale: s, action: {})
            recordLibraryNavItem(asset: "0b0", title: "AI洞察", selected: false, scale: s, action: onOpenAIInsight)
            recordLibraryNavItem(asset: "0256", title: "人生档案", selected: false, scale: s, action: { showLifeArchivePage = true })
        }
        .frame(width: 813 * s, height: 124 * s)
        .contentShape(Rectangle())
        .background(
            RoundedRectangle(cornerRadius: 38 * s, style: .continuous)
                .fill(Color.white.opacity(0.88))
                .shadow(color: Color(red: 0.14, green: 0.32, blue: 0.48).opacity(0.18), radius: 18 * s, y: 8 * s)
        )
    }

    private func recordLibraryNavItem(asset: String, title: String, selected: Bool, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6 * s) {
                recordLibraryNavAsset(asset, scale: s)
                    .frame(width: 58 * s, height: 58 * s)
                    .opacity(selected ? 1 : 0.64)
                    .shadow(color: selected ? Color(red: 0.11, green: 0.48, blue: 0.96).opacity(0.30) : Color.clear, radius: 8 * s, y: 3 * s)
                Text(title)
                    .font(.system(size: 25 * s, weight: selected ? .black : .semibold))
                    .foregroundStyle(selected ? Color(red: 0.04, green: 0.44, blue: 0.90) : Color(red: 0.08, green: 0.16, blue: 0.26).opacity(0.70))
            }
            .frame(width: 132 * s, height: 98 * s)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .allowsHitTesting(true)
    }

    @ViewBuilder
    private func recordLibraryNavAsset(_ asset: String, scale s: CGFloat) -> some View {
        switch asset {
        case "7a74", "abd4e", "0b0", "0256":
            Image(asset)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
        default:
            Image(systemName: "circle")
                .font(.system(size: 30 * s, weight: .semibold))
        }
    }
}

private struct MyWorldRecordTimelinePage: View {
    let onBack: () -> Void

    @State private var showRecordTypeSheet = false
    @State private var showTimelineSearch = false
    @State private var timelineSearchText = ""
    @State private var selectedTimelineCategory = "全部"

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = max(geo.size.height, UIScreen.main.bounds.height)
            let s = min(w / 1170, h / 2532)
            let canvasW = 1170 * s
            let canvasH = 2532 * s
            let ox = (w - canvasW) / 2
            let oy = (h - canvasH) / 2
            let timelineTopOffset = max(120 * s, geo.safeAreaInsets.top + 60 * s)
            let chromeTopY = max(78 * s, geo.safeAreaInsets.top + 40 * s)
            let addButtonBottomPadding = max(30 * s, geo.safeAreaInsets.bottom + 24 * s)

            ZStack(alignment: .topLeading) {
                Color(red: 0.985, green: 0.975, blue: 0.945)
                    .frame(width: w, height: h)
                    .ignoresSafeArea()

                ScrollView(.vertical, showsIndicators: false) {
                    ZStack(alignment: .topLeading) {
                        timelineMainPanel(scale: s, onBack: onBack)
                    }
                    .frame(width: canvasW, height: 2360 * s, alignment: .topLeading)
                    .offset(x: ox)
                    .padding(.top, max(0, oy) + timelineTopOffset)
                    .padding(.bottom, 220 * s)
                }
                .frame(width: w, height: h)
                .contentShape(Rectangle())

                timelineCenteredSearchButton(scale: s)
                    .position(x: w / 2, y: chromeTopY)
                    .zIndex(200)
                    .allowsHitTesting(true)

                if showTimelineSearch {
                    recordTimelineSearchOverlay(scale: s)
                        .position(x: w / 2, y: chromeTopY + 92 * s)
                        .zIndex(190)
                        .allowsHitTesting(true)
                }

                recordTimelineAddButton(scale: s)
                    .position(x: w / 2, y: h - addButtonBottomPadding - 58 * s)
                    .zIndex(60)
                    .allowsHitTesting(true)

                if showRecordTypeSheet {
                    Color.black.opacity(0.34)
                        .ignoresSafeArea()
                        .onTapGesture {
                            showRecordTypeSheet = false
                        }
                        .zIndex(30)

                    recordTimelineTypeSheet(scale: s)
                        .position(x: w / 2, y: h / 2)
                        .zIndex(31)
                }
            }
            .frame(width: w, height: h)
            .ignoresSafeArea()
        }
    }

    private func timelineCenteredSearchButton(scale s: CGFloat) -> some View {
        Button(action: { showTimelineSearch = true }) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: max(34 * s, 22), weight: .bold))
                .foregroundStyle(Color(red: 0.10, green: 0.23, blue: 0.42))
                .frame(width: max(82 * s, 48), height: max(82 * s, 48))
                .background(Circle().fill(Color.white.opacity(0.93)))
                .shadow(color: Color.black.opacity(0.10), radius: 12 * s, y: 5 * s)
        }
        .buttonStyle(.plain)
        .frame(width: max(118 * s, 64), height: max(118 * s, 64))
        .contentShape(Rectangle())
        .allowsHitTesting(true)
    }

    private func recordTimelineSearchOverlay(scale s: CGFloat) -> some View {
        HStack(spacing: 18 * s) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 28 * s, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.44))

            TextField("搜索记录标题、内容、标签", text: $timelineSearchText)
                .font(.system(size: 30 * s, weight: .semibold))
                .foregroundStyle(Color(red: 0.10, green: 0.18, blue: 0.30))
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)

            Button(action: {
                timelineSearchText = ""
                showTimelineSearch = false
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 24 * s, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.42))
                    .frame(width: 44 * s, height: 44 * s)
                    .background(Circle().fill(Color.black.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .contentShape(Circle())
        }
        .padding(.horizontal, 26 * s)
        .frame(width: 760 * s, height: 74 * s)
        .background(
            Capsule()
                .fill(Color.white.opacity(0.94))
                .shadow(color: Color.black.opacity(0.10), radius: 18 * s, y: 8 * s)
        )
    }

    private func timelineMainPanel(scale s: CGFloat, onBack: @escaping () -> Void) -> some View {
        ZStack(alignment: .topLeading) {
            timelineTabs(scale: s, onBack: onBack)
                .position(x: 610 * s, y: 96 * s)

            Rectangle()
                .fill(Color.black.opacity(0.03))
                .frame(width: 1078 * s, height: 2 * s)
                .position(x: 580 * s, y: 145 * s)

            Text("2024年")
                .font(.system(size: 30 * s, weight: .bold))
                .foregroundStyle(Color.gray.opacity(0.64))
                .position(x: 98 * s, y: 218 * s)

            timelineYearLine(startY: 287, height: 1046, scale: s)
            recordTimelineEntry(
                date: "12/15\n周日",
                dot: Color(red: 0.42, green: 0.60, blue: 0.86),
                icon: "star.bubble",
                iconTint: Color(red: 0.22, green: 0.38, blue: 0.63),
                title: "RMP Life OS 上线第一个版本",
                body: "今天完成了 RMP Life OS 的第一个可用版本，\n这是一个重要的里程碑。",
                tag: "人生节点",
                tagTint: Color(red: 0.22, green: 0.45, blue: 0.74),
                chips: ["# 产品开发", "# 里程碑"],
                time: "20:30",
                images: ["6eb", "3642"],
                moreCount: "+3",
                scale: s
            )
            .position(x: 582 * s, y: 470 * s)

            recordTimelineEntry(
                date: "11/28\n周四",
                dot: Color(red: 0.95, green: 0.80, blue: 0.44),
                icon: "lightbulb",
                iconTint: Color(red: 0.86, green: 0.56, blue: 0.10),
                title: "关于长期主义的新思考",
                body: "最近在阅读的过程中，对长期主义有了更深的理解：\n不是坚持做一件事，而是持续创造价值。",
                tag: "思想变化",
                tagTint: Color(red: 0.89, green: 0.61, blue: 0.16),
                chips: ["# 人生思考"],
                time: "22:15",
                images: [],
                moreCount: nil,
                scale: s
            )
            .position(x: 582 * s, y: 880 * s)

            recordTimelineEntry(
                date: "10/15\n周六",
                dot: Color(red: 0.64, green: 0.85, blue: 0.79),
                icon: "safari",
                iconTint: Color(red: 0.16, green: 0.56, blue: 0.43),
                title: "决定全职投入 RMP 项目",
                body: "经过深思熟虑，决定辞去工作，全职投入到\nRMP Life OS 的开发中。",
                tag: "关键选择",
                tagTint: Color(red: 0.16, green: 0.60, blue: 0.47),
                chips: ["# 职业选择"],
                time: "09:40",
                images: [],
                moreCount: nil,
                scale: s
            )
            .position(x: 582 * s, y: 1250 * s)

            Text("2023年")
                .font(.system(size: 30 * s, weight: .bold))
                .foregroundStyle(Color.gray.opacity(0.64))
                .position(x: 98 * s, y: 1510 * s)

            recordTimelineEntry(
                date: "12/31\n周日",
                dot: Color(red: 0.58, green: 0.48, blue: 0.82),
                icon: "person.2",
                iconTint: Color(red: 0.42, green: 0.30, blue: 0.72),
                title: "和老朋友的深度对话",
                body: "和大学室友的一次深度聊天，聊到了未来和人生\n方向，收获很大。",
                tag: "重要关系",
                tagTint: Color(red: 0.46, green: 0.36, blue: 0.80),
                chips: [],
                time: "",
                images: ["517f", "d874"],
                moreCount: "+2",
                scale: s
            )
            .position(x: 582 * s, y: 1724 * s)
        }
        .position(x: 585 * s, y: 1262 * s)
    }

    private func timelineTabs(scale s: CGFloat, onBack: @escaping () -> Void) -> some View {
        HStack(spacing: 12 * s) {
            timelineInlineBackButton(scale: s, action: onBack)
            timelineTab("全部", selected: selectedTimelineCategory == "全部", scale: s)
            timelineTab("人生节点", selected: selectedTimelineCategory == "人生节点", scale: s)
            timelineTab("思想变化", selected: selectedTimelineCategory == "思想变化", scale: s)
            timelineTab("关键选择", selected: selectedTimelineCategory == "关键选择", scale: s)
            timelineTab("重要关系", selected: selectedTimelineCategory == "重要关系", scale: s)
            timelineTab("人生作品", selected: selectedTimelineCategory == "人生作品", scale: s)
        }
        .frame(width: 1110 * s, height: 96 * s)
    }

    private func timelineInlineBackButton(scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(size: 35 * s, weight: .black))
                .foregroundStyle(Color.black)
                .frame(width: 66 * s, height: 76 * s)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func timelineTab(_ title: String, selected: Bool, scale s: CGFloat) -> some View {
        Button(action: { selectedTimelineCategory = title }) {
            VStack(spacing: 14 * s) {
                Text(title)
                    .font(.system(size: 38 * s, weight: selected ? .black : .black))
                    .foregroundStyle(Color.black)
                    .lineLimit(1)
                    .minimumScaleFactor(0.86)
                Rectangle()
                    .fill(selected ? Color.black : Color.black.opacity(0.38))
                    .frame(width: selected ? 58 * s : 28 * s, height: 5 * s)
                    .opacity(selected ? 1 : 0)
            }
            .frame(width: 146 * s, height: 76 * s)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func timelineYearLine(startY: CGFloat, height: CGFloat, scale s: CGFloat) -> some View {
        Rectangle()
            .fill(Color.black.opacity(0.08))
            .frame(width: 3 * s, height: height * s)
            .position(x: 184 * s, y: (startY + height / 2) * s)
    }

    private func recordTimelineEntry(
        date: String,
        dot: Color,
        icon: String,
        iconTint: Color,
        title: String,
        body: String,
        tag: String,
        tagTint: Color,
        chips: [String],
        time: String,
        images: [String],
        moreCount: String?,
        scale s: CGFloat
    ) -> some View {
        HStack(alignment: .top, spacing: 24 * s) {
            Text(date)
                .font(.system(size: 42 * s, weight: .black))
                .foregroundStyle(Color.black)
                .multilineTextAlignment(.center)
                .lineSpacing(10 * s)
                .frame(width: 124 * s, height: 128 * s)
                .padding(.top, 2 * s)

            Circle()
                .fill(dot)
                .frame(width: 18 * s, height: 18 * s)
                .padding(.top, 34 * s)

            HStack(alignment: .top, spacing: 28 * s) {
                Image(systemName: icon)
                    .font(.system(size: 42 * s, weight: .semibold))
                    .foregroundStyle(iconTint)
                    .frame(width: 82 * s, height: 82 * s)
                    .background(
                        RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
                            .fill(iconTint.opacity(0.09))
                    )

                VStack(alignment: .leading, spacing: 22 * s) {
                    HStack(alignment: .top) {
                        Text(title)
                            .font(.system(size: 42 * s, weight: .black))
                            .foregroundStyle(Color.black.opacity(0.88))
                            .lineLimit(2)
                        Spacer()
                        Text(tag)
                            .font(.system(size: 28 * s, weight: .bold))
                            .foregroundStyle(tagTint)
                            .padding(.horizontal, 18 * s)
                            .frame(height: 40 * s)
                            .background(Capsule().fill(tagTint.opacity(0.09)))
                    }

                    Text(body)
                        .font(.system(size: 34 * s, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.58))
                        .lineSpacing(14 * s)
                        .fixedSize(horizontal: false, vertical: true)

                    if !images.isEmpty || moreCount != nil {
                        HStack(spacing: 18 * s) {
                            ForEach(images, id: \.self) { image in
                                Image(image)
                                    .renderingMode(.original)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 204 * s, height: 132 * s)
                                    .clipShape(RoundedRectangle(cornerRadius: 9 * s, style: .continuous))
                            }
                            if let moreCount {
                                Text(moreCount)
                                    .font(.system(size: 32 * s, weight: .semibold))
                                    .foregroundStyle(Color.black.opacity(0.72))
                                    .frame(width: 140 * s, height: 132 * s)
                                    .background(RoundedRectangle(cornerRadius: 9 * s, style: .continuous).fill(Color.black.opacity(0.04)))
                            }
                        }
                    }

                    HStack(spacing: 28 * s) {
                            ForEach(chips, id: \.self) { chip in
                                Text(chip)
                                    .font(.system(size: 27 * s, weight: .medium))
                                    .foregroundStyle(Color.black.opacity(0.36))
                            }
                        Spacer()
                        if !time.isEmpty {
                            Text(time)
                                .font(.system(size: 34 * s, weight: .bold))
                                .foregroundStyle(Color.black.opacity(0.58))
                        }
                        Text("•••")
                            .font(.system(size: 30 * s, weight: .black))
                            .foregroundStyle(Color.black.opacity(0.46))
                    }
                    .padding(.top, images.isEmpty ? 4 * s : 0)
                }
            }
            .padding(.horizontal, 36 * s)
            .padding(.vertical, 34 * s)
            .frame(width: 915 * s, height: (images.isEmpty ? 318 : 430) * s, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 15 * s, style: .continuous)
                    .fill(Color.white.opacity(0.94))
                    .shadow(color: Color.black.opacity(0.04), radius: 12 * s, y: 6 * s)
            )
        }
        .frame(width: 1090 * s, height: (images.isEmpty ? 342 : 455) * s, alignment: .topLeading)
    }

    private func recordTimelineAddButton(scale s: CGFloat) -> some View {
        Button(action: { showRecordTypeSheet = true }) {
            Image(systemName: "plus")
                .font(.system(size: 54 * s, weight: .medium))
                .foregroundStyle(Color.white)
                .frame(width: 116 * s, height: 116 * s)
                .background(
                    Circle()
                        .fill(Color(red: 0.27, green: 0.48, blue: 0.86))
                        .shadow(color: Color(red: 0.20, green: 0.38, blue: 0.82).opacity(0.28), radius: 18 * s, y: 8 * s)
                )
        }
        .buttonStyle(.plain)
        .contentShape(Circle())
    }

    private func recordTimelineTypeSheet(scale s: CGFloat) -> some View {
        VStack(spacing: 26 * s) {
            HStack {
                Spacer()
                Button(action: { showRecordTypeSheet = false }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 27 * s, weight: .bold))
                        .foregroundStyle(Color(red: 0.13, green: 0.27, blue: 0.48))
                        .frame(width: 64 * s, height: 64 * s)
                        .background(Circle().fill(Color.white.opacity(0.96)))
                        .shadow(color: Color.black.opacity(0.08), radius: 10 * s, y: 5 * s)
                }
                .buttonStyle(.plain)
            }

            Text("今天想记录什么？")
                .font(.custom("Songti SC", size: 48 * s).weight(.black))
                .foregroundStyle(Color(red: 0.08, green: 0.18, blue: 0.36))
                .frame(maxWidth: .infinity, alignment: .center)

            VStack(spacing: 18 * s) {
                recordTypeSheetOption(icon: "star.fill", title: "人生节点", subtitle: "记录改变你的重要经历", tint: Color(red: 0.96, green: 0.67, blue: 0.12), scale: s)
                recordTypeSheetOption(icon: "lightbulb.fill", title: "思想变化", subtitle: "记录你改变的想法", tint: Color(red: 0.92, green: 0.61, blue: 0.08), scale: s)
                recordTypeSheetOption(icon: "safari.fill", title: "关键选择", subtitle: "记录影响方向的决定", tint: Color(red: 0.18, green: 0.52, blue: 0.82), scale: s)
                recordTypeSheetOption(icon: "person.2.fill", title: "重要关系", subtitle: "记录影响你的人", tint: Color(red: 0.43, green: 0.34, blue: 0.84), scale: s)
                recordTypeSheetOption(icon: "trophy.fill", title: "人生作品", subtitle: "记录你留下的东西", tint: Color(red: 0.88, green: 0.57, blue: 0.10), scale: s)
            }
        }
        .padding(.horizontal, 48 * s)
        .padding(.top, 28 * s)
        .padding(.bottom, 48 * s)
        .frame(width: 820 * s)
        .background(
            RoundedRectangle(cornerRadius: 46 * s, style: .continuous)
                .fill(Color.white.opacity(0.94))
                .shadow(color: Color(red: 0.08, green: 0.22, blue: 0.38).opacity(0.18), radius: 28 * s, y: 12 * s)
        )
    }

    private func recordTypeSheetOption(icon: String, title: String, subtitle: String, tint: Color, scale s: CGFloat) -> some View {
        Button(action: { showRecordTypeSheet = false }) {
            HStack(spacing: 28 * s) {
                Image(systemName: icon)
                    .font(.system(size: 41 * s, weight: .bold))
                    .foregroundStyle(tint)
                    .frame(width: 86 * s, height: 86 * s)
                    .background(Circle().fill(tint.opacity(0.12)))

                VStack(alignment: .leading, spacing: 10 * s) {
                    Text(title)
                        .font(.system(size: 33 * s, weight: .black))
                        .foregroundStyle(Color(red: 0.08, green: 0.16, blue: 0.30))
                    Text(subtitle)
                        .font(.system(size: 27 * s, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.56))
                }

                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 25 * s, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.28))
            }
            .padding(.horizontal, 30 * s)
            .frame(width: 724 * s, height: 112 * s)
            .background(
                RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                    .fill(Color.white.opacity(0.84))
                    .shadow(color: Color.black.opacity(0.04), radius: 10 * s, y: 5 * s)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

}

private struct MyWorldLifeArchivePage: View {
    let onBack: () -> Void
    let onOpenTrack: () -> Void
    let onOpenRecord: () -> Void
    let onOpenAIInsight: () -> Void
    @State private var showArchiveStatusDetailPage = false
    @State private var showArchiveSedimentDetailPage = false

    var body: some View {
        if showArchiveSedimentDetailPage {
            MyWorldLifeArchiveSedimentPage(
                onBack: { showArchiveSedimentDetailPage = false },
                onOpenTrack: onOpenTrack,
                onOpenAIInsight: onOpenAIInsight,
                onOpenStatus: {
                    showArchiveSedimentDetailPage = false
                    showArchiveStatusDetailPage = true
                }
            )
        } else if showArchiveStatusDetailPage {
            MyWorldLifeArchiveStatusPage(
                onBack: { showArchiveStatusDetailPage = false },
                onSwitch: openArchiveOverviewFromStatusSwitch,
                onOpenSediment: {
                    showArchiveStatusDetailPage = false
                    showArchiveSedimentDetailPage = true
                }
            )
        } else {
            GeometryReader { geo in
            let w = geo.size.width
            let h = max(geo.size.height, UIScreen.main.bounds.height)
            let s = min(w / 750, h / 1624)
            let canvasW = 750 * s
            let canvasH = 1600 * s
            let ox = (w - canvasW) / 2
            let oy = (h - canvasH) / 2
            let navBottomPadding = max(18 * s, geo.safeAreaInsets.bottom + 8 * s)

            ZStack(alignment: .topLeading) {
                Color.white.ignoresSafeArea()

                ScrollView(.vertical, showsIndicators: false) {
                    ZStack(alignment: .topLeading) {
                        archiveTitle(scale: s)
                            .position(x: 375 * s, y: 120 * s)
                        archiveSegments(scale: s)
                            .position(x: 375 * s, y: 200 * s)
                        archiveProfileCard(scale: s)
                            .position(x: 375 * s, y: 366 * s)
                        archiveRows(scale: s)
                            .position(x: 375 * s, y: 892 * s)
                        archiveDataPanel(scale: s)
                            .position(x: 375 * s, y: 1388 * s)
                    }
                    .frame(width: canvasW, height: canvasH, alignment: .topLeading)
                    .offset(x: ox, y: max(0, oy))
                }
                .frame(width: w, height: h)

                archiveBottomNav(scale: s)
                    .position(x: w / 2, y: h - navBottomPadding - 62 * s)
                    .zIndex(50)
                    .allowsHitTesting(true)
            }
            .frame(width: w, height: h)
            .ignoresSafeArea()
            }
        }
    }

    private func openArchiveOverviewFromStatusSwitch() {
        showArchiveStatusDetailPage = false
        showArchiveSedimentDetailPage = false
    }

    private func archiveTitle(scale s: CGFloat) -> some View {
        ZStack {
            Text("人生档案")
                .font(.system(size: 31 * s, weight: .black))
                .foregroundStyle(Color.black)
                .frame(maxWidth: .infinity, alignment: .center)

            HStack {
                Spacer()
                Button(action: { showArchiveStatusDetailPage = true }) {
                    HStack(spacing: 8 * s) {
                        Image(systemName: "square.grid.2x2")
                            .font(.system(size: 15 * s, weight: .bold))
                        Text("切换视图")
                            .font(.system(size: 21 * s, weight: .bold))
                    }
                    .foregroundStyle(Color.black.opacity(0.68))
                    .padding(.horizontal, 14 * s)
                    .frame(height: 42 * s)
                    .background(
                        Capsule()
                            .fill(Color.white.opacity(0.70))
                            .shadow(color: Color.black.opacity(0.05), radius: 8 * s, y: 3 * s)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(width: 704 * s, height: 52 * s)
    }

    private func archiveSegments(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            archiveSegment(title: "状态档案", subtitle: "现在的我", selected: true, icon: "person.fill", scale: s, action: { showArchiveStatusDetailPage = true })
            archiveSegment(title: "沉淀档案", subtitle: "留下的我", selected: false, icon: "star.fill", scale: s, action: { showArchiveSedimentDetailPage = true })
        }
        .frame(width: 704 * s, height: 96 * s)
        .background(
            RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                .fill(Color.white.opacity(0.92))
                .shadow(color: Color.black.opacity(0.04), radius: 13 * s, y: 5 * s)
        )
    }

    private func archiveSegment(title: String, subtitle: String, selected: Bool, icon: String, scale s: CGFloat, action: (() -> Void)? = nil) -> some View {
        Button(action: { action?() }) {
            HStack(spacing: 20 * s) {
                Image(systemName: icon)
                    .font(.system(size: 25 * s, weight: .bold))
                    .foregroundStyle(selected ? Color.white.opacity(0.30) : Color.gray.opacity(0.28))
                    .frame(width: 44 * s, height: 44 * s)
                VStack(alignment: .leading, spacing: 10 * s) {
                    Text(title)
                        .font(.system(size: 23 * s, weight: .black))
                        .foregroundStyle(selected ? Color.white : Color.black.opacity(0.82))
                    Text(subtitle)
                        .font(.system(size: 20 * s, weight: .semibold))
                        .foregroundStyle(selected ? Color.white.opacity(0.78) : Color.black.opacity(0.52))
                }
            }
            .frame(width: 352 * s, height: 96 * s)
            .background(
                RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                    .fill(selected ? Color(red: 0.25, green: 0.48, blue: 0.86) : Color.white.opacity(0.96))
                    .shadow(color: selected ? Color(red: 0.20, green: 0.42, blue: 0.82).opacity(0.22) : Color.clear, radius: 14 * s, y: 7 * s)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func archiveProfileCard(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 20 * s) {
            HStack(alignment: .top, spacing: 22 * s) {
                Image("e8e")
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 122 * s, height: 122 * s)
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 14 * s) {
                    HStack(spacing: 12 * s) {
                        Text("Teofilia")
                            .font(.system(size: 27 * s, weight: .black))
                            .foregroundStyle(Color(red: 0.09, green: 0.13, blue: 0.22))
                        Text("探索者")
                            .font(.system(size: 18 * s, weight: .bold))
                            .foregroundStyle(Color(red: 0.25, green: 0.47, blue: 0.86))
                            .padding(.horizontal, 15 * s)
                            .frame(height: 30 * s)
                            .background(Capsule().fill(Color(red: 0.82, green: 0.90, blue: 1.0)))
                    }
                    Text("25 岁  ·  创造者探索阶段")
                        .font(.system(size: 22 * s, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.64))
                    HStack(spacing: 7 * s) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 17 * s, weight: .bold))
                        Text("中国 · 深圳")
                            .font(.system(size: 22 * s, weight: .semibold))
                    }
                    .foregroundStyle(Color.black.opacity(0.70))
                }

                Spacer()

                Image(systemName: "pencil")
                    .font(.system(size: 25 * s, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.55))
                    .padding(.top, 10 * s)
            }

            HStack(spacing: 12 * s) {
                Text("创造有价值的产品，帮助更多人活出自己的人生。")
                    .font(.system(size: 22 * s, weight: .semibold))
                    .foregroundStyle(Color(red: 0.16, green: 0.23, blue: 0.34).opacity(0.82))
                Spacer()
                Image(systemName: "quote.closing")
                    .font(.system(size: 36 * s, weight: .black))
                    .foregroundStyle(Color(red: 0.72, green: 0.78, blue: 0.86).opacity(0.35))
            }
            .padding(.horizontal, 20 * s)
            .frame(width: 648 * s, height: 54 * s)
            .background(RoundedRectangle(cornerRadius: 5 * s, style: .continuous).fill(Color(red: 0.94, green: 0.96, blue: 0.99)))
        }
        .padding(26 * s)
        .frame(width: 704 * s, height: 240 * s, alignment: .topLeading)
        .background(archiveCardBackground(scale: s))
    }

    private func archiveRows(scale s: CGFloat) -> some View {
        VStack(spacing: 22 * s) {
            archiveRow(icon: "🏆", title: "我的事业", subtitle: "创造产品，影响世界", value: "RMP Life OS", tint: Color(red: 0.24, green: 0.58, blue: 0.88), scale: s)
            archiveRow(icon: "wallet.pass.fill", title: "我的资产", subtitle: "财富 · 能力 · 资源", value: "3 项资产", tint: Color(red: 0.22, green: 0.64, blue: 0.47), scale: s)
            archiveRow(icon: "heart.fill", title: "我的关系", subtitle: "家人 · 朋友 · 伙伴", value: "12 位重要人物", tint: Color(red: 0.92, green: 0.25, blue: 0.40), scale: s)
            archiveRow(icon: "star.fill", title: "我的信念", subtitle: "价值观 · 人生原则", value: "6 个核心信念", tint: Color(red: 0.95, green: 0.66, blue: 0.12), scale: s)
            archiveRow(icon: "safari.fill", title: "我的未来", subtitle: "规划 · 目标 · 愿景", value: "5/10 年规划", tint: Color(red: 0.55, green: 0.31, blue: 0.84), scale: s)
            archiveRow(icon: "book.fill", title: "人生轨迹", subtitle: "我的人生时间线", value: "查看全部轨迹", tint: Color(red: 0.25, green: 0.55, blue: 0.86), scale: s)
        }
    }

    private func archiveRow(icon: String, title: String, subtitle: String, value: String, tint: Color, scale s: CGFloat) -> some View {
        HStack(spacing: 22 * s) {
            Group {
                if icon.unicodeScalars.contains(where: \.properties.isEmoji) {
                    Text(icon)
                        .font(.system(size: 34 * s))
                } else {
                    Image(systemName: icon)
                        .font(.system(size: 34 * s, weight: .bold))
                        .foregroundStyle(tint)
                }
            }
            .frame(width: 62 * s, height: 62 * s)
            .background(RoundedRectangle(cornerRadius: 13 * s, style: .continuous).fill(tint.opacity(0.12)))

            VStack(alignment: .leading, spacing: 8 * s) {
                Text(title)
                    .font(.system(size: 27 * s, weight: .black))
                    .foregroundStyle(Color(red: 0.10, green: 0.16, blue: 0.26))
                Text(subtitle)
                    .font(.system(size: 22 * s, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.54))
            }

            Spacer()

            Text(value)
                .font(.system(size: 22 * s, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.58))
            Image(systemName: "chevron.right")
                .font(.system(size: 18 * s, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.38))
        }
        .padding(.horizontal, 26 * s)
        .frame(width: 704 * s, height: 112 * s)
        .background(archiveCardBackground(scale: s))
    }

    private func archiveDataPanel(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 26 * s) {
            HStack {
                Text("人生数据概览")
                    .font(.system(size: 27 * s, weight: .black))
                    .foregroundStyle(Color(red: 0.11, green: 0.17, blue: 0.28))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 18 * s, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.40))
            }

            HStack(spacing: 0) {
                archiveDataMetric(label: "记录天数", value: "429 天", icon: "calendar.badge.clock", scale: s)
                archiveDataMetric(label: "记录节点", value: "156 个", icon: "star.square", scale: s)
                archiveDataMetric(label: "总字数", value: "128,560", icon: "doc.text", scale: s)
                archiveDataMetric(label: "图片/文件", value: "1,268 个", icon: "photo.on.rectangle", scale: s)
            }
        }
        .padding(.horizontal, 28 * s)
        .padding(.top, 28 * s)
        .frame(width: 704 * s, height: 168 * s, alignment: .topLeading)
        .background(archiveCardBackground(scale: s))
    }

    private func archiveDataMetric(label: String, value: String, icon: String, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 10 * s) {
            HStack(spacing: 6 * s) {
                Image(systemName: icon)
                    .font(.system(size: 13 * s, weight: .bold))
                Text(label)
                    .font(.system(size: 22 * s, weight: .semibold))
            }
            .foregroundStyle(Color.black.opacity(0.42))
            Text(value)
                .font(.system(size: 25 * s, weight: .black))
                .foregroundStyle(Color(red: 0.12, green: 0.18, blue: 0.29))
        }
        .frame(width: 162 * s, alignment: .leading)
    }

    private func archiveCardBackground(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 14 * s, style: .continuous)
            .fill(Color.white.opacity(0.96))
            .shadow(color: Color(red: 0.10, green: 0.20, blue: 0.32).opacity(0.06), radius: 13 * s, y: 5 * s)
    }

    private func archiveBottomNav(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            archiveNavItem(asset: "7a74", title: "人生轨迹", selected: false, scale: s, action: onOpenTrack)
            archiveNavItem(asset: "abd4e", title: "人生记录", selected: false, scale: s, action: onOpenRecord)
            archiveNavItem(asset: "0b0", title: "AI洞察", selected: false, scale: s, action: onOpenAIInsight)
            archiveNavItem(asset: "0256", title: "人生档案", selected: true, scale: s, action: {})
        }
        .frame(width: 704 * s, height: 124 * s)
        .background(
            RoundedRectangle(cornerRadius: 26 * s, style: .continuous)
                .fill(Color.white.opacity(0.94))
                .shadow(color: Color.black.opacity(0.12), radius: 18 * s, y: 8 * s)
        )
        .contentShape(Rectangle())
    }

    private func archiveNavItem(asset: String, title: String, selected: Bool, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7 * s) {
                Image(asset)
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 42 * s, height: 42 * s)
                    .opacity(selected ? 1 : 0.78)
                Text(title)
                    .font(.system(size: 22 * s, weight: .black))
                    .foregroundStyle(selected ? Color(red: 0.10, green: 0.45, blue: 0.92) : Color(red: 0.20, green: 0.28, blue: 0.42).opacity(0.72))
                    .lineLimit(1)
            }
            .frame(width: 176 * s, height: 96 * s)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct MyWorldLifeArchiveSedimentPage: View {
    let onBack: () -> Void
    let onOpenTrack: () -> Void
    let onOpenAIInsight: () -> Void
    let onOpenStatus: () -> Void
    @State private var selectedCategoryTab = "全部档案"
    @State private var showSedimentBoardPage = false

    var body: some View {
        if showSedimentBoardPage {
            MyWorldLifeArchiveSedimentBoardPage(
                onBack: { showSedimentBoardPage = false },
                onOpenTrack: onOpenTrack,
                onOpenRecord: onBack
            )
        } else {
            GeometryReader { geo in
            let w = geo.size.width
            let h = max(geo.size.height, UIScreen.main.bounds.height)
            let s = min(w / 750, h / 1624)
            let canvasW = 750 * s
            let canvasH = 1600 * s
            let ox = (w - canvasW) / 2
            let oy = (h - canvasH) / 2
            let navBottomPadding = max(18 * s, geo.safeAreaInsets.bottom + 8 * s)
            let sedimentModuleGap = 18 * s
            let titleCenterY = 102 * s
            let segmentCenterY = titleCenterY + 26 * s + sedimentModuleGap + 43 * s
            let categoryCenterY = segmentCenterY + 43 * s + sedimentModuleGap + 43 * s
            let heroCenterY = categoryCenterY + 43 * s + sedimentModuleGap + 90 * s
            let heroBottomY = heroCenterY + 90 * s
            let bottomNavTopY = h - navBottomPadding - 114 * s
            let availableModuleHeight = max(610 * s, bottomNavTopY - heroBottomY - 3 * sedimentModuleGap)
            let assetModuleHeight = availableModuleHeight * 0.54
            let recentModuleHeight = availableModuleHeight - assetModuleHeight
            let assetCenterY = heroBottomY + sedimentModuleGap + assetModuleHeight / 2
            let recentCenterY = assetCenterY + assetModuleHeight / 2 + sedimentModuleGap + recentModuleHeight / 2
            let contentBottomY = recentCenterY + recentModuleHeight / 2
            let contentOffsetY = min(0, bottomNavTopY - sedimentModuleGap - contentBottomY)

            ZStack(alignment: .topLeading) {
                Color(red: 0.965, green: 0.975, blue: 0.990).ignoresSafeArea()

                ScrollView(.vertical, showsIndicators: false) {
                    ZStack(alignment: .topLeading) {
                        Color(red: 0.965, green: 0.975, blue: 0.990)
                            .frame(width: canvasW, height: canvasH)

                        sedimentTitle(scale: s)
                            .position(x: 375 * s, y: titleCenterY)
                        sedimentSegments(scale: s)
                            .position(x: 375 * s, y: segmentCenterY)
                        sedimentCategoryTabs(scale: s)
                            .position(x: 375 * s, y: categoryCenterY)
                        sedimentHeroBanner(scale: s)
                            .position(x: 375 * s, y: heroCenterY)
                        sedimentAssetOverview(height: assetModuleHeight, scale: s)
                            .position(x: 375 * s, y: assetCenterY)
                        sedimentRecentItems(height: recentModuleHeight, scale: s)
                            .position(x: 375 * s, y: recentCenterY)
                    }
                    .frame(width: canvasW, height: canvasH, alignment: .topLeading)
                    .offset(x: ox, y: max(0, oy) + contentOffsetY)
                }
                .frame(width: w, height: h)

                sedimentBottomNav(scale: s)
                    .position(x: w / 2, y: h - navBottomPadding - 62 * s)
                    .zIndex(50)
                    .allowsHitTesting(true)
            }
            .frame(width: w, height: h)
            .ignoresSafeArea()
            }
        }
    }

    private func sedimentTitle(scale s: CGFloat) -> some View {
        ZStack {
            Text("人生档案")
                .font(.system(size: 38 * s, weight: .black))
                .foregroundStyle(Color.black)
                .frame(maxWidth: .infinity, alignment: .center)

            HStack {
                Spacer()
                Button(action: { showSedimentBoardPage = true }) {
                    HStack(spacing: 8 * s) {
                        Image(systemName: "rectangle.2.swap")
                            .font(.system(size: 15 * s, weight: .bold))
                        Text("切换视图")
                            .font(.system(size: 17 * s, weight: .bold))
                    }
                    .foregroundStyle(Color.black.opacity(0.68))
                    .padding(.horizontal, 14 * s)
                    .frame(height: 42 * s)
                    .background(
                        Capsule()
                            .fill(Color.white.opacity(0.88))
                            .shadow(color: Color.black.opacity(0.05), radius: 8 * s, y: 3 * s)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(width: 704 * s, height: 52 * s)
    }

    private func sedimentSegments(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            sedimentSegment(title: "状态档案", subtitle: "现在的我", selected: false, icon: "person.fill", scale: s, action: onOpenStatus)
            sedimentSegment(title: "沉淀档案", subtitle: "留下的我", selected: true, icon: "star.fill", scale: s, action: {})
        }
        .frame(width: 704 * s, height: 86 * s)
        .background(
            RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                .fill(Color.white.opacity(0.94))
                .shadow(color: Color.black.opacity(0.04), radius: 13 * s, y: 5 * s)
        )
    }

    private func sedimentSegment(title: String, subtitle: String, selected: Bool, icon: String, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16 * s) {
                Image(systemName: icon)
                    .font(.system(size: 22 * s, weight: .bold))
                    .foregroundStyle(selected ? Color.white.opacity(0.34) : Color.gray.opacity(0.28))
                    .frame(width: 44 * s, height: 44 * s)
                VStack(alignment: .leading, spacing: 6 * s) {
                    Text(title)
                        .font(.system(size: 21 * s, weight: .black))
                        .foregroundStyle(selected ? Color.white : Color.black.opacity(0.82))
                    Text(subtitle)
                        .font(.system(size: 17 * s, weight: .semibold))
                        .foregroundStyle(selected ? Color.white.opacity(0.78) : Color.black.opacity(0.52))
                }
            }
            .frame(width: 352 * s, height: 86 * s)
            .background(
                RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                    .fill(selected ? Color(red: 0.34, green: 0.57, blue: 0.91) : Color.white.opacity(0.96))
                    .shadow(color: selected ? Color(red: 0.20, green: 0.42, blue: 0.82).opacity(0.22) : Color.clear, radius: 14 * s, y: 7 * s)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func sedimentCategoryTabs(scale s: CGFloat) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14 * s) {
                sedimentCategoryTab(title: "全部档案", value: "286", icon: "tray.full.fill", selected: selectedCategoryTab == "全部档案", tint: Color(red: 0.28, green: 0.52, blue: 0.90), scale: s)
                sedimentCategoryTab(title: "人生里程碑", value: "68", icon: "medal.fill", selected: selectedCategoryTab == "人生里程碑", tint: Color(red: 0.74, green: 0.66, blue: 0.56), scale: s)
                sedimentCategoryTab(title: "经验沉淀", value: "96", icon: "book.fill", selected: selectedCategoryTab == "经验沉淀", tint: Color(red: 0.42, green: 0.56, blue: 0.62), scale: s)
                sedimentCategoryTab(title: "方法论", value: "32", icon: "safari.fill", selected: selectedCategoryTab == "方法论", tint: Color(red: 0.48, green: 0.42, blue: 0.62), scale: s)
                sedimentCategoryTab(title: "收藏", value: "48", icon: "star.fill", selected: selectedCategoryTab == "收藏", tint: Color(red: 0.68, green: 0.62, blue: 0.54), scale: s)
            }
            .padding(.horizontal, 23 * s)
        }
        .frame(width: 704 * s, height: 86 * s)
    }

    private func sedimentCategoryTab(title: String, value: String, icon: String, selected: Bool, tint: Color, scale s: CGFloat) -> some View {
        Button(action: { selectedCategoryTab = title }) {
            VStack(spacing: 4 * s) {
                Image(systemName: icon)
                    .font(.system(size: 18 * s, weight: .bold))
                    .foregroundStyle(selected ? Color.white : tint)
                Text(title)
                    .font(.system(size: 15 * s, weight: .black))
                    .foregroundStyle(selected ? Color.white : Color.black.opacity(0.62))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                HStack(spacing: 5 * s) {
                    Text(value)
                        .font(.system(size: 21 * s, weight: .black))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11 * s, weight: .bold))
                }
                .foregroundStyle(selected ? Color.white : Color.black.opacity(0.88))
            }
            .frame(width: 122 * s, height: 76 * s)
            .background(
                RoundedRectangle(cornerRadius: 13 * s, style: .continuous)
                    .fill(selected ? Color(red: 0.28, green: 0.52, blue: 0.90) : Color.white.opacity(0.94))
                    .shadow(color: Color.black.opacity(selected ? 0.08 : 0.035), radius: 9 * s, y: 4 * s)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func sedimentHeroBanner(scale s: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Image("03c")
                .renderingMode(.original)
                .resizable()
                .scaledToFill()
                .frame(width: 704 * s, height: 180 * s)
                .clipped()
                .overlay(
                    LinearGradient(colors: [Color.black.opacity(0.18), Color.black.opacity(0.02)], startPoint: .leading, endPoint: .trailing)
                )

            VStack(alignment: .leading, spacing: 9 * s) {
                HStack(spacing: 9 * s) {
                    Text("沉淀，是为了走得更远。")
                    Image(systemName: "heart")
                }
                .font(.system(size: 24 * s, weight: .black))
                .foregroundStyle(Color.white)

                Text("回顾过去，理解当下，指引未来。")
                    .font(.system(size: 18 * s, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.88))

                Button(action: {}) {
                    HStack(spacing: 8 * s) {
                        Text("我的成长回顾")
                        Image(systemName: "chevron.right")
                    }
                    .font(.system(size: 15 * s, weight: .black))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 18 * s)
                    .frame(height: 30 * s)
                    .background(Capsule().fill(Color.black.opacity(0.36)))
                }
                .buttonStyle(.plain)
            }
            .padding(.leading, 31 * s)
            .padding(.top, 25 * s)
        }
        .frame(width: 704 * s, height: 180 * s)
        .clipShape(RoundedRectangle(cornerRadius: 8 * s, style: .continuous))
    }

    private func sedimentAssetOverview(height: CGFloat, scale s: CGFloat) -> some View {
        let contentScale = min(max(height / (310 * s), 1), 1.45)
        let textScale = contentScale * 0.86

        return VStack(alignment: .leading, spacing: 12 * s * contentScale) {
            HStack {
                Text("沉淀资产总览")
                    .font(.system(size: 23 * s * textScale, weight: .black))
                    .foregroundStyle(Color.black.opacity(0.88))
                Image(systemName: "info.circle")
                    .font(.system(size: 16 * s * contentScale, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.32))
                Spacer()
                HStack(spacing: 5 * s) {
                    Text("查看全部")
                    Image(systemName: "chevron.right")
                }
                .font(.system(size: 16 * s * textScale, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.42))
            }

            VStack(spacing: 10 * s * contentScale) {
                HStack(spacing: 18 * s) {
                    sedimentAssetCard(asset: "4045", title: "人生作品", subtitle: "我创造的产品、内容与价值", value: "28 个作品", contentScale: contentScale, textScale: textScale, scale: s)
                    sedimentAssetCard(asset: "d9b4", title: "人生成就", subtitle: "那些值得骄傲的里程碑", value: "68 项成就", contentScale: contentScale, textScale: textScale, scale: s)
                }
                HStack(spacing: 18 * s) {
                    sedimentAssetCard(asset: "cebc", title: "人生经验库", subtitle: "从经历中提炼的智慧与认知", value: "96 条经验", contentScale: contentScale, textScale: textScale, scale: s)
                    sedimentAssetCard(asset: "df44", title: "我的方法论", subtitle: "我形成的系统、模型与流程", value: "32 套方法", contentScale: contentScale, textScale: textScale, scale: s)
                }
                HStack(spacing: 18 * s) {
                    sedimentAssetCard(asset: "a954", title: "我的收藏", subtitle: "有价值的资料、知识与灵感", value: "48 件收藏", contentScale: contentScale, textScale: textScale, scale: s)
                    sedimentAssetCard(asset: "f0b0", title: "人生影响", subtitle: "我对他人和世界产生的影响", value: "42 个影响", contentScale: contentScale, textScale: textScale, scale: s)
                }
            }
        }
        .padding(16 * s * contentScale)
        .frame(width: 704 * s, height: height, alignment: .topLeading)
        .background(sedimentPanelBackground(scale: s))
    }

    private func sedimentAssetCard(asset: String, title: String, subtitle: String, value: String, contentScale: CGFloat, textScale: CGFloat, scale s: CGFloat) -> some View {
        HStack(spacing: 12 * s * contentScale) {
            Image(asset)
                .renderingMode(.original)
                .resizable()
                .scaledToFill()
                .frame(width: 48 * s * contentScale, height: 48 * s * contentScale)
                .clipShape(RoundedRectangle(cornerRadius: 11 * s, style: .continuous))

            VStack(alignment: .leading, spacing: 5 * s) {
                Text(title)
                    .font(.system(size: 18 * s * textScale, weight: .black))
                    .foregroundStyle(Color.black.opacity(0.88))
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 13 * s * textScale, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.48))
                    .lineLimit(1)
                Text(value)
                    .font(.system(size: 19 * s * textScale, weight: .black))
                    .foregroundStyle(Color.black.opacity(0.86))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12 * s * contentScale)
        .frame(width: 332 * s, height: 70 * s * contentScale)
        .background(RoundedRectangle(cornerRadius: 14 * s, style: .continuous).fill(Color.white.opacity(0.96)))
    }

    private func sedimentRecentItems(height: CGFloat, scale s: CGFloat) -> some View {
        let contentScale = min(max(height / (300 * s), 1), 1.45)
        let textScale = contentScale * 0.86

        return VStack(alignment: .leading, spacing: 12 * s * contentScale) {
            HStack {
                Text("最近新增的沉淀")
                    .font(.system(size: 23 * s * textScale, weight: .black))
                    .foregroundStyle(Color.black.opacity(0.88))
                Spacer()
                HStack(spacing: 5 * s) {
                    Text("查看全部")
                    Image(systemName: "chevron.right")
                }
                .font(.system(size: 16 * s * textScale, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.42))
            }

            VStack(spacing: 0) {
                sedimentRecentRow(asset: "4045", badge: "新作品", title: "RMP Life OS 2.0 版本上线", subtitle: "全系统看板发布，新增 AI 赋能与深度盘点模块", date: "2025.05.18", tint: Color(red: 0.26, green: 0.70, blue: 0.58), contentScale: contentScale, textScale: textScale, scale: s)
                sedimentRecentRow(asset: "d9b4", badge: "新成就", title: "连续开发 120 天", subtitle: "坚持每天至少专注 6 小时，保持长期主义", date: "2025.05.15", tint: Color(red: 0.92, green: 0.62, blue: 0.13), contentScale: contentScale, textScale: textScale, scale: s)
                sedimentRecentRow(asset: "cebc", badge: "新经验", title: "先验证，再创造", subtitle: "深刻理解到：没有验证的努力，都是在堆积未来的成本。", date: "2025.05.10", tint: Color(red: 0.38, green: 0.62, blue: 0.50), contentScale: contentScale, textScale: textScale, scale: s)
            }
        }
        .padding(16 * s * contentScale)
        .frame(width: 704 * s, height: height, alignment: .topLeading)
        .background(sedimentPanelBackground(scale: s))
    }

    private func sedimentRecentRow(asset: String, badge: String, title: String, subtitle: String, date: String, tint: Color, contentScale: CGFloat, textScale: CGFloat, scale s: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 12 * s * contentScale) {
            Image(asset)
                .renderingMode(.original)
                .resizable()
                .scaledToFill()
                .frame(width: 46 * s * contentScale, height: 46 * s * contentScale)
                .clipShape(RoundedRectangle(cornerRadius: 10 * s, style: .continuous))

            VStack(alignment: .leading, spacing: 4 * s * contentScale) {
                Text(badge)
                    .font(.system(size: 12 * s * textScale, weight: .black))
                    .foregroundStyle(tint)
                    .padding(.horizontal, 11 * s)
                    .frame(height: 20 * s * contentScale)
                    .background(Capsule().fill(tint.opacity(0.13)))
                Text(title)
                    .font(.system(size: 18 * s * textScale, weight: .black))
                    .foregroundStyle(Color.black.opacity(0.88))
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 14 * s * textScale, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.50))
                    .lineLimit(1)
            }
            Spacer(minLength: 8 * s)
            Text(date)
                .font(.system(size: 14 * s * textScale, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.42))
                .padding(.top, 8 * s)
        }
        .padding(.vertical, 8 * s * contentScale)
        .frame(width: 672 * s, height: 76 * s * contentScale)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.black.opacity(0.05))
                .frame(height: 1 * s)
        }
    }

    private func sedimentBottomNav(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            sedimentNavItem(asset: "7a74", title: "人生轨迹", selected: false, scale: s, action: onOpenTrack)
            sedimentNavItem(asset: "abd4e", title: "记录", selected: false, scale: s, action: onBack)
            sedimentNavItem(asset: "0b0", title: "AI洞察", selected: false, scale: s, action: onOpenAIInsight)
            sedimentNavItem(asset: "0256", title: "人生档案", selected: true, scale: s, action: {})
        }
        .frame(width: 704 * s, height: 124 * s)
        .background(
            RoundedRectangle(cornerRadius: 26 * s, style: .continuous)
                .fill(Color.white.opacity(0.94))
                .shadow(color: Color.black.opacity(0.12), radius: 18 * s, y: 8 * s)
        )
        .contentShape(Rectangle())
    }

    private func sedimentNavItem(asset: String, title: String, selected: Bool, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7 * s) {
                Image(asset)
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 42 * s, height: 42 * s)
                    .opacity(selected ? 1 : 0.78)
                Text(title)
                    .font(.system(size: 22 * s, weight: .black))
                    .foregroundStyle(selected ? Color(red: 0.10, green: 0.45, blue: 0.92) : Color(red: 0.20, green: 0.28, blue: 0.42).opacity(0.72))
                    .lineLimit(1)
            }
            .frame(width: 176 * s, height: 96 * s)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func sedimentPanelBackground(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 18 * s, style: .continuous)
            .fill(Color.white.opacity(0.96))
            .shadow(color: Color(red: 0.10, green: 0.20, blue: 0.32).opacity(0.06), radius: 13 * s, y: 5 * s)
    }
}

private struct MyWorldLifeArchiveSedimentBoardPage: View {
    let onBack: () -> Void
    let onOpenTrack: () -> Void
    let onOpenRecord: () -> Void
    @State private var sedimentBoardItems: [SedimentBoardSectionKind: [SedimentBoardItem]] = [:]
    @State private var activeAddSection: SedimentBoardSectionKind?
    @State private var addBoardItemTitle = ""
    @State private var addBoardItemSubtitle = ""
    private let sedimentBoardTextScale: CGFloat = 1.18

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = max(geo.size.height, UIScreen.main.bounds.height)
            let s = min(w / 853, h / 1844)
            let canvasW = 853 * s
            let canvasH = 1844 * s
            let ox = (w - canvasW) / 2
            let oy = (h - canvasH) / 2

            ScrollView(.vertical, showsIndicators: false) {
                ZStack(alignment: .topLeading) {
                    Color(red: 0.986, green: 0.988, blue: 0.993)
                        .frame(width: canvasW, height: canvasH)

                    sedimentBoardTopBar(scale: s)
                        .position(x: 426.5 * s, y: 128 * s)
                    sedimentBoardSegments(scale: s)
                        .position(x: 426.5 * s, y: 228 * s)
                    sedimentBoardStats(scale: s)
                        .position(x: 426.5 * s, y: 376 * s)

                    HStack(alignment: .top, spacing: 18 * s) {
                        sedimentBoardSection(.achievement, scale: s)
                        sedimentBoardSection(.works, scale: s)
                    }
                    .position(x: 426.5 * s, y: 720 * s)

                    HStack(alignment: .top, spacing: 18 * s) {
                        sedimentBoardSection(.experience, scale: s)
                        sedimentBoardSection(.methods, scale: s)
                    }
                    .position(x: 426.5 * s, y: 1100 * s)

                    HStack(alignment: .top, spacing: 18 * s) {
                        sedimentBoardSection(.influence, scale: s)
                        sedimentBoardSection(.collection, scale: s)
                    }
                    .position(x: 426.5 * s, y: 1480 * s)

                }
                .frame(width: canvasW, height: canvasH, alignment: .topLeading)
                .offset(x: ox, y: max(0, oy))
            }
            .frame(width: w, height: h)
            .background(Color(red: 0.986, green: 0.988, blue: 0.993).ignoresSafeArea())
            .sheet(item: $activeAddSection) { section in
                sedimentBoardAddSheet(for: section)
            }
        }
    }

    private func sedimentBoardTopBar(scale s: CGFloat) -> some View {
        ZStack {
            Text("人生档案")
                .font(.system(size: 42 * s * sedimentBoardTextScale, weight: .black))
                .foregroundStyle(Color.black)
                .frame(maxWidth: .infinity, alignment: .center)

            HStack {
                Spacer()
                Button(action: onBack) {
                    HStack(spacing: 8 * s) {
                        Image(systemName: "rectangle.2.swap")
                            .font(.system(size: 17 * s, weight: .bold))
                        Text("切换视图")
                            .font(.system(size: 19 * s * sedimentBoardTextScale, weight: .bold))
                    }
                    .foregroundStyle(Color.black.opacity(0.68))
                    .padding(.horizontal, 14 * s)
                    .frame(height: 48 * s)
                    .background(
                        Capsule()
                            .fill(Color.white.opacity(0.88))
                            .shadow(color: Color.black.opacity(0.05), radius: 8 * s, y: 3 * s)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(width: 784 * s, height: 72 * s)
    }

    private func sedimentBoardSegments(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            sedimentBoardSegment(title: "状态档案", subtitle: "现在的我", selected: false, icon: "person.fill", scale: s, action: onBack)
            sedimentBoardSegment(title: "沉淀档案", subtitle: "留下的我", selected: true, icon: "star.fill", scale: s, action: {})
        }
        .frame(width: 704 * s, height: 96 * s)
        .background(
            RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                .fill(Color.white.opacity(0.94))
                .shadow(color: Color.black.opacity(0.04), radius: 13 * s, y: 5 * s)
        )
    }

    private func sedimentBoardSegment(title: String, subtitle: String, selected: Bool, icon: String, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16 * s) {
                Image(systemName: icon)
                    .font(.system(size: 26 * s, weight: .bold))
                    .foregroundStyle(selected ? Color.white.opacity(0.34) : Color.gray.opacity(0.28))
                    .frame(width: 44 * s, height: 44 * s)
                VStack(alignment: .leading, spacing: 7 * s) {
                    Text(title)
                        .font(.system(size: 24 * s * sedimentBoardTextScale, weight: .black))
                        .foregroundStyle(selected ? Color.white : Color.black.opacity(0.82))
                    Text(subtitle)
                        .font(.system(size: 19 * s * sedimentBoardTextScale, weight: .semibold))
                        .foregroundStyle(selected ? Color.white.opacity(0.78) : Color.black.opacity(0.52))
                }
            }
            .frame(width: 352 * s, height: 96 * s)
            .background(
                RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                    .fill(selected ? Color(red: 0.34, green: 0.57, blue: 0.91) : Color.white.opacity(0.96))
                    .shadow(color: selected ? Color(red: 0.20, green: 0.42, blue: 0.82).opacity(0.22) : Color.clear, radius: 14 * s, y: 7 * s)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func sedimentBoardStats(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            sedimentBoardStat(icon: "trophy.fill", title: "人生成就", value: sedimentBoardCountText(.achievement), tint: Color(red: 0.92, green: 0.64, blue: 0.12), scale: s)
            sedimentBoardStat(icon: "paperplane.fill", title: "我的作品", value: sedimentBoardCountText(.works), tint: Color(red: 0.24, green: 0.48, blue: 0.90), scale: s)
            sedimentBoardStat(icon: "book.fill", title: "经验总结", value: sedimentBoardCountText(.experience), tint: Color(red: 0.20, green: 0.62, blue: 0.52), scale: s)
            sedimentBoardStat(icon: "wrench.and.screwdriver.fill", title: "方法体系", value: sedimentBoardCountText(.methods), tint: Color(red: 0.54, green: 0.34, blue: 0.74), scale: s)
            sedimentBoardStat(icon: "heart.fill", title: "影响他人", value: sedimentBoardCountText(.influence), tint: Color(red: 0.94, green: 0.34, blue: 0.42), scale: s)
            sedimentBoardStat(icon: "photo.on.rectangle", title: "我的收藏", value: sedimentBoardCountText(.collection), tint: Color(red: 0.92, green: 0.58, blue: 0.12), scale: s)
        }
        .frame(width: 784 * s, height: 170 * s)
        .background(Color.white)
        .shadow(color: Color.black.opacity(0.035), radius: 16 * s, y: 8 * s)
    }

    private func sedimentBoardCountText(_ section: SedimentBoardSectionKind) -> String {
        "\(sedimentBoardItems[section, default: []].count)"
    }

    private func sedimentBoardStat(icon: String, title: String, value: String, tint: Color, scale s: CGFloat) -> some View {
        VStack(spacing: 13 * s) {
            Image(systemName: icon)
                .font(.system(size: 28 * s, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 54 * s, height: 54 * s)
                .background(Circle().fill(tint.opacity(0.10)))
            Text(title)
                .font(.system(size: 19 * s * sedimentBoardTextScale, weight: .black))
                .foregroundStyle(Color.black.opacity(0.82))
            HStack(spacing: 5 * s) {
                Text(value)
                    .font(.system(size: 30 * s * sedimentBoardTextScale, weight: .black))
                Image(systemName: "chevron.right")
                    .font(.system(size: 11 * s, weight: .bold))
            }
            .foregroundStyle(Color.black)
        }
        .frame(width: 130.5 * s, height: 154 * s)
    }

    private enum SedimentBoardSectionKind: String, CaseIterable, Identifiable {
        case achievement
        case works
        case experience
        case methods
        case influence
        case collection

        var id: String { rawValue }

        var title: String {
            switch self {
            case .achievement: return "人生成就"
            case .works: return "我的作品"
            case .experience: return "经验总结"
            case .methods: return "方法体系"
            case .influence: return "影响他人"
            case .collection: return "我的收藏"
            }
        }

        var icon: String {
            switch self {
            case .achievement: return "trophy.fill"
            case .works: return "paperplane.fill"
            case .experience: return "book.fill"
            case .methods: return "wrench.and.screwdriver.fill"
            case .influence: return "heart.fill"
            case .collection: return "photo.on.rectangle"
            }
        }

        var actionTitle: String {
            switch self {
            case .achievement: return "记录新成就"
            case .works: return "添加新作品"
            case .experience: return "记录新经验"
            case .methods: return "添加新方法"
            case .influence: return "记录新影响"
            case .collection: return "添加新收藏"
            }
        }

        var tint: Color {
            switch self {
            case .achievement: return Color(red: 0.92, green: 0.64, blue: 0.12)
            case .works: return Color(red: 0.24, green: 0.48, blue: 0.90)
            case .experience: return Color(red: 0.20, green: 0.62, blue: 0.52)
            case .methods: return Color(red: 0.54, green: 0.34, blue: 0.74)
            case .influence: return Color(red: 0.94, green: 0.34, blue: 0.42)
            case .collection: return Color(red: 0.24, green: 0.52, blue: 0.78)
            }
        }
    }

    private struct SedimentBoardItem: Identifiable {
        let id = UUID()
        let icon: String
        let title: String
        let subtitle: String
        let meta: String
    }

    private func sedimentBoardSection(_ section: SedimentBoardSectionKind, scale s: CGFloat) -> some View {
        let rows = sedimentBoardItems[section, default: []]

        return VStack(alignment: .leading, spacing: 20 * s) {
            sedimentBoardSectionHeader(icon: section.icon, title: section.title, tint: section.tint, scale: s)
            if rows.isEmpty {
                sedimentBoardEmptyState(section: section, scale: s)
            } else {
                VStack(spacing: 14 * s) {
                    ForEach(rows.prefix(3)) { row in
                        sedimentBoardTextRow(icon: row.icon, title: row.title, subtitle: row.subtitle, meta: row.meta, tint: section.tint, scale: s)
                    }
                }
            }
            Spacer(minLength: 0)
            sedimentBoardAction(section.actionTitle, section: section, scale: s)
        }
        .padding(24 * s)
        .frame(width: 383 * s, height: 360 * s, alignment: .topLeading)
        .background(sedimentBoardCard(scale: s))
    }

    private func sedimentBoardEmptyState(section: SedimentBoardSectionKind, scale s: CGFloat) -> some View {
        VStack(spacing: 12 * s) {
            Image(systemName: section.icon)
                .font(.system(size: 34 * s, weight: .bold))
                .foregroundStyle(section.tint.opacity(0.42))
                .frame(width: 62 * s, height: 62 * s)
                .background(RoundedRectangle(cornerRadius: 14 * s, style: .continuous).fill(section.tint.opacity(0.10)))
            Text("暂无内容")
                .font(.system(size: 22 * s * sedimentBoardTextScale, weight: .black))
                .foregroundStyle(Color.black.opacity(0.54))
            Text("点击下方按钮添加")
                .font(.system(size: 17 * s * sedimentBoardTextScale, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.38))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 190 * s)
    }

    private func sedimentBoardSectionHeader(icon: String, title: String, tint: Color, scale s: CGFloat) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 24 * s, weight: .black))
                .foregroundStyle(tint)
            Text(title)
                .font(.system(size: 26 * s * sedimentBoardTextScale, weight: .black))
                .foregroundStyle(Color.black.opacity(0.88))
            Spacer()
            Text("查看全部")
                .font(.system(size: 16 * s * sedimentBoardTextScale, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.42))
            Image(systemName: "chevron.right")
                .font(.system(size: 11 * s, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.38))
        }
    }

    private func sedimentBoardTextRow(icon: String, title: String, subtitle: String, meta: String, tint: Color, scale s: CGFloat) -> some View {
        HStack(spacing: 15 * s) {
            Image(systemName: icon)
                .font(.system(size: 23 * s, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 52 * s, height: 52 * s)
                .background(RoundedRectangle(cornerRadius: 8 * s, style: .continuous).fill(tint.opacity(0.12)))
            VStack(alignment: .leading, spacing: 5 * s) {
                Text(title)
                    .font(.system(size: 22 * s * sedimentBoardTextScale, weight: .black))
                    .foregroundStyle(Color.black.opacity(0.86))
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 16 * s * sedimentBoardTextScale, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.48))
                    .lineLimit(1)
            }
            Spacer()
            Text(meta)
                .font(.system(size: 15 * s * sedimentBoardTextScale, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.50))
        }
        .frame(height: 62 * s)
    }

    private func sedimentBoardAction(_ title: String, section: SedimentBoardSectionKind, scale s: CGFloat) -> some View {
        Button(action: { beginAdding(to: section) }) {
            HStack(spacing: 9 * s) {
                Image(systemName: "plus")
                Text(title)
            }
            .font(.system(size: 19 * s * sedimentBoardTextScale, weight: .black))
            .foregroundStyle(Color.black)
            .frame(maxWidth: .infinity)
            .frame(height: 39 * s)
            .background(Color.black.opacity(0.025))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func beginAdding(to section: SedimentBoardSectionKind) {
        addBoardItemTitle = ""
        addBoardItemSubtitle = ""
        activeAddSection = section
    }

    private func addSedimentBoardItem(to section: SedimentBoardSectionKind) {
        let title = addBoardItemTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let subtitle = addBoardItemSubtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }

        sedimentBoardItems[section, default: []].append(
            SedimentBoardItem(
                icon: section.icon,
                title: title,
                subtitle: subtitle.isEmpty ? "新添加的内容" : subtitle,
                meta: "刚刚"
            )
        )
        activeAddSection = nil
        addBoardItemTitle = ""
        addBoardItemSubtitle = ""
    }

    private func sedimentBoardAddSheet(for section: SedimentBoardSectionKind) -> some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                TextField("标题", text: $addBoardItemTitle)
                    .font(.system(size: 18, weight: .bold))
                    .padding(.horizontal, 14)
                    .frame(height: 52)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.black.opacity(0.04)))

                TextField("说明", text: $addBoardItemSubtitle, axis: .vertical)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(3, reservesSpace: true)
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.black.opacity(0.04)))

                Button(action: { addSedimentBoardItem(to: section) }) {
                    Text("保存到\(section.title)")
                        .font(.system(size: 17, weight: .black))
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(section.tint))
                }
                .buttonStyle(.plain)

                Spacer()
            }
            .padding(22)
            .navigationTitle(section.actionTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        activeAddSection = nil
                    }
                }
            }
        }
        .presentationDetents([.height(330)])
    }

    private func sedimentBoardCard(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 6 * s, style: .continuous)
            .fill(Color.white)
            .shadow(color: Color.black.opacity(0.035), radius: 14 * s, y: 6 * s)
    }
}

private struct MyWorldLifeArchiveStatusPage: View {
    let onBack: () -> Void
    let onSwitch: () -> Void
    let onOpenSediment: () -> Void

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = max(geo.size.height, UIScreen.main.bounds.height)
            let s = min(w / 750, h / 1624)
            let canvasW = 750 * s
            let canvasH = 1600 * s
            let ox = (w - canvasW) / 2
            let oy = (h - canvasH) / 2
            let contentTop = max(0, oy)

            ZStack(alignment: .topLeading) {
                ScrollView(.vertical, showsIndicators: false) {
                    ZStack(alignment: .topLeading) {
                        Color(red: 0.985, green: 0.99, blue: 1.0)
                            .frame(width: canvasW, height: canvasH)

                        archiveStatusHero(scale: s)
                            .position(x: 375 * s, y: 395 * s)
                        archiveStatusCards(scale: s)
                            .position(x: 375 * s, y: 1040 * s)
                    }
                    .frame(width: canvasW, height: canvasH, alignment: .topLeading)
                    .offset(x: ox, y: contentTop)
                }
                .frame(width: w, height: h)

                archiveStatusSegments(scale: s)
                    .position(x: w / 2, y: contentTop + 205 * s)
                    .zIndex(450)
                    .allowsHitTesting(true)

                archiveStatusTopBar(scale: s)
                    .position(x: w / 2, y: max(112 * s, geo.safeAreaInsets.top + 68 * s))
                    .zIndex(500)
                    .allowsHitTesting(true)
            }
            .frame(width: w, height: h)
            .background(Color(red: 0.985, green: 0.99, blue: 1.0).ignoresSafeArea())
        }
    }

    private func archiveStatusTopBar(scale s: CGFloat) -> some View {
        ZStack {
            Text("人生档案")
                .font(.system(size: 31 * s, weight: .black))
                .foregroundStyle(Color.black.opacity(0.88))

            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 25 * s, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.78))
                    .frame(width: 74 * s, height: 74 * s)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .contentShape(Rectangle())
            .allowsHitTesting(true)
            .position(x: 37 * s, y: 41 * s)
            .zIndex(200)

            Button(action: onSwitch) {
                HStack(spacing: 8 * s) {
                    Image(systemName: "rectangle.2.swap")
                        .font(.system(size: 17 * s, weight: .bold))
                    Text("切换视图")
                        .font(.system(size: 21 * s, weight: .bold))
                }
                .foregroundStyle(Color.black.opacity(0.72))
                .frame(width: 164 * s, height: 62 * s)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .contentShape(Rectangle())
            .allowsHitTesting(true)
            .position(x: 622 * s, y: 41 * s)
            .zIndex(200)
        }
        .frame(width: 704 * s, height: 82 * s)
        .background(Color.white.opacity(0.001))
        .contentShape(Rectangle())
    }

    private func archiveStatusSegments(scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            archiveStatusSegment(title: "状态档案", subtitle: "现在的我", selected: true, icon: "star.fill", scale: s, action: {})
            archiveStatusSegment(title: "沉淀档案", subtitle: "留下的我", selected: false, icon: "star.fill", scale: s, action: onOpenSediment)
        }
        .frame(width: 704 * s, height: 78 * s)
        .background(
            RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.05), radius: 11 * s, y: 5 * s)
        )
        .contentShape(Rectangle())
        .allowsHitTesting(true)
    }

    private func archiveStatusSegment(title: String, subtitle: String, selected: Bool, icon: String, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 18 * s) {
                Image(systemName: icon)
                    .font(.system(size: 23 * s, weight: .bold))
                    .foregroundStyle(selected ? Color.white.opacity(0.72) : Color.black.opacity(0.11))
                VStack(alignment: .leading, spacing: 6 * s) {
                    Text(title)
                        .font(.system(size: 23 * s, weight: .black))
                        .foregroundStyle(selected ? Color.white : Color.black.opacity(0.78))
                    Text(subtitle)
                        .font(.system(size: 20 * s, weight: .bold))
                        .foregroundStyle(selected ? Color.white.opacity(0.80) : Color.black.opacity(0.42))
                }
            }
            .frame(width: 352 * s, height: 78 * s)
            .background(
                RoundedRectangle(cornerRadius: 22 * s, style: .continuous)
                    .fill(selected ? Color(red: 0.34, green: 0.57, blue: 0.91) : Color.white)
                    .shadow(color: selected ? Color.blue.opacity(0.18) : Color.clear, radius: 13 * s, y: 5 * s)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contentShape(Rectangle())
        .allowsHitTesting(true)
    }

    private func archiveStatusHero(scale s: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            topChromeCroppedImage("51a", width: 704 * s, height: 226 * s, topCrop: 58 * s)
                .overlay(Color.white.opacity(0.08))

            VStack(alignment: .leading, spacing: 14 * s) {
                Text("现在的我")
                    .font(.system(size: 44 * s, weight: .black))
                    .foregroundStyle(Color(red: 0.12, green: 0.23, blue: 0.36))
                Text("你正在书写的人生篇章")
                    .font(.system(size: 29 * s, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.56))
            }
            .position(x: 165 * s, y: 91 * s)

            Button(action: {}) {
                HStack(spacing: 7 * s) {
                    Image(systemName: "pencil")
                    Text("编辑总览")
                }
                .font(.system(size: 20 * s, weight: .black))
                .foregroundStyle(Color.black.opacity(0.62))
                .frame(width: 139 * s, height: 46 * s)
                .background(Capsule().fill(Color.white.opacity(0.90)))
            }
            .buttonStyle(.plain)
            .position(x: 593 * s, y: 52 * s)
        }
        .frame(width: 704 * s, height: 226 * s)
        .clipShape(RoundedRectangle(cornerRadius: 16 * s, style: .continuous))
    }

    private func archiveStatusCards(scale s: CGFloat) -> some View {
        VStack(spacing: 24 * s) {
            HStack(spacing: 22 * s) {
                archiveStatusInfoCard(title: "基本信息", icon: "person.crop.circle.fill", tint: Color(red: 0.28, green: 0.53, blue: 0.87), rows: [("年龄", "25"), ("人生阶段", "创造者探索阶段"), ("所在地", "中国 · 深圳"), ("生日", "2000.05.20")], scale: s)
                archiveStatusInfoCard(title: "我的事业", icon: "figure.run.circle.fill", tint: Color(red: 0.31, green: 0.55, blue: 0.90), rows: [("主线目标", "世界的产品"), ("当前项目", "OUS"), ("阶段", "产品验证期")], scale: s)
            }

            HStack(spacing: 22 * s) {
                archiveStatusDonutCard(title: "我的资产", scale: s)
                archiveStatusInfoCard(title: "我的关系", icon: "heart.fill", tint: Color(red: 0.92, green: 0.28, blue: 0.42), rows: [("家人", "5"), ("朋友", "18"), ("伙伴", "9"), ("导师", "3")], scale: s)
            }

            HStack(spacing: 22 * s) {
                archiveStatusInfoCard(title: "我的信念", icon: "star.fill", tint: Color(red: 0.95, green: 0.66, blue: 0.13), rows: [("", "长期主义"), ("", "创造价值"), ("", "保持真诚"), ("", "持续成长")], scale: s)
                archiveStatusInfoCard(title: "我的未来", icon: "safari.fill", tint: Color(red: 0.58, green: 0.33, blue: 0.88), rows: [("1年目标", "完成MVP验证"), ("3年目标", "100万用户"), ("5年目标", "财务自由"), ("10年愿景", "创造影响力")], scale: s)
            }
        }
    }

    private func archiveStatusInfoCard(title: String, icon: String, tint: Color, rows: [(String, String)], scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 19 * s) {
            archiveStatusCardHeader(title: title, icon: icon, tint: tint, scale: s)
            VStack(spacing: 17 * s) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack {
                        if row.0.isEmpty {
                            Image(systemName: "star.fill")
                                .font(.system(size: 22 * s, weight: .bold))
                                .foregroundStyle(tint)
                            Text(row.1)
                                .font(.system(size: 25 * s, weight: .bold))
                                .foregroundStyle(Color.black.opacity(0.72))
                            Spacer()
                        } else {
                            Text(row.0)
                                .font(.system(size: 25 * s, weight: .bold))
                                .foregroundStyle(Color.black.opacity(0.45))
                                .frame(width: 116 * s, alignment: .leading)
                            Text(row.1)
                                .font(.system(size: 25 * s, weight: .black))
                                .foregroundStyle(Color.black.opacity(0.78))
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                            Spacer()
                        }
                    }
                }
            }
            .padding(.top, 6 * s)
            Spacer()
            archiveStatusMoreLink(scale: s)
        }
        .padding(20 * s)
        .frame(width: 341 * s, height: 332 * s, alignment: .topLeading)
        .background(archiveStatusSolidCard(scale: s))
    }

    private func archiveStatusDonutCard(title: String, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 19 * s) {
            archiveStatusCardHeader(title: title, icon: "wallet.pass.fill", tint: Color(red: 0.28, green: 0.70, blue: 0.54), scale: s)
            HStack(spacing: 22 * s) {
                ZStack {
                    Circle()
                        .stroke(Color(red: 0.90, green: 0.94, blue: 0.98), lineWidth: 17 * s)
                        .frame(width: 118 * s, height: 118 * s)
                    Circle()
                        .trim(from: 0, to: 0.35)
                        .stroke(Color(red: 0.31, green: 0.72, blue: 0.55), style: StrokeStyle(lineWidth: 17 * s, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 118 * s, height: 118 * s)
                    Circle()
                        .trim(from: 0.35, to: 0.80)
                        .stroke(Color(red: 0.38, green: 0.56, blue: 0.94), style: StrokeStyle(lineWidth: 17 * s, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 118 * s, height: 118 * s)
                    Circle()
                        .trim(from: 0.80, to: 1.0)
                        .stroke(Color(red: 0.55, green: 0.45, blue: 0.90), style: StrokeStyle(lineWidth: 17 * s, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 118 * s, height: 118 * s)
                }
                VStack(alignment: .leading, spacing: 12 * s) {
                    archiveStatusLegend(color: Color(red: 0.31, green: 0.72, blue: 0.55), label: "财务资产", value: "35%", scale: s)
                    archiveStatusLegend(color: Color(red: 0.38, green: 0.56, blue: 0.94), label: "能力资产", value: "45%", scale: s)
                    archiveStatusLegend(color: Color(red: 0.55, green: 0.45, blue: 0.90), label: "资源资产", value: "20%", scale: s)
                    Text("3 资产")
                        .font(.system(size: 25 * s, weight: .black))
                        .foregroundStyle(Color.black.opacity(0.68))
                }
            }
            Spacer()
            archiveStatusMoreLink(scale: s)
        }
        .padding(20 * s)
        .frame(width: 341 * s, height: 332 * s, alignment: .topLeading)
        .background(archiveStatusSolidCard(scale: s))
    }

    private func archiveStatusCardHeader(title: String, icon: String, tint: Color, scale s: CGFloat) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 21 * s, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 28 * s, height: 28 * s)
                .background(Circle().fill(tint.opacity(0.13)))
            Text(title)
                .font(.system(size: 27 * s, weight: .black))
                .foregroundStyle(Color.black.opacity(0.83))
            Spacer()
            Text("编辑")
                .font(.system(size: 18 * s, weight: .black))
                .foregroundStyle(Color.black.opacity(0.46))
                .padding(.horizontal, 12 * s)
                .frame(height: 27 * s)
                .background(Capsule().fill(Color.black.opacity(0.04)))
        }
    }

    private func archiveStatusLegend(color: Color, label: String, value: String, scale s: CGFloat) -> some View {
        HStack(spacing: 7 * s) {
            Circle().fill(color).frame(width: 10 * s, height: 10 * s)
            Text(label)
                .font(.system(size: 22 * s, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.46))
            Text(value)
                .font(.system(size: 22 * s, weight: .black))
                .foregroundStyle(Color.black.opacity(0.76))
        }
    }

    private func archiveStatusMoreLink(scale s: CGFloat) -> some View {
        HStack(spacing: 7 * s) {
            Text("查看更多")
            Image(systemName: "chevron.right")
        }
        .font(.system(size: 22 * s, weight: .black))
        .foregroundStyle(Color(red: 0.19, green: 0.42, blue: 0.72))
    }

    private func archiveStatusSolidCard(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 12 * s, style: .continuous)
            .fill(Color.white)
            .shadow(color: Color(red: 0.18, green: 0.28, blue: 0.45).opacity(0.05), radius: 13 * s, y: 5 * s)
    }
}

private struct MyWorldAIInsightPage: View {
    let onOpenTrack: () -> Void
    let onOpenRecord: () -> Void
    let onOpenArchive: () -> Void

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = max(geo.size.height, UIScreen.main.bounds.height)
            let s = min(w / 853, h / 1844)
            let canvasW = 853 * s
            let ox = (w - canvasW) / 2
            let navBottomPadding = max(18 * s, geo.safeAreaInsets.bottom + 8 * s)

            ZStack(alignment: .topLeading) {
                Color(red: 0.985, green: 0.975, blue: 0.945)
                    .ignoresSafeArea()

                aiInsightHeader(scale: s)
                    .offset(x: ox)
                    .zIndex(20)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 0) {
                        aiPortraitCard(scale: s)
                            .padding(.top, 463 * s)
                        aiJourneyHeader(scale: s)
                            .padding(.top, 36 * s)
                        aiJourney(scale: s)
                            .padding(.top, 20 * s)
                    }
                    .frame(width: canvasW, alignment: .top)
                    .offset(x: ox)
                    .padding(.bottom, max(170 * s, geo.safeAreaInsets.bottom + 136 * s))
                }
                .frame(width: w, height: h)

                aiInsightBottomNav(scale: s)
                    .position(x: w / 2, y: h - navBottomPadding - 62 * s)
                    .zIndex(50)
            }
            .frame(width: w, height: h)
            .ignoresSafeArea()
        }
    }

    private func aiInsightHeader(scale s: CGFloat) -> some View {
        ZStack(alignment: .top) {
            Color(red: 0.852, green: 0.928, blue: 0.982)
                .frame(width: 853 * s, height: 110 * s)

            Image("815")
                .renderingMode(.original)
                .resizable()
                .scaledToFill()
                .frame(width: 853 * s, height: 338 * s)
                .clipped()
                .offset(y: 105 * s)
        }
        .frame(width: 853 * s, height: 443 * s, alignment: .top)
    }

    private func aiPortraitCard(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 14 * s) {
            Text("✦ AI眼中的你")
                .font(.system(size: 34 * s, weight: .black))
                .foregroundStyle(Color(red: 0.08, green: 0.19, blue: 0.36))

            Text("你是一个深度思考、追求创造价值的人，\n过去几年，你正在从“寻找答案”走向“创造答案”。")
                .font(.system(size: 24 * s, weight: .medium))
                .foregroundStyle(Color(red: 0.10, green: 0.18, blue: 0.29).opacity(0.86))
                .lineSpacing(8 * s)
                .lineLimit(1)

            HStack(spacing: 0) {
                aiMetric(icon: "doc.text.fill", label: "人生记录", value: "128", unit: "条", tint: Color(red: 0.28, green: 0.58, blue: 0.90), scale: s)
                aiMetric(icon: "link", label: "事件连接", value: "32", unit: "条", tint: Color(red: 0.31, green: 0.67, blue: 0.51), scale: s)
                aiMetric(icon: "chart.line.uptrend.xyaxis", label: "认知变化", value: "18", unit: "次", tint: Color(red: 0.82, green: 0.62, blue: 0.25), scale: s)
                aiMetric(icon: "questionmark", label: "未解问题", value: "7", unit: "个", tint: Color(red: 0.58, green: 0.43, blue: 0.84), scale: s)
            }
        }
        .padding(.horizontal, 28 * s)
        .padding(.vertical, 18 * s)
        .frame(width: 780 * s, height: 236 * s, alignment: .topLeading)
        .background(aiInsightCard(scale: s))
    }

    private func aiMetric(icon: String, label: String, value: String, unit: String, tint: Color, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8 * s) {
            HStack(spacing: 8 * s) {
                Image(systemName: icon)
                    .font(.system(size: 20 * s, weight: .bold))
                    .foregroundStyle(tint)
                Text(label)
                    .font(.system(size: 20 * s, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.62))
            }
            HStack(alignment: .firstTextBaseline, spacing: 5 * s) {
                Text(value)
                    .font(.system(size: 34 * s, weight: .black))
                    .foregroundStyle(Color(red: 0.08, green: 0.16, blue: 0.29))
                Text(unit)
                    .font(.system(size: 18 * s, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.58))
            }
        }
        .frame(width: 181 * s, height: 74 * s, alignment: .leading)
    }

    private func aiJourneyHeader(scale s: CGFloat) -> some View {
        HStack {
            HStack(spacing: 12 * s) {
                Image(systemName: "point.3.connected.trianglepath.dotted")
                    .font(.system(size: 27 * s, weight: .black))
                Text("你的人生理解旅程")
                    .font(.system(size: 34 * s, weight: .black))
            }
            Spacer()
            Text("当前进度 〉")
                .font(.system(size: 21 * s, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.45))
        }
        .foregroundStyle(Color(red: 0.08, green: 0.16, blue: 0.29))
        .frame(width: 780 * s, height: 54 * s)
    }

    private func aiJourney(scale s: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Color(red: 0.49, green: 0.74, blue: 0.91).opacity(0.38))
                .frame(width: 4 * s, height: 800 * s)
                .position(x: 76 * s, y: 420 * s)

            VStack(spacing: 18 * s) {
                aiStageRow(number: "01", title: "人生模式分析", subtitle: "发现你反复出现的行为、思维和情绪模式", progress: "已识别 8 种核心模式", icon: "scope", thumbnail: "0bf5", tint: Color(red: 0.25, green: 0.60, blue: 0.96), scale: s)
                aiStageRow(number: "02", title: "人生因果链", subtitle: "连接你的经历、发现事件之间的因果关系", progress: "已建立 32 条因果链", icon: "link", thumbnail: "0c4e25b8", tint: Color(red: 0.31, green: 0.72, blue: 0.51), scale: s)
                aiStageRow(number: "03", title: "人生转折点识别", subtitle: "识别影响你人生走向的关键转折时刻", progress: "已识别 12 个转折点", icon: "signpost.right.fill", thumbnail: "0d4b", tint: Color(red: 1.00, green: 0.67, blue: 0.29), scale: s)
                aiStageRow(number: "04", title: "选择分析", subtitle: "回顾重要选择，分析背后的原因与影响", progress: "已分析 18 个关键选择", icon: "arrow.triangle.branch", thumbnail: "3f30", tint: Color(red: 0.56, green: 0.43, blue: 0.88), scale: s)
                aiStageRow(number: "05", title: "认知变化地图", subtitle: "记录每一次认知升级，见证思想的进化", progress: "已记录 18 次认知升级", icon: "chart.line.uptrend.xyaxis", thumbnail: "4c7", tint: Color(red: 0.25, green: 0.72, blue: 0.75), scale: s)
                aiStageRow(number: "06", title: "未完成人生问题", subtitle: "那些一直在思考，却还没有答案的问题", progress: "探索中 7 个问题", icon: "questionmark", thumbnail: "4e4", tint: Color(red: 1.00, green: 0.66, blue: 0.30), scale: s)
            }
        }
        .frame(width: 800 * s, height: 882 * s, alignment: .topLeading)
    }

    private func aiStageRow(number: String, title: String, subtitle: String, progress: String, icon: String, thumbnail: String, tint: Color, scale s: CGFloat) -> some View {
        HStack(spacing: 18 * s) {
            Circle()
                .fill(tint)
                .frame(width: 72 * s, height: 72 * s)
                .overlay(Image(systemName: icon).font(.system(size: 32 * s, weight: .bold)).foregroundStyle(Color.white))
                .shadow(color: tint.opacity(0.25), radius: 9 * s, y: 4 * s)

            VStack(alignment: .leading, spacing: 8 * s) {
                HStack(spacing: 12 * s) {
                    Text(number)
                        .font(.system(size: 23 * s, weight: .black))
                        .foregroundStyle(tint)
                    Text(title)
                        .font(.system(size: 29 * s, weight: .black))
                        .foregroundStyle(Color(red: 0.08, green: 0.16, blue: 0.29))
                }
                Text(subtitle)
                    .font(.system(size: 20 * s, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.60))
                    .lineLimit(1)
                Text(progress)
                    .font(.system(size: 19 * s, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.60))
            }

            Spacer(minLength: 0)

            Image(thumbnail)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: 118 * s, height: 86 * s)

            Image(systemName: "chevron.right")
                .font(.system(size: 20 * s, weight: .bold))
                .foregroundStyle(tint.opacity(0.72))
        }
        .padding(.horizontal, 18 * s)
        .frame(width: 800 * s, height: 132 * s)
        .background(
            RoundedRectangle(cornerRadius: 24 * s, style: .continuous)
                .fill(Color.white.opacity(0.78))
                .shadow(color: Color(red: 0.20, green: 0.43, blue: 0.62).opacity(0.06), radius: 12 * s, y: 5 * s)
        )
    }

    private func aiInsightBottomNav(scale s: CGFloat) -> some View {
        HStack(spacing: 52 * s) {
            aiInsightNavItem(asset: "7a74", title: "人生轨迹", selected: false, scale: s, action: onOpenTrack)
            aiInsightNavItem(asset: "abd4e", title: "人生记录", selected: false, scale: s, action: onOpenRecord)
            aiInsightNavItem(asset: "0b0", title: "AI洞察", selected: true, scale: s, action: {})
            aiInsightNavItem(asset: "0256", title: "人生档案", selected: false, scale: s, action: onOpenArchive)
        }
        .frame(width: 813 * s, height: 124 * s)
        .background(
            RoundedRectangle(cornerRadius: 38 * s, style: .continuous)
                .fill(Color.white.opacity(0.88))
                .shadow(color: Color(red: 0.14, green: 0.32, blue: 0.48).opacity(0.18), radius: 18 * s, y: 8 * s)
        )
    }

    private func aiInsightNavItem(asset: String, title: String, selected: Bool, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6 * s) {
                Image(asset)
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 58 * s, height: 58 * s)
                    .opacity(selected ? 1 : 0.64)
                Text(title)
                    .font(.system(size: 25 * s, weight: selected ? .black : .semibold))
                    .foregroundStyle(selected ? Color(red: 0.04, green: 0.44, blue: 0.90) : Color(red: 0.08, green: 0.16, blue: 0.26).opacity(0.70))
            }
            .frame(width: 132 * s, height: 98 * s)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func aiInsightCard(scale s: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 24 * s, style: .continuous)
            .fill(Color.white.opacity(0.90))
            .shadow(color: Color(red: 0.14, green: 0.34, blue: 0.54).opacity(0.10), radius: 18 * s, y: 8 * s)
    }
}

#if DEBUG
#Preview("My World") {
    MyWorldOverviewPage(onBack: {}, onOpenSecondaryPage: { _ in }, onOpenBackpack: {}, onStartAction: {}, onOpenShop: {})
}
#endif
