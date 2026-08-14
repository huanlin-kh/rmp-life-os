import SwiftUI

struct ProblemArchiveWorkspacePage: View {
    let onBack: () -> Void

    @Environment(\.applicationIntent) private var applicationIntent
    @State private var editingModuleID: UUID?
    @State private var draftTitle = ""
    @State private var draftSummary = ""
    @State private var showingCreateEditor = false
    @State private var validationMessage: String?
    @State private var pendingDeleteID: UUID?

    init(onBack: @escaping () -> Void) {
        self.onBack = onBack
    }

    var body: some View {
        GeometryReader { proxy in
            let contentTopInset = max(proxy.safeAreaInsets.top, 54)

            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.08, green: 0.55, blue: 0.94),
                        Color(red: 0.20, green: 0.74, blue: 0.94),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                HStack(spacing: 0) {
                    sidebar(
                        width: max(106, min(132, proxy.size.width * 0.255)) + proxy.safeAreaInsets.leading,
                        leadingInset: proxy.safeAreaInsets.leading,
                        topInset: contentTopInset,
                        bottomInset: proxy.safeAreaInsets.bottom
                    )
                    workspace(
                        topInset: contentTopInset,
                        bottomInset: proxy.safeAreaInsets.bottom
                    )
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .accessibilityValue(applicationIntent.operationViewState.state.presentationLabel)
        .alert("删除模块？", isPresented: deleteConfirmation) {
            Button("取消", role: .cancel) { pendingDeleteID = nil }
            Button("删除", role: .destructive) {
                if let id = pendingDeleteID {
                    Task { _ = await applicationIntent.deleteProblemArchiveModule(id: id) }
                }
                pendingDeleteID = nil
            }
            .accessibilityIdentifier("problem-archive-delete-confirm")
        } message: {
            Text("删除后将从当前工作台移除。")
        }
    }

    private var deleteConfirmation: Binding<Bool> {
        Binding(
            get: { pendingDeleteID != nil },
            set: { if !$0 { pendingDeleteID = nil } }
        )
    }

    private var selectedWorkspace: ProblemArchiveWorkspace {
        ProblemArchiveWorkspaceCatalog.workspace(id: applicationIntent.problemArchiveViewState.selectedWorkspaceID)
    }

    private func sidebar(
        width: CGFloat,
        leadingInset: CGFloat,
        topInset: CGFloat,
        bottomInset: CGFloat
    ) -> some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.55, blue: 0.94),
                    Color(red: 0.18, green: 0.72, blue: 0.94),
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            Circle()
                .fill(Color.white.opacity(0.16))
                .frame(width: width * 1.5)
                .blur(radius: 8)
                .offset(y: width * 0.5)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    sidebarHeader

                    ForEach(ProblemArchiveWorkspaceCatalog.groups) { group in
                        sidebarGroup(group)
                    }

