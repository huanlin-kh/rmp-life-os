import Foundation

let path = "mylifeos/mylifeos/Views/ActionPageLayout.swift"
let text = try String(contentsOfFile: path, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

guard let pageStart = text.range(of: "private struct BeginnerExpeditionFocusPage: View") else {
    fail("missing beginner expedition focus page")
}

let pageText = String(text[pageStart.lowerBound...])

if pageText.contains("Image(\"beginner_focus_reference\")") {
    fail("beginner focus must not use a precomposed screenshot behind live controls")
}

guard pageText.contains("Image(\"be12\")") else {
    fail("beginner focus must use the clean beach background")
}

print("PASS beginner focus clean background")
