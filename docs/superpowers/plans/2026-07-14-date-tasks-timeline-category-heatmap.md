# Date Tasks Timeline / Category / Heatmap Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add 时间线 / 分类 / 复盘 controls to the date-tasks sheet so users can view a day timeline, category completion+duration, and a dark monthly focus heatmap—without changing the half-screen calendar layout.

**Architecture:** Pure rules in `FocusRoundDayViewRules` (Swift) mirrored by `app/focus-round-day-view-rules.ts`. `FocusRoundHistoryItem` gains `startedAt` for timeline sort. UI stays inside `ActionExpeditionHomeReplica.roundDayCalendarSheet` with `dayListMode` + nested heatmap sheet (same nesting pattern as calendar under round history).

**Tech Stack:** SwiftUI, Foundation, Vitest (TypeScript mirror + source-contract tests), existing `FocusRoundStatsStore` / `FocusRoundEvent`.

**Spec:** `docs/superpowers/specs/2026-07-14-date-tasks-timeline-category-heatmap-design.md`

---

## File map

| File | Responsibility |
|------|----------------|
| Create `mylifeos/mylifeos/Models/FocusRoundDayViewRules.swift` | Category enum/infer, timeline sort, heatmap minutes→hours, category summary |
| Create `app/focus-round-day-view-rules.ts` | TS mirror of pure rules |
| Create `app/focus-round-day-view-rules.test.ts` | Unit tests for mirror rules |
| Create `scripts/test-focus-round-day-view-rules.swift` | Swift unit tests for same rules |
| Modify `mylifeos/mylifeos/Models/FocusRoundStatsRules.swift` | Add `startedAt` on `FocusRoundHistoryItem`; map from event |
| Modify `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift` | Buttons, modes, timeline/category UI, heatmap sheet |
| Modify `app/action-growth-detail-sheets.test.ts` | Source contracts for buttons, nesting, modes |
| Modify `scripts/test-action-expedition-restore-prior-home-design.swift` | Require new button strings / nesting |

---

### Task 1: TypeScript day-view rules (TDD)

**Files:**
- Create: `app/focus-round-day-view-rules.ts`
- Create: `app/focus-round-day-view-rules.test.ts`

- [ ] **Step 1: Write the failing test**

```ts
import { describe, expect, it } from "vitest";
import {
  FocusRoundTaskCategory,
  formatHeatmapHours,
  inferTaskCategory,
  minutesByDayKey,
  summarizeCategory,
  timelineSorted,
} from "./focus-round-day-view-rules";

describe("FocusRoundDayViewRules", () => {
  it("infers categories from task titles with custom fallback", () => {
    expect(inferTaskCategory("准备提薪证据")).toBe("事业");
    expect(inferTaskCategory("陪孩子写作业")).toBe("家庭");
    expect(inferTaskCategory("和伴侣沟通一次")).toBe("情感");
    expect(inferTaskCategory("跑步30分钟")).toBe("健康");
    expect(inferTaskCategory("清理一个阻塞项")).toBe("自定义");
  });

  it("sorts timeline ascending by startedAt", () => {
    const items = [
      { id: "b", startedAt: 200, taskTitle: "后" },
      { id: "a", startedAt: 100, taskTitle: "先" },
    ];
    expect(timelineSorted(items).map((x) => x.id)).toEqual(["a", "b"]);
  });

  it("formats heatmap hours from minutes", () => {
    expect(formatHeatmapHours(0)).toBe("");
    expect(formatHeatmapHours(60)).toBe("1h");
    expect(formatHeatmapHours(156)).toBe("2.6h");
  });

  it("aggregates planned minutes by dayKey", () => {
    expect(
      minutesByDayKey([
        { dayKey: "2026-07-14", plannedMinutes: 60 },
        { dayKey: "2026-07-14", plannedMinutes: 30 },
        { dayKey: "2026-07-13", plannedMinutes: 90 },
      ]),
    ).toEqual({ "2026-07-14": 90, "2026-07-13": 90 });
  });

  it("summarizes category completion and duration", () => {
    const summary = summarizeCategory(
      [
        { taskTitle: "跑步", plannedMinutes: 30, settled: true, succeeded: true },
        { taskTitle: "跑步", plannedMinutes: 20, settled: true, succeeded: false },
        { taskTitle: "开会", plannedMinutes: 60, settled: false, succeeded: false },
      ],
      "健康",
    );
    expect(summary).toEqual({
      category: "健康",
      completedCount: 1,
      incompleteCount: 1,
      inProgressCount: 0,
      totalPlannedMinutes: 50,
      itemCount: 2,
    });
  });
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `npx vitest run app/focus-round-day-view-rules.test.ts`  
Expected: FAIL (module not found)

- [ ] **Step 3: Write minimal implementation**

```ts
/** 与 iOS `FocusRoundDayViewRules` 对齐。 */

