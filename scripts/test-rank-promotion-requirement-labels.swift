import Foundation

let paths = [
    "mylifeos/mylifeos/Views/ActionPageLayout.swift",
    "mylifeos/mylifeos/Views/HonorReviewPageLayout.swift",
]

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

for path in paths {
    let source = try String(contentsOfFile: path, encoding: .utf8)
    let rowFunctionName = path.contains("HonorReview")
        ? "private func honorRequirementGridRow"
        : "private func requirementGridRow"

    guard let rowStart = source.range(of: rowFunctionName),
          let rowEnd = source.range(of: "private func", range: rowStart.upperBound..<source.endIndex)
    else {
        fail("missing requirement row in \(path)")
    }

    let row = String(source[rowStart.lowerBound..<rowEnd.lowerBound])
    guard row.contains("Text(title)") && row.contains(".fixedSize(horizontal: true, vertical: false)") else {
        fail("requirement title must resist horizontal compression in \(path)")
    }
    guard row.contains("Text(title)") && row.contains(".foregroundStyle(Color(red: 0.08, green: 0.18, blue: 0.32))") else {
        fail("requirement title must use an explicit dark foreground in \(path)")
    }

    for label in ["竞技分", "累积活跃天数", "里程碑数量"] {
        guard source.contains("title: \"\(label)\"") else {
            fail("missing exact label \(label) in \(path)")
        }
    }
}

print("PASS rank promotion requirement labels")
