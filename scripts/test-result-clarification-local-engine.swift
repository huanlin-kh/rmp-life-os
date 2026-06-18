import Foundation

let fileManager = FileManager.default
let scriptURL = URL(fileURLWithPath: #filePath)
let root = scriptURL.deletingLastPathComponent().deletingLastPathComponent()
let temporaryDirectory = fileManager.temporaryDirectory
    .appendingPathComponent("result-clarification-local-engine-\(UUID().uuidString)")
let mainURL = temporaryDirectory.appendingPathComponent("main.swift")
let binaryURL = temporaryDirectory.appendingPathComponent("result-clarification-local-engine-tests")

try fileManager.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)
defer { try? fileManager.removeItem(at: temporaryDirectory) }

let main = #"""
import Foundation

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

let first = ResultClarificationLocalEngine.turn(
    userMessage: "我要考公",
    initialWish: "我要考公",
    prior: .init()
)
expect(first.state.currentCategory == "考试", "考公必须归类为考试，实际为 \(first.state.currentCategory)")

let reset = ResultClarificationLocalEngine.turn(
    userMessage: "我要100付费用户",
    initialWish: "我要考公",
    prior: first.state
)
expect(reset.state.currentCategory == "产品", "付费用户必须归类为产品，实际为 \(reset.state.currentCategory)")
expect(!reset.state.selectedPath.contains(where: { $0.contains("考试") }), "新目标 selectedPath 不得残留考试路径")
expect(!reset.state.pendingOptions.contains(where: { $0.contains("国考") || $0.contains("省考") }), "新目标 pendingOptions 不得残留国考/省考")
expect(reset.resetOldPath, "active flow 中输入新目标必须 resetOldPath=true")
expect(!reset.state.judgmentBasis.contains(where: { $0.contains("考公") || $0.contains("国考") || $0.contains("省考") }), "重置后 judgmentBasis 不得残留旧目标")

let award = ResultClarificationLocalEngine.turn(
    userMessage: "我要国奖",
    initialWish: "我要国奖",
    prior: .init()
)
expect(award.state.currentCategory != "人生方向", "国奖不得归类为人生方向")

let abstract = ResultClarificationLocalEngine.turn(
    userMessage: "我想成功",
    initialWish: "我想成功",
    prior: .init()
)
expect(abstract.state.isAbstract, "抽象愿望必须保持 isAbstract=true")
expect(!abstract.canProceedToValidation, "抽象愿望不得直接进入验证")

print("PASS 考公归类为考试")
print("PASS active flow 新目标清空旧考试路径并切换到产品")
print("PASS 国奖未落入人生方向")
print("PASS 成功保持抽象且未进入验证")
"""#

try main.write(to: mainURL, atomically: true, encoding: .utf8)

let sourcePaths = [
    "mylifeos/mylifeos/Models/ResultClarificationCaseLibrary.swift",
    "mylifeos/mylifeos/Models/ResultClarificationClassifier.swift",
    "mylifeos/mylifeos/Models/ResultClarificationSpecificGoalEngine.swift",
    "mylifeos/mylifeos/Models/ResultClarificationClarifyTree.swift",
    "mylifeos/mylifeos/Models/ResultClarificationRefinement.swift",
    "mylifeos/mylifeos/Models/ResultClarificationLocalEngine.swift",
].map { root.appendingPathComponent($0).path }

func run(_ executable: String, _ arguments: [String]) throws -> Int32 {
    let process = Process()
    let output = Pipe()
    process.executableURL = URL(fileURLWithPath: executable)
    process.arguments = arguments
    process.standardOutput = output
    process.standardError = output
    try process.run()
    process.waitUntilExit()
    let data = output.fileHandleForReading.readDataToEndOfFile()
    if let text = String(data: data, encoding: .utf8), !text.isEmpty {
        print(text, terminator: "")
    }
    return process.terminationStatus
}

let compileStatus = try run(
    "/usr/bin/xcrun",
    ["swiftc"] + sourcePaths + [mainURL.path, "-o", binaryURL.path]
)
guard compileStatus == 0 else { exit(compileStatus) }

let testStatus = try run(binaryURL.path, [])
exit(testStatus)
