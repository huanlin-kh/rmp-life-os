import Foundation

let pagePath = "mylifeos/mylifeos/Views/ActionPageLayout.swift"
let pageText = try String(contentsOfFile: pagePath, encoding: .utf8)

func fail(_ message: String) -> Never {
    fputs("FAIL: \(message)\n", stderr)
    exit(1)
}

let requiredSnippets = [
    "@State private var focusSessionIsBeginnerExpedition = false",
    "private var focusSessionWarnsOnScreenSwitch: Bool",
    "focusSessionIsBeginnerExpedition || !focusAbyssEngagedForSession",
    "private var focusBackgroundInterruptMessage: String",
    "focusSessionIsBeginnerExpedition = isBeginnerExpedition",
    "focusSessionIsBeginnerExpedition = false",
    "if focusSessionWarnsOnScreenSwitch {",
    "isPaused = true",
    "showFocusBackgroundInterruptOverlay = true",
    #"新手引导专注切屏，中断了第一次行动闭环。"#,
    #"主页专注切屏，中断了本次行动闭环。"#,
    #"home_focus_screen_switch"#,
    #"请保持在专注页面。切屏会暂停新手引导专注，本轮需要重新开始。"#,
    #"请保持在专注页面。切屏会暂停本次专注，本轮需要重新开始。"#,
    #"Text(backgroundInterruptMessage)"#,
    "backgroundInterruptMessage: focusBackgroundInterruptMessage",
]

for snippet in requiredSnippets where !pageText.contains(snippet) {
    fail("missing beginner focus screen-switch guard snippet: \(snippet)")
}

let staleSnippets = [
    "guard Date().timeIntervalSince(began) > 30 else { return }",
    "awaySeconds > 30",
    #"Text("请保持在专注页面。切屏会暂停新手引导专注，本轮需要重新开始。")"#,
    #"Text("专注已中断")"#,
]

for snippet in staleSnippets where pageText.contains(snippet) {
    fail("found stale delayed/background interrupt snippet: \(snippet)")
}

print("PASS beginner focus screen switch warning")
