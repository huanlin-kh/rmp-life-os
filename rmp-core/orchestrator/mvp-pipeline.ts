/**
 * RMP MVP — Intent -> Result -> Verify -> Action.
 *
 * This path is intentionally separate from the existing full pipeline:
 * no blueprint, no position engine, no free-form generation.
 */

import { STANDARD_RESULTS } from "../result-clarification/result-library";

export type RMPMVPDomain = "财富" | "形象" | "关系" | "健康" | "职业" | "情绪";
export type RMPMVPStatus = "intent" | "result" | "verify" | "blueprint" | "action";

export type Stage = {
  name: string;
  gates: string[];
  steps: string[];
};

export type RMPMVPState = {
  sessionId: string;
  rawInput: string;
  domain: string;
  result: string;
  verificationGoal: string;
  stages: Stage[];
  currentStage: number;
  currentAction: string;
  status: RMPMVPStatus;
  evidence: string[];
};

export type RMPMVPAction = {
  task: string;
  target: string;
  completionStandard: string;
  estimatedMinutes: 15;
};

export type RMPMVPResult = {
  state: RMPMVPState;
  turns: RMPMVPStatus[];
  action: RMPMVPAction;
};

const DOMAIN_RESULTS: Record<RMPMVPDomain, string[]> = {
  财富: [
    "获得副业收入",
    "增加月收入（+3000以上）",
    "获得第一桶金（1万+）",
    "获得稳定现金流",
  ],
  形象: ["改善皮肤状态", "提升体脂/减脂成功", "提升整体形象评分"],
  关系: ["脱单", "建立稳定恋爱关系"],
  健康: ["减重5kg", "减重10kg", "形成稳定运动习惯（30天）"],
  职业: [
    "获得Offer",
    "获得面试机会",
    "完成转行",
    "获得第一位付费用户",
    "获得100用户",
    "获得第一个可上线产品",
  ],
  情绪: ["连续执行计划30天（无中断）", "找到明确人生方向"],
};

const VERIFICATION_GOALS: Record<string, string> = {
  获得副业收入: "30天获得 >= 1000元副业收入",
  "增加月收入（+3000以上）": "90天内月收入提升3000元并可核对",
  "获得第一桶金（1万+）": "90天内存款达到1万元并可核对",
  获得稳定现金流: "90天内连续3个月维持稳定正现金流",
  改善皮肤状态: "30天皮肤状态明显改善并可对比记录",
  提升整体形象评分: "30天内形象自评与第三方评价同步提升",
  脱单: "90天内完成3次有效约会并出现进展信号",
  建立稳定恋爱关系: "90天内建立稳定恋爱关系（双方确认）",
  "减重5kg": "90天内减重5kg并可测量核对",
  "减重10kg": "180天内减重10kg并可测量核对",
  "形成稳定运动习惯（30天）": "连续30天完成计划运动且无中断记录",
  获得Offer: "90天内获得目标岗位Offer",
  获得面试机会: "60天内获得3个有效面试机会",
  完成转行: "90天内获得新领域实习/试用机会",
  获得第一位付费用户: "90天内获得1位真实付费用户",
  获得100用户: "90天内获得100位真实用户",
  获得第一个可上线产品: "60天内上线第一个可对外使用的产品",
  "连续执行计划30天（无中断）": "连续30天完成计划关键行动无中断",
  找到明确人生方向: "90天内选定1个方向并完成最小验证实验",
};

const ACTIONS: Record<string, RMPMVPAction> = {
  获得副业收入: {
    task: "发送3条私信",
    target: "获得1个回应",
    completionStandard: "至少1人回复",
    estimatedMinutes: 15,
  },
  改善皮肤状态: {
    task: "完成1组皮肤前后对比记录",
    target: "获得1份可对比记录",
    completionStandard: "照片/记录可复查",
    estimatedMinutes: 15,
  },
};

function strip(text: string): string {
  return text.trim().replace(/\s+/g, "");
}

function assertFixedResultLibrary(): void {
  const fixed = new Set(STANDARD_RESULTS.map((item) => item.text));
  const configured = Object.values(DOMAIN_RESULTS).flat();

  if (configured.length !== 20) {
    throw new Error("RMP MVP result library must contain exactly 20 results");
  }

  for (const result of configured) {
    if (!fixed.has(result)) {
      throw new Error(`RMP MVP result is not in fixed 20-result library: ${result}`);
    }
  }
}