export type FocusRoundTaskCategory = "事业" | "家庭" | "情感" | "健康" | "自定义";

const KEYWORDS: Record<Exclude<FocusRoundTaskCategory, "自定义">, string[]> = {
  事业: ["事业", "工作", "提薪", "职场", "项目", "客户", "开会", "方案", "目标"],
  家庭: ["家庭", "家人", "父母", "孩子", "家务"],
  情感: ["情感", "恋爱", "伴侣", "关系", "沟通"],
  健康: ["健康", "跑步", "健身", "运动", "睡眠", "减脂"],
};

export function inferTaskCategory(title: string): FocusRoundTaskCategory {
  const t = title.trim();
  for (const cat of ["事业", "家庭", "情感", "健康"] as const) {
    if (KEYWORDS[cat].some((k) => t.includes(k))) return cat;
  }
  return "自定义";
}

export function timelineSorted<T extends { startedAt: number }>(items: T[]): T[] {
  return [...items].sort((a, b) => a.startedAt - b.startedAt);
}

export function formatHeatmapHours(plannedMinutes: number): string {
  const m = Math.max(0, plannedMinutes);
  if (m <= 0) return "";
  const hours = m / 60;
  if (Number.isInteger(hours)) return `${hours}h`;
  const rounded = Math.round(hours * 10) / 10;
  return `${rounded}h`;
}

export function minutesByDayKey(
  events: { dayKey: string; plannedMinutes: number }[],
): Record<string, number> {
  const out: Record<string, number> = {};
  for (const e of events) {
    out[e.dayKey] = (out[e.dayKey] ?? 0) + Math.max(0, e.plannedMinutes);
  }
  return out;
}

export function summarizeCategory(
  items: {
    taskTitle: string;
    plannedMinutes: number;
    settled: boolean;
    succeeded: boolean;
  }[],
  category: FocusRoundTaskCategory,
) {
  const scoped = items.filter((i) => inferTaskCategory(i.taskTitle) === category);
  let completedCount = 0;
  let incompleteCount = 0;
  let inProgressCount = 0;
  let totalPlannedMinutes = 0;
  for (const i of scoped) {
    totalPlannedMinutes += Math.max(0, i.plannedMinutes);
    if (!i.settled) inProgressCount += 1;
    else if (i.succeeded) completedCount += 1;
    else incompleteCount += 1;
  }
  return {
    category,
    completedCount,
    incompleteCount,
    inProgressCount,
    totalPlannedMinutes,
    itemCount: scoped.length,
  };
}

export const ALL_TASK_CATEGORIES: FocusRoundTaskCategory[] = [
  "事业",
  "家庭",
  "情感",
  "健康",
  "自定义",
];
```

- [ ] **Step 4: Run test to verify it passes**

Run: `npx vitest run app/focus-round-day-view-rules.test.ts`  
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add app/focus-round-day-view-rules.ts app/focus-round-day-view-rules.test.ts
git commit -m "test: add focus round day-view rules mirror"
```

---

### Task 2: Swift `FocusRoundDayViewRules` + script test

**Files:**
- Create: `mylifeos/mylifeos/Models/FocusRoundDayViewRules.swift`
- Create: `scripts/test-focus-round-day-view-rules.swift`
- Create: `scripts/run-focus-round-day-view-rules-test.sh` (copy pattern from `scripts/run-focus-round-stats-rules-test.sh`)

