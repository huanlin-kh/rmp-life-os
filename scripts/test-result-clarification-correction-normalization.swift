import Foundation

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

func assertCorrection(
    _ input: String,
    normalized expected: String,
    file: StaticString = #file,
    line: UInt = #line
) {
    guard ResultClarificationClassifier.isCorrectionInput(input) else {
        fail("expected correction input at \(file):\(line): \(input)")
    }

    let actual = ResultClarificationClassifier.normalizeCorrectedInput(input).normalized
        .trimmingCharacters(in: .whitespacesAndNewlines)
    guard actual == expected else {
        fail("expected normalized '\(expected)' but got '\(actual)' for input '\(input)'")
    }
}

func assertNotCorrection(_ input: String) {
    if ResultClarificationClassifier.isCorrectionInput(input) {
        fail("did not expect correction input: \(input)")
    }
}

func assertFiveLayerCorrection(_ input: String, excludes excluded: String, includes expected: String) {
    let turn = ResultClarificationFiveLayerOrchestrator.turn(userMessage: input, priorLocal: .init())
    let combined = [
        turn.reply,
        turn.localState.currentCategory,
        turn.localState.draftGoal,
        turn.localState.currentNode,
        turn.localState.pendingOptions.joined(separator: " "),
        turn.localState.judgmentBasis.joined(separator: " "),
    ].joined(separator: "\n")

    if combined.localizedCaseInsensitiveContains(excluded) {
        fail("five-layer correction retained excluded term '\(excluded)' for input '\(input)': \(combined)")
    }
    if !combined.localizedCaseInsensitiveContains(expected) {
        fail("five-layer correction lost expected term '\(expected)' for input '\(input)': \(combined)")
    }
}

@main
struct CorrectionNormalizationTest {
    static func main() {
        assertCorrection("不是减肥，我是想自由职业稳定接单", normalized: "自由职业稳定接单")
        assertCorrection("不是跑步，我想敢于表达需求", normalized: "敢于表达需求")
        assertCorrection("而不是考研，现在想通过课程考核", normalized: "通过课程考核")
        assertCorrection("刚才说的是自媒体，现在换成进入稳定关系", normalized: "进入稳定关系")
        assertCorrection("不是脱单，想要体脂18%", normalized: "体脂18%")

        assertNotCorrection("我想自由职业稳定接单")
        assertNotCorrection("我想体脂18%")

        assertFiveLayerCorrection("不是减肥，我是想自由职业稳定接单", excludes: "减肥", includes: "自由职业")
        assertFiveLayerCorrection("不是自媒体，我是想和父母稳定沟通", excludes: "自媒体", includes: "父母")

        print("PASS correction normalization checks")
    }
}
