//
//  BlueprintGoalResearchFormData.swift
//  mylifeos
//
//  蓝图 · 创建目标 · AI 调研表单（与 BlueprintGoalAIResearchPage 共用）
//

import Foundation

struct BlueprintGoalResearchFormData: Equatable {
    var goalText: String = ""
    var currentStep: String = ""
    var biggestObstacle: String = ""
    var dailyTimeInvestment: String = ""
    /// ChatGPT 生成的调研报告正文
    var researchReport: String = ""

    static let empty = BlueprintGoalResearchFormData()

    var isReadyForSubmit: Bool {
        !goalText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