- [ ] **Step 1: Write failing Swift script assertions** (script imports by parsing / re-declaring pure functions OR sources the model file—follow existing `scripts/test-focus-round-stats-rules.swift` pattern)

Match Task 1 cases: infer 事业/家庭/情感/健康/自定义；timeline ascending；`formatHeatmapHours(156)=="2.6h"`；`minutesByDayKey`；`summarizeCategory` for 健康.

- [ ] **Step 2: Run script — expect FAIL / missing type**

Run: `bash scripts/run-focus-round-day-view-rules-test.sh` (or `swift scripts/test-focus-round-day-view-rules.swift` if runner wraps sources)

- [ ] **Step 3: Implement Swift rules**

```swift
import Foundation

enum FocusRoundTaskCategory: String, CaseIterable, Equatable {
    case career = "事业"
    case family = "家庭"
    case emotion = "情感"
    case health = "健康"
    case custom = "自定义"
}

enum FocusRoundDayViewRules {
    private static let keywords: [FocusRoundTaskCategory: [String]] = [
        .career: ["事业", "工作", "提薪", "职场", "项目", "客户", "开会", "方案", "目标"],
        .family: ["家庭", "家人", "父母", "孩子", "家务"],
        .emotion: ["情感", "恋爱", "伴侣", "关系", "沟通"],
        .health: ["健康", "跑步", "健身", "运动", "睡眠", "减脂"],
    ]

    static func inferCategory(title: String) -> FocusRoundTaskCategory {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        for cat in [FocusRoundTaskCategory.career, .family, .emotion, .health] {
            if (keywords[cat] ?? []).contains(where: { t.contains($0) }) { return cat }
        }
        return .custom
    }

    static func timelineSorted<T>(_ items: [T], startedAt: (T) -> TimeInterval) -> [T] {
        items.sorted { startedAt($0) < startedAt($1) }
    }

    static func formatHeatmapHours(plannedMinutes: Int) -> String {
        let m = max(0, plannedMinutes)
        guard m > 0 else { return "" }
        let hours = Double(m) / 60.0
        if hours.rounded() == hours { return "\(Int(hours))h" }
        let rounded = (hours * 10).rounded() / 10
        return String(format: "%gh", rounded).replacingOccurrences(of: "h", with: "") + "h"
        // Prefer: if floor(rounded)==rounded { "\(Int(rounded))h" } else { String(format: "%.1fh", rounded) }
    }

    static func minutesByDayKey(events: [(dayKey: String, plannedMinutes: Int)]) -> [String: Int] {
        var out: [String: Int] = [:]
        for e in events {
            out[e.dayKey, default: 0] += max(0, e.plannedMinutes)
        }
        return out
    }

    struct CategorySummary: Equatable {
        let category: FocusRoundTaskCategory
        let completedCount: Int
        let incompleteCount: Int
        let inProgressCount: Int
        let totalPlannedMinutes: Int
        let itemCount: Int
    }

    static func summarizeCategory(
        items: [(taskTitle: String, plannedMinutes: Int, settled: Bool, succeeded: Bool)],
        category: FocusRoundTaskCategory
    ) -> CategorySummary {
        let scoped = items.filter { inferCategory(title: $0.taskTitle) == category }
        var completed = 0, incomplete = 0, inProgress = 0, minutes = 0
        for i in scoped {
            minutes += max(0, i.plannedMinutes)
            if !i.settled { inProgress += 1 }
            else if i.succeeded { completed += 1 }
            else { incomplete += 1 }
        }
        return CategorySummary(
            category: category,
            completedCount: completed,
            incompleteCount: incomplete,
            inProgressCount: inProgress,
            totalPlannedMinutes: minutes,
            itemCount: scoped.count
        )
    }
}
```

Use a clean `formatHeatmapHours` implementation:

```swift
static func formatHeatmapHours(plannedMinutes: Int) -> String {
    let m = max(0, plannedMinutes)
    guard m > 0 else { return "" }
    let hours = Double(m) / 60.0
    let rounded = (hours * 10).rounded() / 10
    if rounded == Double(Int(rounded)) { return "\(Int(rounded))h" }
    return String(format: "%.1fh", rounded)
}
```

