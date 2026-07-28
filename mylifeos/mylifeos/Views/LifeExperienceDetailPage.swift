import PhotosUI
import SwiftUI
import UIKit

struct LifeExperienceDetailPage: View {
    let recordID: String
    @ObservedObject var store: LifeExperienceStore
    let onBack: () -> Void
    let onLocateTimeline: (String) -> Void
    let onSelectRelated: (String) -> Void
    let onDeleted: () -> Void

    @State private var showEdit = false
    @State private var showSupplement = false
    @State private var showMore = false
    @State private var showShare = false
    @State private var showDeleteConfirmation = false
    @State private var showStageReview = false

    private var record: LifeExperienceRecord? { store.record(id: recordID) }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = max(geo.size.height, UIScreen.main.bounds.height)
            let scale = width / 405
            let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())
            let safeBottom = max(geo.safeAreaInsets.bottom, AppSafeAreaInset.keyWindowBottom())

            if let record {
                ZStack(alignment: .top) {
                    Color(red: 0.965, green: 0.976, blue: 0.982).ignoresSafeArea()

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 0) {
                            hero(record, width: width, safeTop: safeTop, scale: scale)
                            content(record, scale: scale)
                                .offset(y: -18 * scale)
                        }
                        .padding(.bottom, safeBottom + 98 * scale)
                    }
                    .frame(width: width, height: height)

                    topControls(record, width: width, safeTop: safeTop, scale: scale)
                    bottomBar(width: width, height: height, safeBottom: safeBottom, scale: scale)
                }
                .frame(width: width, height: height)
                .ignoresSafeArea()
                .sheet(isPresented: $showEdit) {
                    LifeExperienceEditSheet(record: record) { updated in
                        if store.update(updated) { showEdit = false }
                    }
                }
                .sheet(isPresented: $showSupplement) {
                    LifeExperienceSupplementSheet { text, imageData in
                        if store.addSupplement(id: record.id, text: text, imageData: imageData) {
                            showSupplement = false
                        }
                    }
                }
                .sheet(isPresented: $showShare) {
                    ShareLink(item: "\(record.year)年 · \(record.title)\n\(record.story)") {
                        Label("分享这段经历", systemImage: "square.and.arrow.up")
                            .font(.system(size: 18, weight: .bold))
                            .frame(maxWidth: .infinity, minHeight: 56)
                    }
                    .padding(28)
                    .presentationDetents([.height(150)])
                }
                .fullScreenCover(isPresented: $showStageReview) {
                    LifeExperienceStageReviewPage(
                        recordID: record.id,
                        store: store,
                        onBack: { showStageReview = false },
                        onLocateTimeline: onLocateTimeline,
                        onDeleted: onDeleted
                    )
                }
                .confirmationDialog("更多操作", isPresented: $showMore, titleVisibility: .visible) {
                    Button("分享") { showShare = true }
                    Button("删除经历", role: .destructive) { showDeleteConfirmation = true }
                    Button("取消", role: .cancel) {}
                }
                .alert("确认删除这段经历？", isPresented: $showDeleteConfirmation) {
                    Button("删除", role: .destructive) {
                        if store.delete(id: record.id) { onDeleted() }
                    }
                    Button("取消", role: .cancel) {}
                } message: {
                    Text("相关图片和关联记录也会同步清理，此操作无法撤销。")
                }
                .alert("保存失败", isPresented: Binding(
                    get: { store.errorMessage != nil },
                    set: { if !$0 { store.clearError() } }
                )) {
                    Button("知道了") { store.clearError() }
                } message: {
                    Text(store.errorMessage ?? "未知错误")
                }
            }
        }
    }

    private func hero(_ record: LifeExperienceRecord, width: CGFloat, safeTop: CGFloat, scale s: CGFloat) -> some View {
        ZStack(alignment: .bottomLeading) {
            Image("1f4")
                .resizable()
                .scaledToFill()
                .frame(width: width, height: safeTop + 245 * s)
                .clipped()
                .overlay(
                    LinearGradient(colors: [.clear, .black.opacity(0.68)], startPoint: .center, endPoint: .bottom)
                )

            VStack(alignment: .leading, spacing: 7 * s) {
                Text("\(record.year)年")
                    .font(.system(size: 13 * s, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8 * s)
                    .frame(height: 24 * s)
                    .background(Capsule().fill(.white.opacity(0.20)))
                Text(record.title)
                    .font(.system(size: 30 * s, weight: .black))
                    .foregroundStyle(.white)
                Text(record.yearTagline)
                    .font(.system(size: 14 * s, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.94))
            }
            .padding(.leading, 26 * s)
            .padding(.bottom, 35 * s)
        }
        .frame(width: width, height: safeTop + 245 * s)
    }

    private func topControls(_ record: LifeExperienceRecord, width: CGFloat, safeTop: CGFloat, scale s: CGFloat) -> some View {
        HStack {
            roundButton("chevron.left", scale: s, action: onBack)
            Spacer()
            roundButton("square.and.pencil", scale: s) { showEdit = true }
            roundButton("ellipsis", scale: s) { showMore = true }
        }
        .padding(.horizontal, 22 * s)
        .padding(.top, safeTop + 8 * s)
        .frame(width: width)
    }

    private func roundButton(_ icon: String, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 17 * s, weight: .bold))
                .foregroundStyle(Color(red: 0.05, green: 0.08, blue: 0.10))
                .frame(width: 43 * s, height: 43 * s)
                .background(Circle().fill(.white.opacity(0.92)))
        }
        .buttonStyle(.plain)
    }

    private func content(_ record: LifeExperienceRecord, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 20 * s) {
            metricRow(record, scale: s)

            VStack(alignment: .leading, spacing: 11 * s) {
                storySectionTitle("那一年发生了什么", icon: "leaf.fill", color: Color(red: 0.28, green: 0.66, blue: 0.47), scale: s)
                if record.experiences.isEmpty {
                    Text("还没有记录这一年的经历")
                        .font(.system(size: 13 * s, weight: .medium))
                        .foregroundStyle(.black.opacity(0.42))
                } else {
                    ForEach(record.experiences) { experience in
                        VStack(alignment: .leading, spacing: 8 * s) {
                            Text(experience.event)
                                .font(.system(size: 14 * s, weight: .bold))
                                .foregroundStyle(.black.opacity(0.82))
                            VStack(alignment: .leading, spacing: 3 * s) {
                                Text("当时环境")
                                    .font(.system(size: 10 * s, weight: .bold))
                                    .foregroundStyle(Color(red: 0.27, green: 0.61, blue: 0.44))
                                Text(experience.environment)
                                    .font(.system(size: 12 * s, weight: .medium))
                                    .foregroundStyle(.black.opacity(0.68))
                            }
                            VStack(alignment: .leading, spacing: 3 * s) {
                                Text("我的感受")
                                    .font(.system(size: 10 * s, weight: .bold))
                                    .foregroundStyle(Color(red: 0.27, green: 0.61, blue: 0.44))
                                Text(experience.feelings)
                                    .font(.system(size: 12 * s, weight: .medium))
                                    .foregroundStyle(.black.opacity(0.68))
                            }
                        }
                        .lineSpacing(4 * s)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(13 * s)
                        .background(
                            RoundedRectangle(cornerRadius: 13 * s, style: .continuous)
                                .fill(Color(red: 0.95, green: 0.98, blue: 0.96))
                        )
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10 * s) {
                storySectionTitle("重要小事", icon: "star.fill", color: Color(red: 0.95, green: 0.72, blue: 0.25), scale: s)
                HStack(alignment: .top, spacing: 4 * s) {
                    VStack(alignment: .leading, spacing: 9 * s) {
                        if record.importantStories.isEmpty {
                            Text("还没有记录重要小事")
                                .font(.system(size: 13 * s, weight: .medium))
                                .foregroundStyle(.black.opacity(0.42))
                        } else {
                            ForEach(record.importantStories) { story in
                                VStack(alignment: .leading, spacing: 4 * s) {
                                    Text(story.event)
                                        .font(.system(size: 13 * s, weight: .bold))
                                        .foregroundStyle(.black.opacity(0.78))
                                    if !story.location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                        Text(story.location)
                                            .font(.system(size: 11 * s, weight: .medium))
                                            .foregroundStyle(.black.opacity(0.48))
                                    }
                                    if !story.meaning.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                        Text(story.meaning)
                                            .font(.system(size: 11 * s, weight: .medium))
                                            .foregroundStyle(.black.opacity(0.62))
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 7 * s)
                                .padding(.horizontal, 9 * s)
                                .background(
                                    RoundedRectangle(cornerRadius: 10 * s, style: .continuous)
                                        .fill(Color(red: 0.995, green: 0.976, blue: 0.91))
                                )
                            }
                        }
                    }
                    Spacer(minLength: 2 * s)
                    Image("a9541")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 118 * s, height: 103 * s)
                        .offset(y: -5 * s)
                }
            }

            VStack(alignment: .leading, spacing: 12 * s) {
                storySectionTitle("我的关键词", icon: "tag.fill", color: Color(red: 0.24, green: 0.43, blue: 0.61), scale: s)
                HStack(spacing: 7 * s) {
                    ForEach(record.keywords.prefix(5), id: \.self) { keyword in
                        Text(keyword)
                            .font(.system(size: 12 * s, weight: .semibold))
                            .foregroundStyle(.black.opacity(0.66))
                            .frame(maxWidth: .infinity)
                            .frame(height: 34 * s)
                            .background(Capsule().fill(keywordColor(keyword, record: record)))
                    }
                }
            }

            if !record.supplements.isEmpty {
                VStack(alignment: .leading, spacing: 9 * s) {
                    storySectionTitle("补充回忆", icon: "plus.circle.fill", color: Color(red: 0.34, green: 0.67, blue: 0.54), scale: s)
                    ForEach(Array(record.supplements.enumerated()), id: \.offset) { _, supplement in
                        Text(supplement)
                            .font(.system(size: 13 * s, weight: .medium))
                            .foregroundStyle(.black.opacity(0.72))
                            .lineSpacing(5 * s)
                    }
                }
            }
        }
        .padding(.horizontal, 26 * s)
        .padding(.top, 28 * s)
        .padding(.bottom, 34 * s)
        .background(UnevenRoundedRectangle(topLeadingRadius: 26 * s, topTrailingRadius: 26 * s).fill(.white))
    }

    private func metricRow(_ record: LifeExperienceRecord, scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            metric(icon: "calendar", value: record.age, label: "年龄", color: Color(red: 0.72, green: 0.59, blue: 0.33), scale: s)
            metricDivider(scale: s)
            metric(icon: "mappin.and.ellipse", value: record.location.replacingOccurrences(of: " ", with: "·"), label: "地点", color: Color(red: 0.91, green: 0.46, blue: 0.36), scale: s)
            metricDivider(scale: s)
            metric(icon: "cloud.sun.fill", value: record.season, label: "季节", color: Color(red: 0.76, green: 0.56, blue: 0.32), scale: s)
        }
        .frame(height: 55 * s)
    }

    private func metric(icon: String, value: String, label: String, color: Color, scale s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            Image(systemName: icon)
                .font(.system(size: 15 * s, weight: .bold))
                .foregroundStyle(color)
            VStack(alignment: .leading, spacing: 4 * s) {
                Text(value)
                    .font(.system(size: 14 * s, weight: .black))
                    .foregroundStyle(.black.opacity(0.84))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                Text(label)
                    .font(.system(size: 10 * s, weight: .medium))
                    .foregroundStyle(.black.opacity(0.36))
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func metricDivider(scale s: CGFloat) -> some View {
        Rectangle()
            .fill(Color.black.opacity(0.055))
            .frame(width: 1, height: 42 * s)
    }

    private func storySectionTitle(_ title: String, icon: String, color: Color, scale s: CGFloat) -> some View {
        HStack(spacing: 8 * s) {
            Image(systemName: icon)
                .font(.system(size: 14 * s, weight: .bold))
                .foregroundStyle(color)
            if title == "那一年发生了什么" { Text("那一年发生了什么") }
            else if title == "重要小事" { Text("重要小事") }
            else if title == "我的关键词" { Text("我的关键词") }
            else { Text("补充回忆") }
        }
        .font(.system(size: 15 * s, weight: .black))
        .foregroundStyle(.black.opacity(0.84))
    }

    private func keywordColor(_ keyword: String, record: LifeExperienceRecord) -> Color {
        let index = record.keywords.firstIndex(of: keyword) ?? 0
        let colors = [
            Color(red: 0.88, green: 0.95, blue: 0.91),
            Color(red: 0.98, green: 0.95, blue: 0.86),
            Color(red: 0.89, green: 0.94, blue: 0.97),
            Color(red: 0.91, green: 0.93, blue: 0.98),
            Color(red: 0.91, green: 0.96, blue: 0.91),
        ]
        return colors[index % colors.count]
    }

    private func bottomBar(width: CGFloat, height: CGFloat, safeBottom: CGFloat, scale s: CGFloat) -> some View {
        HStack(spacing: 7 * s) {
            Button(action: { showEdit = true }) {
                VStack(spacing: 5 * s) {
                    Image(systemName: "pencil")
                    Text("编辑这一年")
                }
                .frame(width: 104 * s, height: 56 * s)
            }
            Button(action: { showSupplement = true }) {
                HStack(spacing: 8 * s) {
                    Image(systemName: "plus")
                    Text("添加回忆")
                }
                .font(.system(size: 15 * s, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 56 * s)
                .background(Capsule().fill(Color(red: 0.34, green: 0.68, blue: 0.53)))
            }
            Button(action: { showStageReview = true }) {
                VStack(spacing: 5 * s) {
                    Image(systemName: "book")
                    Text("查看这一阶段")
                }
                .frame(width: 104 * s, height: 56 * s)
            }
        }
        .font(.system(size: 11 * s, weight: .bold))
        .foregroundStyle(.black.opacity(0.78))
        .padding(.horizontal, 18 * s)
        .padding(.top, 11 * s)
        .padding(.bottom, safeBottom + 7 * s)
        .frame(width: width)
        .background(.white.shadow(.drop(color: .black.opacity(0.07), radius: 12, y: -4)))
        .position(x: width / 2, y: height - (safeBottom + 41 * s))
    }
}

private enum LifeExperienceEditorDeletionTarget: Identifiable {
    case experience(String)
    case importantStory(String)

    var id: String {
        switch self {
        case let .experience(id): "experience-\(id)"
        case let .importantStory(id): "important-story-\(id)"
        }
    }

    var title: String {
        switch self {
        case .experience: "删除这条经历？"
        case .importantStory: "删除这件小事？"
        }
    }
}

private struct LifeExperienceEditSheet: View {
    @State private var draft: LifeExperienceRecord
    @State private var deletionTarget: LifeExperienceEditorDeletionTarget?
    let onSave: (LifeExperienceRecord) -> Void
    @Environment(\.dismiss) private var dismiss

    init(record: LifeExperienceRecord, onSave: @escaping (LifeExperienceRecord) -> Void) {
        var normalized = record
        while normalized.importantMoments.count < 3 { normalized.importantMoments.append("") }
        while normalized.keywords.count < 3 { normalized.keywords.append("") }
        _draft = State(initialValue: normalized)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.white.ignoresSafeArea()
                ScrollViewReader { scrollProxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 18) {
                            editorSection(Text("基本信息")) {
                                yearField()
                                editorField(Text("事件"), text: $draft.title)
                                editorField(Text("地点"), text: $draft.location)
                                editorField(Text("简要说明"), text: $draft.summary, axis: .vertical)
                            }

                            editorSection(
                                editorSectionHeader(
                                    title: "经历内容",
                                    actionTitle: "添加经历",
                                    color: Color(red: 0.18, green: 0.49, blue: 0.88)
                                ) { addExperience(using: scrollProxy) }
                            ) {
                                yearField()
                                if draft.experiences.isEmpty {
                                    Text("还没有经历，点击右上角添加")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(.black.opacity(0.42))
                                }
                                ForEach(draft.experiences.indices, id: \.self) { index in
                                    VStack(alignment: .leading, spacing: 12) {
                                        editableCardHeader(title: "经历 \(index + 1)") {
                                            deletionTarget = .experience(draft.experiences[index].id)
                                        }
                                        editorField(Text("发生了什么"), text: $draft.experiences[index].event, axis: .vertical)
                                        editorField(Text("当时环境"), text: $draft.experiences[index].environment, axis: .vertical)
                                        editorField(Text("我的感受"), text: $draft.experiences[index].feelings, axis: .vertical)
                                    }
                                    .padding(14)
                                    .background(editorCardBackground)
                                    .id(draft.experiences[index].id)
                                }
                            }

                            editorSection(Text("年度故事")) {
                                yearField()
                                editorField(Text("人生阶段"), text: $draft.lifeStage)

                                Text("这一年发生")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.black.opacity(0.52))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                ForEach(draft.importantMoments.indices, id: \.self) { index in
                                    editorField(Text("事件 \(index + 1)"), text: $draft.importantMoments[index])
                                }

                                Text("这一年的关键词")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.black.opacity(0.52))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                ForEach(draft.keywords.indices, id: \.self) { index in
                                    editorField(Text("关键词 \(index + 1)"), text: $draft.keywords[index])
                                }
                            }

                            editorSection(
                                editorSectionHeader(
                                    title: "重要小事",
                                    actionTitle: "添加小事",
                                    color: Color(red: 0.91, green: 0.57, blue: 0.16)
                                ) { addImportantStory(using: scrollProxy) }
                            ) {
                                yearField()
                                if draft.importantStories.isEmpty {
                                    Text("还没有小事，点击右上角添加")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(.black.opacity(0.42))
                                }
                                ForEach(draft.importantStories.indices, id: \.self) { index in
                                    VStack(alignment: .leading, spacing: 12) {
                                        editableCardHeader(title: "事件 \(index + 1)") {
                                            deletionTarget = .importantStory(draft.importantStories[index].id)
                                        }
                                        editorField(Text("事件"), text: $draft.importantStories[index].event)
                                        editorField(Text("地点"), text: $draft.importantStories[index].location)
                                        editorField(Text("意义"), text: $draft.importantStories[index].meaning, axis: .vertical)
                                    }
                                    .padding(14)
                                    .background(editorCardBackground)
                                    .id(draft.importantStories[index].id)
                                }
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 16)
                        .padding(.bottom, 36)
                    }
                }
            }
            .navigationTitle("编辑经历")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.white, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("保存") { onSave(draft) } }
            }
            .alert(deletionTarget?.title ?? "", isPresented: Binding(
                get: { deletionTarget != nil },
                set: { if !$0 { deletionTarget = nil } }
            )) {
                Button("删除", role: .destructive) { confirmDeletion() }
                Button("取消", role: .cancel) { deletionTarget = nil }
            }
        }
    }

    private func editorSection<Title: View, Content: View>(
        _ title: Title,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            title
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.black.opacity(0.88))
            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private func editorSectionHeader(
        title: String,
        actionTitle: String,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 10) {
            Text(title)
            Spacer()
            Button(action: action) {
                Label(actionTitle, systemImage: "plus")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(color)
            }
            .buttonStyle(.plain)
        }
    }

    private func editableCardHeader(title: String, onDelete: @escaping () -> Void) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.black.opacity(0.82))
            Spacer()
            Button(role: .destructive, action: onDelete) {
                Image(systemName: "trash")
                    .font(.system(size: 14, weight: .semibold))
            }
            .buttonStyle(.plain)
        }
    }

    private var editorCardBackground: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Color.black.opacity(0.025))
    }

    private func addExperience(using scrollProxy: ScrollViewProxy) {
        let item = LifeExperienceContent(id: UUID().uuidString, event: "", environment: "", feelings: "")
        draft.experiences.append(item)
        DispatchQueue.main.async { scrollProxy.scrollTo(item.id, anchor: .center) }
    }

    private func addImportantStory(using scrollProxy: ScrollViewProxy) {
        let item = LifeExperienceImportantStory(id: UUID().uuidString, event: "", location: "", meaning: "")
        draft.importantStories.append(item)
        DispatchQueue.main.async { scrollProxy.scrollTo(item.id, anchor: .center) }
    }

    private func confirmDeletion() {
        switch deletionTarget {
        case let .experience(id):
            draft.experiences.removeAll { $0.id == id }
        case let .importantStory(id):
            draft.importantStories.removeAll { $0.id == id }
        case nil:
            break
        }
        deletionTarget = nil
    }

    private func editorField(
        _ label: Text,
        text: Binding<String>,
        axis: Axis = .horizontal
    ) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            label
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.black.opacity(0.52))
            TextField("", text: text, axis: axis)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.black.opacity(0.88))
                .lineLimit(1...6)
                .padding(.horizontal, 13)
                .padding(.vertical, 11)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Color.black.opacity(0.035))
                )
        }
    }

    private func yearField() -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("时间")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.black.opacity(0.52))
            HStack(spacing: 5) {
                TextField("", text: $draft.year)
                    .keyboardType(.numberPad)
                Text("年")
                    .foregroundStyle(.black.opacity(0.58))
            }
            .font(.system(size: 16, weight: .medium))
            .foregroundStyle(.black.opacity(0.88))
            .padding(.horizontal, 13)
            .frame(minHeight: 44)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Color.black.opacity(0.035))
            )
        }
    }
}

private struct LifeExperienceSupplementSheet: View {
    let onSave: (String, Data?) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var imageData: Data?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                TextEditor(text: $text)
                    .frame(minHeight: 180)
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.04)))
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Label(imageData == nil ? "添加照片" : "已选择照片", systemImage: "photo.badge.plus")
                        .font(.system(size: 16, weight: .bold))
                }
                Spacer()
            }
            .padding(20)
            .navigationTitle("补充经历")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { onSave(text, imageData) }
                        .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && imageData == nil)
                }
            }
            .onChange(of: photoItem) { _, newItem in
                Task { imageData = try? await newItem?.loadTransferable(type: Data.self) }
            }
        }
    }
}