function emptyState(rawInput: string, sessionId: string): RMPMVPState {
  return {
    sessionId,
    rawInput,
    domain: "",
    result: "",
    verificationGoal: "",
    stages: [],
    currentStage: 0,
    currentAction: "",
    status: "intent",
    evidence: [],
  };
}

function mergeForward(
  state: RMPMVPState,
  expectedStatus: RMPMVPStatus,
  nextStatus: RMPMVPStatus,
  patch: Partial<RMPMVPState>
): RMPMVPState {
  if (state.status !== expectedStatus) {
    throw new Error(`RMP MVP state flow violation: expected ${expectedStatus}, got ${state.status}`);
  }

  return {
    ...state,
    ...patch,
    status: nextStatus,
  };
}

export function runRMPMVPIntentEngine(input: { rawInput: string }): { domain: RMPMVPDomain } {
  const text = strip(input.rawInput);
  if (!text) throw new Error("rawInput is required");

  if (["赚钱", "搞钱", "收入", "副业", "现金流", "第一桶金", "月收入"].some((key) => text.includes(key))) {
    return { domain: "财富" };
  }
  if (["变美", "形象", "皮肤", "颜值", "好看", "穿搭", "气质"].some((key) => text.includes(key))) {
    return { domain: "形象" };
  }
  if (["脱单", "恋爱", "关系", "约会", "伴侣"].some((key) => text.includes(key))) {
    return { domain: "关系" };
  }
  if (["健康", "减重", "减肥", "运动", "健身", "睡眠"].some((key) => text.includes(key))) {
    return { domain: "健康" };
  }
  if (["工作", "职业", "offer", "面试", "转行", "创业", "产品", "用户"].some((key) => text.toLowerCase().includes(key))) {
    return { domain: "职业" };
  }
  return { domain: "情绪" };
}

export function runRMPMVPResultEngine(input: { domain: RMPMVPDomain }): {
  result: string;
  candidates: string[];
} {
  const candidates = DOMAIN_RESULTS[input.domain];
  if (!candidates) throw new Error(`Unsupported RMP MVP domain: ${input.domain}`);
  return { result: candidates[0], candidates: [...candidates] };
}

export function runRMPMVPVerificationEngine(input: { result: string }): { verificationGoal: string } {
  const verificationGoal = VERIFICATION_GOALS[input.result];
  if (!verificationGoal) throw new Error(`No verification goal for result: ${input.result}`);
  return { verificationGoal };
}

export function runRMPMVPActionEngine(input: { result: string }): RMPMVPAction {
  return ACTIONS[input.result] ?? {
    task: "完成1个最小验证动作",
    target: "获得1条可核对反馈",
    completionStandard: "留下可复查记录",
    estimatedMinutes: 15,
  };
}

function runRMPMVPImpl(rawInput: string, sessionId = crypto.randomUUID()): RMPMVPResult {
  assertFixedResultLibrary();

  let state = emptyState(rawInput, sessionId);
  const turns: RMPMVPStatus[] = [];

  const intent = runRMPMVPIntentEngine({ rawInput: state.rawInput });
  state = mergeForward(state, "intent", "result", {
    domain: intent.domain,
    evidence: [...state.evidence, `intent:${intent.domain}`],
  });
  turns.push("intent");

  const result = runRMPMVPResultEngine({ domain: intent.domain });
  state = mergeForward(state, "result", "verify", {
    result: result.result,
    evidence: [...state.evidence, `result:${result.result}`],
  });
  turns.push("result");

  const verification = runRMPMVPVerificationEngine({ result: state.result });
  state = mergeForward(state, "verify", "action", {
    verificationGoal: verification.verificationGoal,
    evidence: [...state.evidence, `verify:${verification.verificationGoal}`],
  });
  turns.push("verify");

  const action = runRMPMVPActionEngine({ result: state.result });
  state = mergeForward(state, "action", "action", {
    currentAction: action.task,
    evidence: [...state.evidence, `action:${action.task}`],
  });
  turns.push("action");

  return { state, turns, action };
}

export const runRMPMVP = runRMPMVPImpl;
