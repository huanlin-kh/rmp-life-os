import Foundation

@main
enum ResultClarificationV3CriticalFixTests {
    static func main() {
        assertSynthesis(
            original: "我想成功",
            path: ["成功", "实现某个具体目标"],
            expected: "待澄清的具体目标方向"
        )
        assertSynthesis(
            original: "我想发财",
            path: ["发财", "被动收入覆盖生活费"],
            expected: "获得足以覆盖生活费的被动收入"
        )
        assertSynthesis(
            original: "我想做自媒体",
            path: ["做自媒体", "获得收入"],
            expected: "通过自媒体获得收入"
        )
        assertSynthesis(
            original: "我想做自媒体",
            path: ["做自媒体", "获得收入", "副业收入"],
            expected: "通过自媒体获得副业收入"
        )
        assertSynthesis(
            original: "我想成为健身教练",
            path: ["成为健身教练", "私教接单教练"],
            expected: "成为可接单的私教健身教练"
        )
        assertSynthesis(
            original: "我想结婚但没有对象",
            path: ["结婚但没有对象", "找到长期伴侣"],
            expected: "找到长期伴侣并建立稳定关系"
        )
        assertSynthesis(
            original: "我想赚钱但不知道做什么",
            path: ["赚钱但不知道做什么", "找到赚钱方向"],
            expected: "找到适合自己的赚钱方向"
        )

        print("result clarification v3 critical fix assertions passed")
    }

    private static func assertSynthesis(
        original: String,
        path: [String],
        expected: String
    ) {
        let actual = ResultClarificationCurrentNodeSynthesizer.synthesize(
            originalInput: original,
            confirmedPath: path
        )
        precondition(
            actual == expected,
            "\(original) + \(path) expected \(expected), got \(actual)"
        )
    }
}
