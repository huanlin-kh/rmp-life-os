import FamilyControls
import SwiftUI

struct DeepFocusAppSelectionView: View {
    @StateObject private var viewModel: DeepFocusAppSelectionViewModel
    let onSaved: () -> Void

    @MainActor
    init(
        viewModel: DeepFocusAppSelectionViewModel? = nil,
        onSaved: @escaping () -> Void
    ) {
        let resolvedViewModel = viewModel ?? DeepFocusAppSelectionViewModel()
        _viewModel = StateObject(wrappedValue: resolvedViewModel)
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("选择需要限制的应用")
                    .font(.title2.bold())
                Text("应用名称由 Apple 的系统选择器显示。RMP 只保存匿名选择令牌。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                FamilyActivityPicker(selection: $viewModel.selection)

                if let errorMessage = viewModel.safeErrorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }

                Button("保存选择") {
                    if viewModel.save() { onSaved() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!viewModel.canSave)
            }
            .padding()
            .navigationTitle("干扰应用")
        }
    }
}
