import SwiftUI
import UIKit

struct CharacterAppearanceModalReplica: View {
    let onClose: () -> Void
    let onSave: (CharacterAppearanceSelection) -> Void

    @State private var selectedCategory: CharacterAppearanceCategory = .hair
    @State private var draftSelection: CharacterAppearanceSelection

    init(
        initialSelection: CharacterAppearanceSelection,
        onClose: @escaping () -> Void,
        onSave: @escaping (CharacterAppearanceSelection) -> Void
    ) {
        self.onClose = onClose
        self.onSave = onSave
        var normalizedSelection = initialSelection
        normalizedSelection.hair = CharacterHairSelectionStore.normalizedHairAsset(
            initialSelection.hair
        )
        normalizedSelection.back = ""
        _draftSelection = State(initialValue: normalizedSelection)
    }

    private let ink = Color(red: 0.18, green: 0.13, blue: 0.09)
    private let mutedInk = Color(red: 0.44, green: 0.37, blue: 0.28)
    private let parchment = Color(red: 0.95, green: 0.89, blue: 0.81)
    private let cardFill = Color(red: 0.98, green: 0.94, blue: 0.88)
    private let blue = Color(red: 0.03, green: 0.35, blue: 0.64)
    private let orange = Color(red: 1.0, green: 0.64, blue: 0.03)

