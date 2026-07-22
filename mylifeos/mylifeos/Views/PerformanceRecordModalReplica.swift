import SwiftUI

struct PerformanceRecordModalReplica: View {
    typealias Model = PerformanceRecordDisplayModel

    let model: Model
    let onClose: () -> Void
    let onSelectCharacter: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.62)
            Text("战绩")
                .foregroundStyle(.white)
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("action.performanceRecordModal")
    }
}