- [ ] **Step 4: Ensure Xcode target compiles new file** — if `FocusRoundStatsRules.swift` is already in the target via folder sync / pbxproj, add `FocusRoundDayViewRules.swift` the same way (check how sibling models are registered; this repo often auto-includes `Models/`).

- [ ] **Step 5: Run Swift test — expect PASS**

- [ ] **Step 6: Commit**

```bash
git add mylifeos/mylifeos/Models/FocusRoundDayViewRules.swift \
  scripts/test-focus-round-day-view-rules.swift \
  scripts/run-focus-round-day-view-rules-test.sh
git commit -m "feat: add FocusRoundDayViewRules for timeline category heatmap"
```

---

### Task 3: Expose `startedAt` on history items

**Files:**
- Modify: `mylifeos/mylifeos/Models/FocusRoundStatsRules.swift` (`FocusRoundHistoryItem` + `roundHistory(from:)`)
- Modify: `app/action-growth-detail-sheets.test.ts` or `app/focus-round-stats-rules.test.ts` if needed for `startedAt` string presence
- Modify: `scripts/test-focus-round-stats-rules.swift` if it constructs items

- [ ] **Step 1: Failing assertion**

In `app/action-growth-detail-sheets.test.ts` (or a small Swift script check):

```ts
expect(roundStatsSource).toContain("let startedAt: TimeInterval");
expect(roundStatsSource).toContain("startedAt: event.startedAt");
```

- [ ] **Step 2: Run — FAIL**

- [ ] **Step 3: Update struct + mapper**

```swift
struct FocusRoundHistoryItem: Codable, Equatable, Identifiable {
    let id: String
    let roundNumber: Int
    let taskTitle: String
    let plannedMinutes: Int
    let succeeded: Bool
    let settled: Bool
    let dayKey: String
    let dateLabel: String
    let isAbyssContract: Bool
    let startedAt: TimeInterval
    // statusLabel unchanged
}
```

In `roundHistory(from:)`:

```swift
startedAt: event.startedAt,
```

Add `startedAt` to Codable keys / decode default `0` if needed for old saves of history items (history is derived from events, so usually remapped).

- [ ] **Step 4: Fix any Swift call sites compiling `FocusRoundHistoryItem(...)`**

- [ ] **Step 5: Tests PASS + commit**

```bash
git add mylifeos/mylifeos/Models/FocusRoundStatsRules.swift app/action-growth-detail-sheets.test.ts
git commit -m "feat: expose startedAt on focus round history items"
```

---

### Task 4: Button row + list mode state (UI shell)

**Files:**
- Modify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`
- Modify: `app/action-growth-detail-sheets.test.ts`
- Modify: `scripts/test-action-expedition-restore-prior-home-design.swift`

- [ ] **Step 1: Failing Vitest contracts**

```ts
expect(homeSource).toContain('Text("时间线")');
expect(homeSource).toContain('Text("分类")');
expect(homeSource).toContain('Text("复盘")');
expect(homeSource).toContain("enum DayListMode");
expect(homeSource).toContain("showFocusHeatmapSheet");
```

- [ ] **Step 2: Add state near other round sheet state**

```swift
private enum DayListMode: Equatable {
    case list
    case timeline
    case category(FocusRoundTaskCategory)
}