    private var currentItems: [CharacterAppearanceItem] {
        CharacterAppearanceCatalog.items(for: selectedCategory)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            shell
            previewPanel
            wardrobePanel
            equipmentPanel
            actionButtons
            titleBar
        }
        .frame(
            width: CharacterInfoModalReplica.referenceSize.width,
            height: CharacterInfoModalReplica.referenceSize.height,
            alignment: .topLeading
        )
        .clipped()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("装扮")
        .accessibilityIdentifier("action.characterAppearanceModal")
    }

    private var shell: some View {
        RoundedRectangle(cornerRadius: 30, style: .continuous)
            .fill(parchment)
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(Color(red: 0.47, green: 0.40, blue: 0.32), lineWidth: 4)
            )
            .frame(width: 1142, height: 1326)
            .position(x: 583, y: 674)
    }

    private var titleBar: some View {
        ZStack {
            UnevenRoundedRectangle(
                topLeadingRadius: 26,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: 26,
                style: .continuous
            )
            .fill(
                LinearGradient(
                    colors: [Color(red: 0.03, green: 0.39, blue: 0.71), Color(red: 0.02, green: 0.24, blue: 0.48)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(alignment: .top) {
                Rectangle().fill(Color.white.opacity(0.22)).frame(height: 3)
            }

            Text("装扮")
                .font(.system(size: 49, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.30), radius: 2, y: 2)

            Button(action: onClose) {
                ZStack {
                    AppearanceCloseBadgeShape()
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.96, green: 0.21, blue: 0.15), Color(red: 0.65, green: 0.03, blue: 0.03)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(AppearanceCloseBadgeShape().stroke(Color(red: 0.38, green: 0.03, blue: 0.02), lineWidth: 5))
                        .shadow(color: .black.opacity(0.40), radius: 5, y: 5)

                    Image(systemName: "xmark")
                        .font(.system(size: 50, weight: .black))
                        .foregroundStyle(.white)
                }
                .frame(width: 94, height: 102)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("关闭装扮")
            .accessibilityIdentifier("action.characterAppearanceModal.close")
            .position(x: 1098, y: 47)
        }
        .frame(width: 1142, height: 96)
        .position(x: 583, y: 54)
    }

    private var previewPanel: some View {
        ZStack {
            Image("67c16")
                .resizable()
                .interpolation(.high)
                .scaledToFill()
                .frame(width: 522, height: 952)
                .clipped()

            LinearGradient(
                colors: [Color.clear, parchment.opacity(0.10), parchment.opacity(0.90)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(width: 522, height: 220)
            .position(x: 261, y: 846)

            CharacterAppearancePreview(selection: draftSelection)
                .frame(width: 540, height: 850)
                .shadow(color: .black.opacity(0.24), radius: 9, y: 7)
                .position(x: 255, y: 455)

        }
        .frame(width: 522, height: 952)
        .position(x: 273, y: 572)
        .clipped()
    }

    private var wardrobePanel: some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Color(red: 0.95, green: 0.89, blue: 0.81))
                .frame(width: 620, height: 952)

            categoryTabs
                .position(x: 310, y: 78)
                .zIndex(2)
                .allowsHitTesting(true)

            LazyVGrid(
                columns: [GridItem(.fixed(274), spacing: 20), GridItem(.fixed(274), spacing: 20)],
                spacing: 18
            ) {
                ForEach(currentItems) { item in
                    hairCard(item)
                }
            }
            .frame(width: 568)
            .position(x: 310, y: 514)
            .zIndex(1)
        }
        .frame(width: 620, height: 952)
        .position(x: 844, y: 572)
    }

    private var categoryTabs: some View {
        HStack(spacing: 7) {
            categoryButton(category: .hair, systemName: "person.crop.circle", assetName: nil)
            categoryButton(category: .top, systemName: nil, assetName: "6be1")
            categoryButton(
                category: .pants,
                systemName: nil,
                assetName: selectedCategory == .pants ? "82a1" : "ea78"
            )
            categoryButton(category: .shoes, systemName: nil, assetName: "afb0")
            categoryButton(category: .accessory, systemName: nil, assetName: "a85")
            categoryButton(category: .back, systemName: nil, assetName: "64d8")
        }
        .frame(width: 592, height: 124)
    }

    private func categoryButton(
        category: CharacterAppearanceCategory,
        systemName: String?,
        assetName: String?
    ) -> some View {
        Button {
            selectedCategory = category
        } label: {
            VStack(spacing: 3) {
                if let systemName {
                    Image(systemName: systemName)
                        .font(.system(size: 49, weight: .black))
                } else if let assetName {
                    appearanceAsset(assetName, width: 58, height: 58)
                }
                Text(category.rawValue)
                    .font(.system(size: 26, weight: .black))
                    .lineLimit(1)
            }
            .foregroundStyle(selectedCategory == category ? .white : ink)
            .frame(width: 92, height: 118)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(selectedCategory == category ? blue : cardFill.opacity(0.55))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(selectedCategory == category ? Color.white.opacity(0.35) : Color(red: 0.73, green: 0.65, blue: 0.54).opacity(0.55), lineWidth: 2)
                    )
                    .shadow(color: .black.opacity(selectedCategory == category ? 0.18 : 0.04), radius: 4, y: 3)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("装扮分类：\(category.rawValue)")
    }

    private func hairCard(_ item: CharacterAppearanceItem) -> some View {
        let selected = draftSelection[selectedCategory] == item.assetName

        return Button {
            guard !item.locked else { return }
            draftSelection[selectedCategory] = item.assetName
        } label: {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 4) {
                    equipmentThumbnail(item, width: 202, height: 134)
                        .grayscale(item.locked ? 0.75 : 0)
                        .opacity(item.locked ? 0.78 : 1)

                    Text(item.title)
                        .font(.system(size: 28, weight: .black))
                        .foregroundStyle(ink)
                        .lineLimit(1)

                    HStack(spacing: 8) {
                        ForEach(0..<5, id: \.self) { index in
                            Image(systemName: "star.fill")
                                .font(.system(size: 23, weight: .black))
                                .foregroundStyle(index < item.rating ? orange : Color(red: 0.69, green: 0.66, blue: 0.61))
                        }
                    }
                }
                .frame(width: 274, height: 216)

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 40, weight: .black))
                        .foregroundStyle(Color(red: 0.30, green: 0.62, blue: 0.18))
                        .background(Circle().fill(.white).padding(5))
                        .padding(10)
                } else if item.locked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 29, weight: .black))
                        .foregroundStyle(Color(red: 0.55, green: 0.45, blue: 0.33))
                        .padding(14)
                }
            }
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(cardFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(selected ? blue : Color(red: 0.66, green: 0.60, blue: 0.51), lineWidth: selected ? 4 : 2)
                    )
                    .shadow(color: .black.opacity(0.14), radius: 4, y: 4)
            )
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(item.locked)
        .accessibilityLabel(item.locked ? "\(item.title)，未解锁" : item.title)
    }

    private var equipmentSidecard: some View {
        VStack(alignment: .leading, spacing: 4) {
            equipmentRow(asset: "c45e", name: "探险外套", detail: "主线推进成长值", value: "+5%")
            equipmentRow(asset: "bff61", name: "海风长靴", detail: "专注局经验", value: "+3%")
            equipmentRow(asset: "ee2e9", name: "星辰徽章", detail: "完成任务成长值", value: "+4%")
            equipmentRow(asset: "b371", name: "旅行背包", detail: "行动完成额外", value: "+2 晶石")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(width: 490, height: 156, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(cardFill.opacity(0.88))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.72), lineWidth: 2))
        )
    }

    private var equipmentPanel: some View {
        ZStack {
            equipmentSidecard
                .position(x: 228, y: 92)

            ratingPanel
                .position(x: 914, y: 92)
        }
        .frame(width: 1076, height: 184)
        .position(x: 583, y: 1055)
    }

    private func equipmentRow(asset: String, name: String, detail: String, value: String) -> some View {
        HStack(spacing: 8) {
            appearanceAsset(asset, width: 36, height: 29)
            Text(name + "：")
                .font(.system(size: 20, weight: .black))
                .foregroundStyle(ink)
                .frame(width: 120, alignment: .leading)
            Text(detail)
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(mutedInk)
            Spacer(minLength: 2)
            Text(value)
                .font(.system(size: 20, weight: .black))
                .foregroundStyle(value.contains("晶石") ? blue : Color(red: 0.28, green: 0.55, blue: 0.12))
                .lineLimit(1)
        }
        .frame(width: 462, height: 31)
    }

    private var ratingPanel: some View {
        VStack(spacing: 5) {
            Text("评级")
                .font(.system(size: 23, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 302, height: 38)
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.73, green: 0.49, blue: 0.18), Color(red: 0.55, green: 0.34, blue: 0.10)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            HStack(spacing: 9) {
                ForEach(["C", "B"], id: \.self) { grade in
                    gradeBox(grade, selected: false)
                }
                ZStack {
                    AppearanceGradeShield()
                        .fill(LinearGradient(colors: [Color(red: 1.0, green: 0.75, blue: 0.12), Color(red: 0.70, green: 0.31, blue: 0.03)], startPoint: .top, endPoint: .bottom))
                        .overlay(AppearanceGradeShield().stroke(ink, lineWidth: 4))
                    Text("A")
                        .font(.system(size: 37, weight: .black))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.50), radius: 2, y: 2)
                }
                .frame(width: 60, height: 66)
                gradeBox("S级", selected: false)
            }

            Text("当前评级： A 级")
                .font(.system(size: 23, weight: .black))
                .foregroundStyle(ink)
        }
        .frame(width: 302, height: 166)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(cardFill)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color(red: 0.73, green: 0.50, blue: 0.21), lineWidth: 3)
                )
        )
        .clipped()
    }

    private func gradeBox(_ grade: String, selected: Bool) -> some View {
        Text(grade)
            .font(.system(size: 25, weight: .black))
            .foregroundStyle(Color(red: 0.42, green: 0.39, blue: 0.35))
            .frame(width: 52, height: 48)
            .background(RoundedRectangle(cornerRadius: 9).fill(Color(red: 0.88, green: 0.83, blue: 0.76)))
    }

    private var actionButtons: some View {
        HStack(spacing: 48) {
            Button {
                onSave(draftSelection)
            } label: {
                Label("保存装扮", systemImage: "sparkles")
                    .font(.system(size: 32, weight: .black))
                    .foregroundStyle(.white)
                    .frame(width: 375, height: 66)
                    .background(
                        LinearGradient(
                            colors: [Color(red: 1.0, green: 0.69, blue: 0.06), Color(red: 0.91, green: 0.45, blue: 0.01)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                    )
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color(red: 0.49, green: 0.26, blue: 0.02), lineWidth: 3))
                    .shadow(color: .black.opacity(0.22), radius: 4, y: 4)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("action.characterAppearanceModal.save")

            Button(action: {}) {
                Label("查看来源", systemImage: "tshirt.fill")
                    .font(.system(size: 32, weight: .black))
                    .foregroundStyle(.white)
                    .frame(width: 375, height: 66)
                    .background(
                        LinearGradient(
                            colors: [Color(red: 0.08, green: 0.52, blue: 0.91), Color(red: 0.02, green: 0.27, blue: 0.64)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                    )
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color(red: 0.01, green: 0.20, blue: 0.47), lineWidth: 3))
                    .shadow(color: .black.opacity(0.22), radius: 4, y: 4)
            }
            .buttonStyle(.plain)
        }
        .frame(width: 860, height: 72)
        .position(x: 583, y: 1190)
    }

    @ViewBuilder
    private func equipmentThumbnail(
        _ item: CharacterAppearanceItem,
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        switch selectedCategory {
        case .hair:
            hairOnlyThumbnail(
                hairOnlyThumbnailAssetName(for: item.assetName),
                width: width,
                height: height
            )
        case .accessory:
            appearanceAsset(
                "accessory_thumbnail_\(item.assetName)",
                width: width,
                height: height
            )
        case .back:
            appearanceAsset(
                backThumbnailAssetName(for: item.assetName),
                width: width,
                height: height
            )
        case .top:
            croppedEquipmentAsset(
                childTopThumbnailAssetName(for: item.assetName),
                width: width,
                height: height,
                scale: 1.15,
                offsetY: 45
            )
        case .pants, .shoes:
            let assetName = selectedCategory.wearableAssetName(for: item.assetName)
            let scale: CGFloat = selectedCategory == .pants ? 1.6 : 1.8
            let offsetY: CGFloat = selectedCategory == .pants ? -45 : -220
            croppedEquipmentAsset(
                assetName,
                width: width,
                height: height,
                scale: scale,
                offsetY: offsetY
            )
        default:
            appearanceAsset(item.assetName, width: width, height: height)
        }
    }

    private func hairOnlyThumbnailAssetName(for assetName: String) -> String {
        switch assetName {
        case "6bd": return "6bd"
        case "27e": return "27e"
        case "50f": return "50f"
        case "62": return "62 1"
        case "51": return "51"
        case "df": return "df"
        default: return "6bd"
        }
    }

    private func backThumbnailAssetName(for assetName: String) -> String {
        switch assetName {
        case "6bbf": return "20_b"
        case "8eb7": return "23_r"
        case "059c2": return "19_a"
        case "417c": return "21_tel"
        case "fe60": return "25_a"
        default: return "20_b"
        }
    }

    private func hairOnlyThumbnail(
        _ name: String,
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        appearanceAsset(name, width: width, height: height)
            .allowsHitTesting(false)
    }

    private func childTopThumbnailAssetName(for assetName: String) -> String {
        switch assetName {
        case "4b8d": return "wear_top_4b8d"
        case "0877f": return "wear_top_0877f"
        case "4326": return "wear_top_4326"
        case "a3075": return "wear_top_a3075"
        case "c198f": return "wear_top_c198f"
        case "cd96": return "wear_top_cd96"
        default: return "wear_top_4b8d"
        }
    }

    @ViewBuilder
    private func croppedEquipmentAsset(
        _ name: String,
        width: CGFloat,
        height: CGFloat,
        scale: CGFloat,
        offsetY: CGFloat
    ) -> some View {
        if UIImage(named: name) != nil {
            Image(name)
                .renderingMode(.original)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFill()
                .scaleEffect(scale)
                .offset(y: offsetY)
                .frame(width: width, height: height)
                .clipped()
                .allowsHitTesting(false)
        } else {
            Color.clear.frame(width: width, height: height)
        }
    }

    @ViewBuilder
    private func appearanceAsset(_ name: String, width: CGFloat, height: CGFloat) -> some View {
        if UIImage(named: name) != nil {
            Image(name)
                .renderingMode(.original)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFit()
                .frame(width: width, height: height)
        } else {
            Color.clear.frame(width: width, height: height)
        }
    }
}

private struct AppearanceCloseBadgeShape: Shape {
    func path(in rect: CGRect) -> Path {
        let points = [
            CGPoint(x: 0.50, y: 0.00), CGPoint(x: 0.91, y: 0.22),
            CGPoint(x: 1.00, y: 0.66), CGPoint(x: 0.71, y: 0.96),
            CGPoint(x: 0.50, y: 1.00), CGPoint(x: 0.13, y: 0.76),
            CGPoint(x: 0.00, y: 0.58), CGPoint(x: 0.02, y: 0.25),
        ]
        var path = Path()
        path.move(to: CGPoint(x: points[0].x * rect.width, y: points[0].y * rect.height))
        for point in points.dropFirst() {
            path.addLine(to: CGPoint(x: point.x * rect.width, y: point.y * rect.height))
        }
        path.closeSubpath()
        return path
    }
}

private struct AppearanceGradeShield: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX * 0.92, y: rect.height * 0.22))
        path.addLine(to: CGPoint(x: rect.width * 0.82, y: rect.height * 0.78))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.width * 0.18, y: rect.height * 0.78))
        path.addLine(to: CGPoint(x: rect.width * 0.08, y: rect.height * 0.22))
        path.closeSubpath()
        return path
    }
}
