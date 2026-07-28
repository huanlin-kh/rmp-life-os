import PhotosUI
import SwiftUI
import UIKit

struct LifeExperienceStageReviewPage: View {
    let recordID: String
    @ObservedObject var store: LifeExperienceStore
    let onBack: () -> Void
    let onLocateTimeline: (String) -> Void
    let onDeleted: () -> Void

    @State private var photoItem: PhotosPickerItem?
    @State private var showThoughtsEditor = false
    @State private var showRetrospectiveEditor = false
    @State private var showMore = false
    @State private var showDeleteConfirmation = false
    @State private var pendingRemovalAttachmentID: String?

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
                    Color(red: 0.985, green: 0.978, blue: 0.966).ignoresSafeArea()
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 0) {
                            topBar(record, safeTop: safeTop, scale: scale)
                            memoriesSection(record, scale: scale).padding(.top, 25 * scale)
                            thoughtsSection(record, scale: scale).padding(.top, 47 * scale)
                            retrospectiveSection(record, scale: scale).padding(.top, 39 * scale)
                            understandingSection(scale: scale).padding(.top, 35 * scale)
                        }
                        .padding(.horizontal, 24 * scale)
                        .padding(.bottom, safeBottom + 104 * scale)
                    }
                    .frame(width: width, height: height)
                    bottomBar(record, width: width, height: height, safeBottom: safeBottom, scale: scale)
                }
                .frame(width: width, height: height)
                .ignoresSafeArea()
                .sheet(isPresented: $showThoughtsEditor) {
                    StageReviewTextEditor(title: "我的想法＆感受", initialText: record.thoughts, date: nil) { text, _ in
                        var updated = record
                        updated.thoughts = text
                        if store.update(updated) { showThoughtsEditor = false }
                    }
                }
                .sheet(isPresented: $showRetrospectiveEditor) {
                    StageReviewTextEditor(title: "后来回看", initialText: record.retrospective, date: record.retrospectiveDate) { text, date in
                        var updated = record
                        updated.retrospective = text
                        updated.retrospectiveDate = date ?? record.retrospectiveDate
                        if store.update(updated) { showRetrospectiveEditor = false }
                    }
                }
                .confirmationDialog("更多操作", isPresented: $showMore, titleVisibility: .visible) {
                    Button("编辑想法与感受") { showThoughtsEditor = true }
                    Button("补充后来回看") { showRetrospectiveEditor = true }
                    Button("删除经历", role: .destructive) { showDeleteConfirmation = true }
                    Button("取消", role: .cancel) {}
                }
                .alert("确认删除这段经历？", isPresented: $showDeleteConfirmation) {
                    Button("删除", role: .destructive) {
                        if store.delete(id: record.id) {
                            onBack()
                            onDeleted()
                        }
                    }
                    Button("取消", role: .cancel) {}
                } message: {
                    Text("相关图片和关联记录也会同步清理，此操作无法撤销。")
                }
                .alert("确认移除这张照片？", isPresented: Binding(
                    get: { pendingRemovalAttachmentID != nil },
                    set: { if !$0 { pendingRemovalAttachmentID = nil } }
                )) {
                    Button("移除", role: .destructive) {
                        if let attachmentID = pendingRemovalAttachmentID {
                            _ = store.removeAttachment(recordID: record.id, attachmentID: attachmentID)
                        }
                        pendingRemovalAttachmentID = nil
                    }
                    Button("取消", role: .cancel) { pendingRemovalAttachmentID = nil }
                } message: {
                    Text("移除后将不再在这段经历中展示。")
                }
                .alert("保存失败", isPresented: Binding(
                    get: { store.errorMessage != nil },
                    set: { if !$0 { store.clearError() } }
                )) {
                    Button("知道了") { store.clearError() }
                } message: {
                    Text(store.errorMessage ?? "未知错误")
                }
                .onChange(of: photoItem) { _, newItem in
                    Task {
                        guard let data = try? await newItem?.loadTransferable(type: Data.self) else { return }
                        _ = store.addSupplement(id: record.id, text: "", imageData: data)
                        photoItem = nil
                    }
                }
            }
        }
    }

    private func topBar(_ record: LifeExperienceRecord, safeTop: CGFloat, scale s: CGFloat) -> some View {
        ZStack {
            Text("\(record.year) 年 · \(record.title)")
                .font(.system(size: 17 * s, weight: .bold))
                .foregroundStyle(.black.opacity(0.88))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 55 * s)
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 19 * s, weight: .bold))
                        .frame(width: 42 * s, height: 42 * s)
                }
                Spacer()
                Button(action: { showMore = true }) {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 18 * s, weight: .bold))
                        .frame(width: 42 * s, height: 42 * s)
                }
            }
            .foregroundStyle(.black.opacity(0.86))
        }
        .frame(height: 60 * s)
        .padding(.top, safeTop)
    }

    private func memoriesSection(_ record: LifeExperienceRecord, scale s: CGFloat) -> some View {
        let attachments = orderedAttachments(record)
        return VStack(alignment: .leading, spacing: 18 * s) {
            sectionTitle("我的回忆", icon: "camera", color: Color(red: 0.25, green: 0.42, blue: 0.51), scale: s)
            HStack(spacing: 9 * s) {
                ForEach(Array(attachments.prefix(3))) { attachment in
                    memoryCard(attachment, scale: s) {
                        pendingRemovalAttachmentID = attachment.id
                    }
                }
                PhotosPicker(selection: $photoItem, matching: .images) {
                    VStack(spacing: 9 * s) {
                        Image(systemName: "plus").font(.system(size: 27 * s, weight: .light))
                        Text("添加").font(.system(size: 12 * s, weight: .semibold))
                    }
                    .foregroundStyle(.black.opacity(0.58))
                    .frame(width: 79 * s, height: 104 * s)
                    .background(
                        RoundedRectangle(cornerRadius: 11 * s, style: .continuous)
                            .fill(.white.opacity(0.44))
                            .overlay(
                                RoundedRectangle(cornerRadius: 11 * s, style: .continuous)
                                    .stroke(style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                                    .foregroundStyle(.black.opacity(0.14))
                            )
                    )
                }
            }
        }
    }

    private func orderedAttachments(_ record: LifeExperienceRecord) -> [LifeExperienceAttachment] {
        record.attachments.filter { $0.source == .localFile } + record.attachments.filter { $0.source == .asset }
    }

    @ViewBuilder
    private func memoryCard(_ attachment: LifeExperienceAttachment, scale s: CGFloat, onRemove: @escaping () -> Void) -> some View {
        ZStack(alignment: .topTrailing) {
            Group {
                if attachment.source == .localFile,
                   let image = UIImage(contentsOfFile: store.mediaURL(relativePath: attachment.value).path) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Image(attachment.value).resizable().scaledToFill()
                }
            }
            .frame(width: 79 * s, height: 104 * s)
            .clipShape(RoundedRectangle(cornerRadius: 11 * s, style: .continuous))

            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 10 * s, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 24 * s, height: 24 * s)
                    .background(Circle().fill(.black.opacity(0.62)))
            }
            .buttonStyle(.plain)
            .padding(5 * s)
            .accessibilityLabel("移除照片")
        }
        .frame(width: 79 * s, height: 104 * s)
    }

    private func thoughtsSection(_ record: LifeExperienceRecord, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 14 * s) {
            sectionTitle("我的想法＆感受", icon: "pencil", color: Color(red: 0.34, green: 0.69, blue: 0.54), scale: s)
            ZStack(alignment: .bottomTrailing) {
                Text(record.thoughts)
                    .font(.system(size: 13 * s, weight: .medium))
                    .foregroundStyle(.black.opacity(0.76))
                    .lineSpacing(7 * s)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(17 * s)
                    .padding(.trailing, 21 * s)
                editButton(color: Color(red: 0.32, green: 0.67, blue: 0.51), scale: s) { showThoughtsEditor = true }
                    .padding(12 * s)
            }
            .background(RoundedRectangle(cornerRadius: 13 * s).fill(Color(red: 0.96, green: 0.97, blue: 0.95)))
        }
    }

    private func retrospectiveSection(_ record: LifeExperienceRecord, scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 14 * s) {
            sectionTitle("后来回看", icon: "heart.fill", color: Color(red: 0.91, green: 0.55, blue: 0.57), scale: s)
            ZStack(alignment: .bottomTrailing) {
                VStack(alignment: .leading, spacing: 8 * s) {
                    Text(record.retrospective)
                        .font(.system(size: 13 * s, weight: .medium))
                        .foregroundStyle(.black.opacity(0.72))
                        .lineSpacing(7 * s)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(record.retrospectiveDate)
                        .font(.system(size: 10 * s, weight: .medium))
                        .foregroundStyle(.black.opacity(0.36))
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(17 * s)
                editButton(color: Color(red: 0.50, green: 0.34, blue: 0.34), scale: s) { showRetrospectiveEditor = true }
                    .padding(12 * s)
            }
            .background(RoundedRectangle(cornerRadius: 13 * s).fill(Color(red: 0.99, green: 0.94, blue: 0.94)))
        }
    }

    private func understandingSection(scale s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 14 * s) {
            sectionTitle("时间会带来新的理解", icon: "clock", color: Color(red: 0.25, green: 0.50, blue: 0.72), scale: s)
            HStack(spacing: 12 * s) {
                VStack(alignment: .leading, spacing: 5 * s) {
                    Text("随着时间推移，你的理解也会改变。")
                    Text("可以在未来继续补充你的新感受和新想法。")
                }
                .font(.system(size: 11 * s, weight: .medium))
                .foregroundStyle(.black.opacity(0.62))
                Spacer(minLength: 0)
                Button(action: { showRetrospectiveEditor = true }) {
                    Text("去补充")
                        .font(.system(size: 11 * s, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 17 * s)
                        .frame(height: 31 * s)
                        .background(Capsule().fill(Color(red: 0.48, green: 0.68, blue: 0.91)))
                }
                .buttonStyle(.plain)
            }
            .padding(14 * s)
            .background(RoundedRectangle(cornerRadius: 11 * s).fill(Color(red: 0.91, green: 0.95, blue: 0.99)))
        }
    }

    private func sectionTitle(_ title: String, icon: String, color: Color, scale s: CGFloat) -> some View {
        HStack(spacing: 10 * s) {
            Image(systemName: icon)
                .font(.system(size: 15 * s, weight: .bold))
                .foregroundStyle(color)
            if title == "我的回忆" { Text("我的回忆") }
            else if title == "我的想法＆感受" { Text("我的想法＆感受") }
            else if title == "后来回看" { Text("后来回看") }
            else { Text("时间会带来新的理解") }
        }
        .font(.system(size: 15 * s, weight: .bold))
        .foregroundStyle(.black.opacity(0.84))
    }

    private func editButton(color: Color, scale s: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: "pencil")
                .font(.system(size: 12 * s, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 28 * s, height: 28 * s)
        }
        .buttonStyle(.plain)
    }

    private func bottomBar(_ record: LifeExperienceRecord, width: CGFloat, height: CGFloat, safeBottom: CGFloat, scale s: CGFloat) -> some View {
        HStack(spacing: 0) {
            Button(action: { _ = store.toggleFavorite(id: record.id) }) {
                bottomAction(record.isFavorite ? "star.fill" : "star", title: "收藏", scale: s)
            }
            Button(action: {
                onBack()
                onLocateTimeline(record.id)
            }) {
                bottomAction("mappin.and.ellipse", title: "时间轴定位", scale: s)
            }
            ShareLink(item: "\(record.year) 年 · \(record.title)\n\n我的想法＆感受\n\(record.thoughts)\n\n后来回看\n\(record.retrospective)") {
                bottomAction("square.and.arrow.up", title: "导出/分享", scale: s)
            }
            Button(action: { showMore = true }) {
                bottomAction("ellipsis.circle", title: "更多", scale: s)
            }
        }
        .foregroundStyle(.black.opacity(0.82))
        .padding(.top, 9 * s)
        .padding(.bottom, safeBottom + 6 * s)
        .frame(width: width)
        .background(.white.shadow(.drop(color: .black.opacity(0.06), radius: 11, y: -5)))
        .position(x: width / 2, y: height - (safeBottom + 36 * s))
    }

    private func bottomAction(_ icon: String, title: String, scale s: CGFloat) -> some View {
        VStack(spacing: 6 * s) {
            Image(systemName: icon).font(.system(size: 18 * s, weight: .medium))
            if title == "收藏" { Text("收藏") }
            else if title == "时间轴定位" { Text("时间轴定位") }
            else if title == "导出/分享" { Text("导出/分享") }
            else { Text("更多") }
        }
        .font(.system(size: 10 * s, weight: .semibold))
        .frame(maxWidth: .infinity, minHeight: 54 * s)
    }
}

private struct StageReviewTextEditor: View {
    let title: String
    @State private var text: String
    @State private var date: String
    let includesDate: Bool
    let onSave: (String, String?) -> Void
    @Environment(\.dismiss) private var dismiss

    init(title: String, initialText: String, date: String?, onSave: @escaping (String, String?) -> Void) {
        self.title = title
        _text = State(initialValue: initialText)
        _date = State(initialValue: date ?? "")
        includesDate = date != nil
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(title) {
                    TextField("记录内容", text: $text, axis: .vertical)
                        .lineLimit(8, reservesSpace: true)
                }
                if includesDate {
                    Section("记录日期") { TextField("YYYY.MM.DD", text: $date) }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { onSave(text, includesDate ? date : nil) }
                        .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