@State private var dayListMode: DayListMode = .list
@State private var showCategoryPicker = false
@State private var showFocusHeatmapSheet = false
@State private var heatmapMonth = Calendar.current.date(
    from: Calendar.current.dateComponents([.year, .month], from: Date())
) ?? Date()
```

- [ ] **Step 3: Replace day header line in `roundDayCalendarSheet` with HStack**

```swift
HStack(alignment: .center, spacing: AEHR.pt(8, width: screenWidth)) {
    Text("\(dayLabel) · \(selectedDayRoundHistory.count) 局")
        .font(.system(size: AEHR.fz(17, width: screenWidth), weight: .black))
    Spacer(minLength: 0)
    dayActionChip("时间线", active: {
        if case .timeline = dayListMode { return true }
        return false
    }()) {
        if case .timeline = dayListMode { dayListMode = .list }
        else { dayListMode = .timeline }
    }
    dayActionChip("分类", active: {
        if case .category = dayListMode { return true }
        return false
    }()) {
        showCategoryPicker = true
    }
    dayActionChip("复盘", active: false) {
        heatmapMonth = roundCalendarMonth
        showFocusHeatmapSheet = true
    }
}
```

Implement `dayActionChip(_ title:active:action:)` as a small Capsule button matching existing 「查看日期任务」pill style.

- [ ] **Step 4: Reset `dayListMode = .list` when `selectedRoundDayKey` changes** (in the day cell Button action after assignment)

- [ ] **Step 5: On round history sheet dismiss / calendar dismiss, reset modes:**

```swift
dayListMode = .list
showFocusHeatmapSheet = false
showCategoryPicker = false
```

- [ ] **Step 6: Nest heatmap placeholder sheet for compile:**

```swift
// On roundHistorySheet content chain OR on roundDayCalendarSheet root:
.sheet(isPresented: $showFocusHeatmapSheet) {
    focusHeatmapSheet  // stub: Text("热力图") + dismiss for this task
}
```

Attach to **`roundDayCalendarSheet` content** (already nested under history), not parent growth card.

- [ ] **Step 7: Vitest + restore script PASS, commit**

```bash
git commit -m "feat: add date-tasks timeline category review action chips"
```

---

### Task 5: Timeline list UI

**Files:**
- Modify: `ActionExpeditionHomeReplica.swift` list `Group` in `roundDayCalendarSheet`

- [ ] **Step 1: Vitest**

```ts
expect(homeSource).toContain("timelineRoundRows");
expect(homeSource).toContain("FocusRoundDayViewRules.timelineSorted");
```

- [ ] **Step 2: Implement computed + row**

```swift
private var timelineDayRounds: [FocusRoundHistoryItem] {
    FocusRoundDayViewRules.timelineSorted(selectedDayRoundHistory) { $0.startedAt }
}

private func timelineTimeLabel(_ startedAt: TimeInterval) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "zh_CN")
    formatter.dateFormat = "HH:mm"
    return formatter.string(from: Date(timeIntervalSince1970: startedAt))
}
```

In list Group:

```swift
switch dayListMode {
case .list:
    // existing ForEach(selectedDayRoundHistory) / empty
case .timeline:
    if timelineDayRounds.isEmpty { empty }
    else {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(timelineDayRounds) { item in
                    timelineRoundRow(item)
                }
            }
        }
    }
case .category:
    // Task 6
}
```

`timelineRoundRow`: left vertical line + time circle; time label; task title; statusLabel.

- [ ] **Step 3: Manual logic check** — sort ascending unit already covered by rules tests

- [ ] **Step 4: Commit**

```bash
git commit -m "feat: show date-tasks day history as timeline"
```

---

### Task 6: Category picker + summary list

**Files:**
- Modify: `ActionExpeditionHomeReplica.swift`

- [ ] **Step 1: Vitest**

```ts
expect(homeSource).toContain("showCategoryPicker");
expect(homeSource).toContain("FocusRoundTaskCategory");
expect(homeSource).toContain("FocusRoundDayViewRules.summarizeCategory");
```

- [ ] **Step 2: confirmationDialog / sheet picker**

```swift
.confirmationDialog("选择分类", isPresented: $showCategoryPicker, titleVisibility: .visible) {
    ForEach(FocusRoundTaskCategory.allCases, id: \.self) { cat in
        Button(cat.rawValue) { dayListMode = .category(cat) }
    }
    Button("取消", role: .cancel) {}
}
```

- [ ] **Step 3: Category mode content**

```swift
case .category(let cat):
    let summary = FocusRoundDayViewRules.summarizeCategory(
        items: selectedDayRoundHistory.map {
            ($0.taskTitle, $0.plannedMinutes, $0.settled, $0.succeeded)
        },
        category: cat
    )
    let scoped = selectedDayRoundHistory.filter {
        FocusRoundDayViewRules.inferCategory(title: $0.taskTitle) == cat
    }
    VStack(alignment: .leading, spacing: ...) {
        Text("\(cat.rawValue) · 完成 \(summary.completedCount) · 未完成 \(summary.incompleteCount) · 用时 \(summary.totalPlannedMinutes) 分钟")
        // ForEach scoped roundHistoryRow or empty
    }