                    Button {
                        Task {
                            if await applicationIntent.selectProblemArchiveWorkspace("personal") {
                                beginCreating()
                            } else {
                                showIntentFailure()
                            }
                        }
                    } label: {
                        Label("添加", systemImage: "plus.circle.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 10)
                            .frame(height: 34)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("problem-archive-sidebar-add")
                }
                .frame(width: max(0, width - leadingInset - 14), alignment: .leading)
                .padding(.leading, leadingInset + 7)
                .padding(.trailing, 7)
                .padding(.top, topInset + 8)
                .padding(.bottom, bottomInset + 18)
            }
        }
        .frame(width: width)
        .clipped()
    }

    private var sidebarHeader: some View {
        VStack(spacing: 7) {
            Button(action: onBack) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    Text("返回")
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 32)
                .background(Color.white.opacity(0.16), in: Capsule())
                .overlay {
                    Capsule().stroke(Color.white.opacity(0.42), lineWidth: 0.8)
                }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("problem-archive-back")

            ZStack {
                Circle().fill(Color.white.opacity(0.92))
                Image("bc69")
                    .resizable()
                    .scaledToFit()
                    .padding(6)
                    .clipShape(Circle())
                    .accessibilityHidden(true)
            }
            .frame(width: 68, height: 68)
            .shadow(color: Color.blue.opacity(0.22), radius: 10, y: 5)

            Text("RMP AI 教练")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
        }
    }

    private func sidebarGroup(_ group: ProblemArchiveSidebarGroup) -> some View {
        VStack(spacing: 3) {
            Button {
                Task {
                    if !(await applicationIntent.toggleProblemArchiveGroup(group.id)) {
                        showIntentFailure()
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: group.symbol)
                        .frame(width: 16)
                    Text(group.title)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Image(systemName: applicationIntent.problemArchiveViewState.expandedGroupIDs.contains(group.id) ? "chevron.down" : "chevron.right")
                        .font(.system(size: 9, weight: .bold))
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(isGroupSelected(group) ? Color(red: 0.04, green: 0.42, blue: 0.82) : .white)
                .padding(.horizontal, 9)
                .frame(height: 35)
                .background(
                    isGroupSelected(group) ? Color.white.opacity(0.96) : Color.blue.opacity(0.18),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("problem-archive-group-\(group.id)")

            if applicationIntent.problemArchiveViewState.expandedGroupIDs.contains(group.id) {
                ForEach(group.workspaces) { workspace in
                    sidebarWorkspaceButton(workspace)
                }
            }
        }
    }

    private func sidebarWorkspaceButton(_ workspace: ProblemArchiveWorkspace) -> some View {
        Button {
            Task {
                if await applicationIntent.selectProblemArchiveWorkspace(workspace.id) {
                    closeEditor()
                } else {
                    showIntentFailure()
                }
            }
        } label: {
            HStack(spacing: 7) {
                Image(systemName: workspace.symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .frame(width: 15)
                Text(workspace.title)
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .foregroundStyle(
                applicationIntent.problemArchiveViewState.selectedWorkspaceID == workspace.id
                    ? Color(red: 0.02, green: 0.36, blue: 0.76)
                    : Color.white.opacity(0.94)
            )
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background(
                applicationIntent.problemArchiveViewState.selectedWorkspaceID == workspace.id
                    ? Color.white.opacity(0.90)
                    : Color.clear,
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("problem-archive-workspace-\(workspace.id)")
    }

    private func isGroupSelected(_ group: ProblemArchiveSidebarGroup) -> Bool {
        group.landingWorkspaceID == applicationIntent.problemArchiveViewState.selectedWorkspaceID
            || group.workspaces.contains(where: { $0.id == applicationIntent.problemArchiveViewState.selectedWorkspaceID })
    }

    private func workspace(topInset: CGFloat, bottomInset: CGFloat) -> some View {
        ZStack {
            Color(red: 0.95, green: 0.98, blue: 1.0)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    workspaceHeader
                    layoutToolbar

                    HStack(spacing: 7) {
                        Image(systemName: "circle.grid.3x3.fill")
                        Text("拖拽卡片可调整模块顺序")
                    }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color(red: 0.45, green: 0.52, blue: 0.62))

                    if applicationIntent.problemArchiveViewState.saveFailed {
                        Label("保存失败，请重试", systemImage: "exclamationmark.triangle.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.red)
                            .accessibilityIdentifier("problem-archive-save-error")
                    }

                    if showingCreateEditor {
                        moduleEditor(title: "新建模块", saveLabel: "创建", onSave: createModule)
                    }

                    moduleCollection

                    Button(action: beginCreating) {
                        HStack(spacing: 13) {
                            Image(systemName: "plus")
                                .font(.system(size: 25, weight: .medium))
                                .foregroundStyle(Color(red: 0.10, green: 0.53, blue: 0.91))
                                .frame(width: 52, height: 52)
                                .background(Color(red: 0.91, green: 0.96, blue: 1.0), in: Circle())
                            VStack(alignment: .leading, spacing: 3) {
                                Text("新建模块")
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundStyle(Color(red: 0.03, green: 0.13, blue: 0.31))
                                Text("自由创建你的专属模块")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color(red: 0.47, green: 0.53, blue: 0.62))
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(Color.white.opacity(0.94), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(Color.blue.opacity(0.14), style: StrokeStyle(lineWidth: 1, dash: [4]))
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("problem-archive-create")
                }
                .padding(.horizontal, 14)
                .padding(.top, topInset + 22)
                .padding(.bottom, bottomInset + 24)
            }
        }
    }

    private var workspaceHeader: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(selectedWorkspace.title)
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(Color(red: 0.02, green: 0.15, blue: 0.37))
                    Text(selectedWorkspace.subtitle)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color(red: 0.26, green: 0.33, blue: 0.47))
                }
                Spacer()
                ZStack {
                    Circle().fill(Color.blue.opacity(0.10))
                    Image(systemName: selectedWorkspace.symbol)
                        .font(.system(size: 25, weight: .semibold))
                        .foregroundStyle(Color(red: 0.06, green: 0.49, blue: 0.90))
                }
                .frame(width: 62, height: 62)
            }

            Label("自由添加 · 拖拽排序 · 自定义模块", systemImage: "circle.fill")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color(red: 0.31, green: 0.39, blue: 0.49))
                .symbolRenderingMode(.palette)
        }
    }

    private var layoutToolbar: some View {
        HStack(spacing: 4) {
            ForEach(ProblemArchiveLayout.allCases, id: \.self) { layout in
                Button {
                    Task {
                        if !(await applicationIntent.selectProblemArchiveLayout(layout)) {
                            showIntentFailure()
                        }
                    }
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: layout.symbol)
                            .font(.system(size: 16, weight: .medium))
                        Text(layout.title)
                            .font(.system(size: 10, weight: .medium))
                            .lineLimit(1)
                    }
                    .foregroundStyle(
                        applicationIntent.problemArchiveViewState.selectedLayout == layout
                            ? Color(red: 0.02, green: 0.43, blue: 0.88)
                            : Color(red: 0.28, green: 0.38, blue: 0.52)
                    )
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .background(
                        applicationIntent.problemArchiveViewState.selectedLayout == layout
                            ? Color.blue.opacity(0.08)
                            : Color.clear,
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("problem-archive-layout-\(layout.rawValue)")
            }
        }
        .padding(7)
        .background(Color.white.opacity(0.95), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.blue.opacity(0.08), radius: 14, y: 6)
    }

    @ViewBuilder
    private var moduleCollection: some View {
        if applicationIntent.problemArchiveViewState.modules.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "square.grid.2x2")
                    .font(.system(size: 26))
                Text("这个工作区还没有模块")
                    .font(.system(size: 13, weight: .semibold))
                Text("点击下方按钮创建第一个模块")
                    .font(.system(size: 11))
            }
            .foregroundStyle(Color(red: 0.42, green: 0.50, blue: 0.61))
            .frame(maxWidth: .infinity, minHeight: 130)
            .background(Color.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        } else if applicationIntent.problemArchiveViewState.selectedLayout == .list {
            List {
                ForEach(applicationIntent.problemArchiveViewState.modules) { module in
                    moduleRow(module)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
                .onMove(perform: moveModules)
            }
            .listStyle(.plain)
            .scrollDisabled(true)
            .environment(\.editMode, .constant(.active))
            .frame(height: CGFloat(applicationIntent.problemArchiveViewState.modules.count) * 102)
        } else {
            LazyVGrid(columns: gridColumns, spacing: 10) {
                ForEach(Array(applicationIntent.problemArchiveViewState.modules.enumerated()), id: \.element.id) { index, module in
                    moduleCard(module, index: index)
                        .draggable(module.id.uuidString)
                        .dropDestination(for: String.self) { items, location in
                            guard let rawID = items.first,
                                  let draggedID = UUID(uuidString: rawID),
                                  draggedID != module.id
                            else {
                                return false
                            }
                            moveModule(
                                id: draggedID,
                                relativeTo: module.id,
                                placeAfter: location.y >= 44
                            )
                            return true
                        }
                }
            }
        }
    }

    private var gridColumns: [GridItem] {
        switch applicationIntent.problemArchiveViewState.selectedLayout {
        case .table, .calendar:
            [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]
        case .list, .note, .freeform:
            [GridItem(.flexible())]
        }
    }

    private func moduleRow(_ module: ProblemArchiveModule) -> some View {
        moduleCard(module, index: applicationIntent.problemArchiveViewState.modules.firstIndex(where: { $0.id == module.id }) ?? 0)
            .padding(.vertical, 3)
    }

    private func moduleCard(_ module: ProblemArchiveModule, index: Int) -> some View {
        Group {
            if editingModuleID == module.id {
                moduleEditor(title: "编辑模块", saveLabel: "保存") {
                    saveEdit(moduleID: module.id)
                }
            } else {
                ZStack(alignment: .topTrailing) {
                    Button {
                        beginEditing(module)
                    } label: {
                        moduleCardBody(module, index: index)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("problem-archive-module-\(module.id.uuidString)")

                    moduleMenu(module, index: index)
                        .padding(.top, 10)
                        .padding(.trailing, 9)
                }
            }
        }
    }

    private func moduleCardBody(_ module: ProblemArchiveModule, index: Int) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(tint(for: module.tintName).opacity(0.13))
                Image(systemName: module.symbol)
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(tint(for: module.tintName))
            }
            .frame(width: 52, height: 52)

            VStack(alignment: .leading, spacing: 4) {
                Text(module.title)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color(red: 0.03, green: 0.14, blue: 0.32))
                    .lineLimit(1)
                Text(module.summary.isEmpty ? "点击添加说明" : module.summary)
                    .font(.system(size: 11))
                    .foregroundStyle(Color(red: 0.48, green: 0.54, blue: 0.62))
                    .lineLimit(2)
                layoutDetail(index: index)
            }
            Spacer(minLength: 38)
        }
        .padding(13)
        .frame(maxWidth: .infinity, minHeight: 88)
        .background(Color.white.opacity(0.96), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.blue.opacity(0.08), radius: 12, y: 5)
    }

    @ViewBuilder
    private func layoutDetail(index: Int) -> some View {
        switch applicationIntent.problemArchiveViewState.selectedLayout {
        case .calendar:
            Label("本月 \(index + 1) 项记录", systemImage: "calendar")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(Color.blue)
        case .note:
            Label("随时记录新内容", systemImage: "quote.opening")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(Color.orange)
        case .table:
            Label("第 \(index + 1) 行", systemImage: "tablecells")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(Color.mint)
        case .list, .freeform:
            EmptyView()
        }
    }

    private func moduleMenu(_ module: ProblemArchiveModule, index: Int) -> some View {
        Menu {
            Button("编辑", systemImage: "pencil") { beginEditing(module) }
            Button("复制", systemImage: "plus.square.on.square") {
                Task {
                    if !(await applicationIntent.duplicateProblemArchiveModule(id: module.id)) {
                        showIntentFailure()
                    }
                }
            }
            .accessibilityIdentifier("problem-archive-module-duplicate-\(module.id.uuidString)")
            Button("上移", systemImage: "arrow.up") {
                guard index > 0 else { return }
                moveModules(fromOffsets: IndexSet(integer: index), toOffset: index - 1)
            }
            .disabled(index == 0)
            Button("下移", systemImage: "arrow.down") {
                guard index < applicationIntent.problemArchiveViewState.modules.count - 1 else { return }
                moveModules(fromOffsets: IndexSet(integer: index), toOffset: index + 2)
            }
            .disabled(index == applicationIntent.problemArchiveViewState.modules.count - 1)
            Divider()
            Button("删除", systemImage: "trash", role: .destructive) {
                pendingDeleteID = module.id
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color(red: 0.50, green: 0.57, blue: 0.66))
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
        .accessibilityIdentifier("problem-archive-module-menu-\(module.id.uuidString)")
    }

    private func moduleEditor(
        title: String,
        saveLabel: String,
        onSave: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Color(red: 0.03, green: 0.14, blue: 0.32))
            TextField("模块名称", text: $draftTitle)
                .textFieldStyle(.roundedBorder)
            TextField("模块说明，例如：订单 / 库存 / 选品", text: $draftSummary)
                .textFieldStyle(.roundedBorder)
            if let validationMessage {
                Text(validationMessage)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.red)
            }
            HStack {
                Button("取消", action: closeEditor)
                    .buttonStyle(.bordered)
                Spacer()
                Button(saveLabel, action: onSave)
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("problem-archive-editor-save")
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.98), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.blue.opacity(0.18), lineWidth: 1)
        }
    }

    private func beginCreating() {
        editingModuleID = nil
        showingCreateEditor = true
        draftTitle = ""
        draftSummary = ""
        validationMessage = nil
    }

    private func beginEditing(_ module: ProblemArchiveModule) {
        showingCreateEditor = false
        editingModuleID = module.id
        draftTitle = module.title
        draftSummary = module.summary
        validationMessage = nil
    }

    private func closeEditor() {
        showingCreateEditor = false
        editingModuleID = nil
        draftTitle = ""
        draftSummary = ""
        validationMessage = nil
    }

    private func createModule() {
        Task {
            guard await applicationIntent.createProblemArchiveModule(
                title: draftTitle,
                summary: draftSummary
            ) else {
                validationMessage = "请输入模块名称或稍后重试"
                return
            }
            closeEditor()
        }
    }

    private func saveEdit(moduleID: UUID) {
        Task {
            guard await applicationIntent.updateProblemArchiveModule(
                id: moduleID,
                title: draftTitle,
                summary: draftSummary
            ) else {
                validationMessage = "请输入模块名称或稍后重试"
                return
            }
            closeEditor()
        }
    }

    private func moveModules(fromOffsets offsets: IndexSet, toOffset: Int) {
        Task {
            if !(await applicationIntent.moveProblemArchiveModules(
                fromOffsets: offsets,
                toOffset: toOffset
            )) {
                showIntentFailure()
            }
        }
    }

    private func moveModule(id: UUID, relativeTo targetID: UUID, placeAfter: Bool) {
        Task {
            let succeeded: Bool
            if placeAfter {
                succeeded = await applicationIntent.moveProblemArchiveModule(id: id, after: targetID)
            } else {
                succeeded = await applicationIntent.moveProblemArchiveModule(id: id, before: targetID)
            }
            if !succeeded { showIntentFailure() }
        }
    }

    private func showIntentFailure() {
        validationMessage = "操作未完成，请稍后重试"
    }

    private func tint(for name: String) -> Color {
        switch name {
        case "mint": .mint
        case "purple": .purple
        case "pink": .pink
        case "orange": .orange
        default: Color(red: 0.08, green: 0.55, blue: 0.94)
        }
    }
}

private extension ProblemArchiveLayout {
    var title: String {
        switch self {
        case .table: "表格"
        case .list: "清单"
        case .calendar: "日历"
        case .note: "备注"
        case .freeform: "自由排版"
        }
    }

    var symbol: String {
        switch self {
        case .table: "tablecells"
        case .list: "list.bullet"
        case .calendar: "calendar"
        case .note: "note.text"
        case .freeform: "rectangle.3.group"
        }
    }
}
