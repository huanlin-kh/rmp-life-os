//
//  ResultClarificationDiscoveryEngine.swift
//  mylifeos
//
//  已并入 ResultClarificationConstitution。保留类型以免破坏引用。
//

import Foundation

enum ResultClarificationDiscoveryEngine {

    @available(*, deprecated, message: "Use ResultClarificationConstitution.constitutionPrompt")
    static var discoveryEnginePrompt: String {
        ResultClarificationConstitution.constitutionPrompt
    }
}