```

- [ ] **Step 4: Tests PASS + commit**

```bash
git commit -m "feat: add date-tasks category filter and duration summary"
```

---

### Task 7: Focus heatmap sheet (dark)

**Files:**
- Modify: `ActionExpeditionHomeReplica.swift`
- Optionally use `model.roundHistory` / daysWithRounds + plannedMinutes; for month totals prefer aggregating from history items in month or add helper on model.

- [ ] **Step 1: Vitest**

```ts
expect(homeSource).toContain('Text("热力图")');
expect(homeSource).toContain("focusHeatmapSheet");
expect(homeSource).toContain("FocusRoundDayViewRules.formatHeatmapHours");
expect(homeSource).toMatch(
  /roundDayCalendarSheet[\s\S]*showFocusHeatmapSheet|showFocusHeatmapSheet[\s\S]*focusHeatmapSheet/,
);
```

Also assert nesting under date calendar sheet content (similar to roundHistorySheet nesting).

- [ ] **Step 2: Build `focusHeatmapSheet`**

```swift
private var focusHeatmapSheet: some View {
    // Title 热力图
    // Month chevrons bound to heatmapMonth
    // LazyVGrid days 1...n for month
    // For each dayKey: minutes = dayMinutesMap[key]; label = FocusRoundDayViewRules.formatHeatmapHours(...)
    // Cell fill opacity scales with minutes (cap at e.g. 4h)
    // Footer: growthDetailDismissButton { showFocusHeatmapSheet = false }
}
```

```swift
private var heatmapMinutesByDay: [String: Int] {
    FocusRoundDayViewRules.minutesByDayKey(
        events: model.roundHistory.map { ($0.dayKey, $0.plannedMinutes) }
    )
}
```

Reuse calendar grid scaffolding from `roundMonthCalendar` but show hour text inside cells (no blue selection required; optional tap selects day and dismisses heatmap + sets `selectedRoundDayKey`).

- [ ] **Step 3: Nesting**

```swift
// Inside roundDayCalendarSheet return chain:
.sheet(isPresented: $showFocusHeatmapSheet) {
    focusHeatmapSheet
}
```

- [ ] **Step 4: Out of scope checks** — do NOT add 「选择皮肤」「查看年度」「隐藏时长」

- [ ] **Step 5: Commit**

```bash
git commit -m "feat: add dark focus heatmap review sheet"
```

---

### Task 8: Final regression

- [ ] **Step 1: Run**

```bash
npx vitest run app/focus-round-day-view-rules.test.ts app/action-growth-detail-sheets.test.ts
bash scripts/run-focus-round-day-view-rules-test.sh
swift scripts/test-action-expedition-restore-prior-home-design.swift
```

Expected: all PASS

- [ ] **Step 2: Spec coverage checklist**

| Spec item | Task |
|-----------|------|
| 三按钮红框位置 | 4 |
| 时间线升序+状态 | 3,5 |
| 分类五类+用时 | 1,2,6 |
| 复盘热力图嵌套+时长格 | 7 |
| 不做皮肤/年度 | 7 |
| 布局不变（半屏月历） | 4–7 不改 calendarHeight |

- [ ] **Step 3: Commit any test polish**

```bash
git commit -m "test: lock date-tasks timeline category heatmap contracts"
```

---

## Self-review (plan vs spec)

1. **Spec coverage:** Timeline, category, heatmap A, nesting, no skin/year — all tasked.  
2. **Placeholders:** None intentional; `formatHeatmapHours` has an explicit preferred implementation.  
3. **Types:** `FocusRoundTaskCategory` / `DayListMode` / `startedAt` consistent across tasks.

---

## Execution handoff

Plan complete and saved to `docs/superpowers/plans/2026-07-14-date-tasks-timeline-category-heatmap.md`.

**Two execution options:**

1. **Subagent-Driven (recommended)** — fresh subagent per task, review between tasks  
2. **Inline Execution** — execute in this session with executing-plans checkpoints  

Which approach?
