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
