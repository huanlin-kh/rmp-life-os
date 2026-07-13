export type ResultDomain =
  | "wealth_income"
  | "appearance"
  | "health_management"
  | "learning_growth"
  | "job_hunting"
  | "dating"
  | "emotion_psychology"
  | "discipline"
  | "time_management"
  | "content_creation"
  | "startup_career"
  | "unknown";

export type SemanticClass =
  | "wealth"
  | "career"
  | "startup"
  | "health"
  | "appearance"
  | "relationship"
  | "discipline"
  | "life_direction"
  | "emotion"
  | "skill_learning"
  | "lifestyle"
  | "family"
  | "social"
  | "time"
  | "content"
  | "education_exam"
  | "finance_debt"
  | "environment"
  | "spirituality"
  | "dream_achievement";

export type ClarificationStage =
  | "idle"
  | "choosing_result"
  | "confirming_result"
  | "goal_switch_pending"
  | "converged";

export type OutputType =
  | "candidate_selection"
  | "duplicate_goal"
  | "goal_switch_confirmation"
  | "clarification_needed"
  | "result_confirmation";

export type ClarificationReason = "vision_is_not_result" | "means_is_not_result" | "domain_unknown";

export type Candidate = {
  id: string;
  domain: ResultDomain;
  semanticClass: SemanticClass;
  label: "A" | "B" | "C" | "D";
  text: string;
  resultStrength: "strong";
};

export type SwitchOption = {
  label: "A" | "B" | "C";
  action: "continue_current" | "switch_goal" | "create_new_goal";
  text: string;
};

export type ClarificationOutput =
  | {
      type: "candidate_selection" | "duplicate_goal";
      stage: ClarificationStage;
      domain: ResultDomain;
      semanticClass: SemanticClass | "unknown";
      candidates: Candidate[];
      promptFingerprint: string;
    }
  | {
      type: "goal_switch_confirmation";
      stage: "goal_switch_pending";
      domain: ResultDomain;
      pendingDomain: ResultDomain;
      pendingSemanticClass: SemanticClass | "unknown";
      options: SwitchOption[];
    }
  | {
      type: "clarification_needed";
      stage: ClarificationStage;
      reason: ClarificationReason;
      domain: ResultDomain;
      semanticClass: SemanticClass | "unknown";
      pendingDomain?: ResultDomain;
      pendingSemanticClass?: SemanticClass | "unknown";
      candidates: Candidate[];
      promptFingerprint: string;
    }
  | {
      type: "result_confirmation";
      stage: "confirming_result";
      domain: ResultDomain;
      semanticClass: SemanticClass | "unknown";
      confirmedResult: string;
      promptFingerprint: string;
    };

export type ClarificationState = {
  currentGoalText: string | null;
  currentGoalKey: string | null;
  currentDomain: ResultDomain | null;
  currentSemanticClass: SemanticClass | "unknown" | null;
  currentResult: string | null;
  stage: ClarificationStage;
  candidates: Candidate[];
  pendingSwitch: {
    newGoalText: string;
    newGoalKey: string;
    pendingDomain: ResultDomain;
    pendingSemanticClass: SemanticClass | "unknown";
    previousStage: ClarificationStage;
    previousCandidates: Candidate[];
  } | null;
  lastPromptFingerprint: string | null;
  revision: number;
};

export type RegressionCase = {
  id: string;
  steps: string[];
  expect: {
    type?: OutputType;
    domain?: ResultDomain;
    reason?: ClarificationReason;
    stage?: ClarificationStage;
    pendingDomain?: ResultDomain;
    noSwitch?: boolean;
    candidateDomain?: ResultDomain;
    resultContains?: string;
    forbidPatterns?: string[];
    notRepeatPrompt?: boolean;
  };
};

export type RegressionFailure = {
  id: string;
  category: string;
  message: string;
  expected: RegressionCase["expect"];
  actual: ClarificationOutput;
};

export type RegressionReport = {
  total: number;
  passed: number;
  failed: number;
  passRate: number;
  failures: RegressionFailure[];
  attribution: Record<string, number>;
};

export const SEMANTIC_CLASSES: SemanticClass[] = [
  "wealth",
  "career",
  "startup",
  "health",
  "appearance",
  "relationship",
  "discipline",
  "life_direction",
  "emotion",
  "skill_learning",
  "lifestyle",
  "family",
  "social",
  "time",
  "content",
  "education_exam",
  "finance_debt",
  "environment",
  "spirituality",
  "dream_achievement",
];

export const SEMANTIC_RESULT_ENTRIES: Record<SemanticClass, Candidate[]> = {
  wealth: [
    semanticCandidate("wealth", "A", "获得副业收入"),
    semanticCandidate("wealth", "B", "增加月收入"),
    semanticCandidate("wealth", "C", "获得第一桶金"),
    semanticCandidate("wealth", "D", "获得稳定现金流"),
  ],
  career: [
    semanticCandidate("career", "A", "获得Offer"),
    semanticCandidate("career", "B", "获得面试机会"),
    semanticCandidate("career", "C", "完成转行"),
    semanticCandidate("career", "D", "进入理想公司"),
  ],
  startup: [
    semanticCandidate("startup", "A", "获得第一位用户"),
    semanticCandidate("startup", "B", "获得第一位付费用户"),
    semanticCandidate("startup", "C", "获得100用户"),
    semanticCandidate("startup", "D", "产品上线"),
  ],
  health: [
    semanticCandidate("health", "A", "减重5kg"),
    semanticCandidate("health", "B", "减重10kg"),
    semanticCandidate("health", "C", "形成运动习惯"),
    semanticCandidate("health", "D", "恢复稳定睡眠"),
  ],
  appearance: [
    semanticCandidate("appearance", "A", "减脂成功"),
    semanticCandidate("appearance", "B", "改善皮肤"),
    semanticCandidate("appearance", "C", "提升穿搭水平"),
    semanticCandidate("appearance", "D", "提升整体气质"),
  ],
  relationship: [
    semanticCandidate("relationship", "A", "脱单"),
    semanticCandidate("relationship", "B", "建立稳定关系"),
    semanticCandidate("relationship", "C", "完成第一次约会"),
    semanticCandidate("relationship", "D", "修复关键关系"),
  ],
  discipline: [
    semanticCandidate("discipline", "A", "连续执行30天"),
    semanticCandidate("discipline", "B", "形成执行习惯"),
    semanticCandidate("discipline", "C", "减少拖延次数"),
    semanticCandidate("discipline", "D", "完成关键任务闭环"),
  ],
  life_direction: [
    semanticCandidate("life_direction", "A", "找到人生方向"),
    semanticCandidate("life_direction", "B", "明确长期目标"),
    semanticCandidate("life_direction", "C", "完成关键选择"),
    semanticCandidate("life_direction", "D", "明确下一阶段主线"),
  ],
  emotion: [
    semanticCandidate("emotion", "A", "降低焦虑频率"),
    semanticCandidate("emotion", "B", "减少内耗"),
    semanticCandidate("emotion", "C", "建立情绪稳定机制"),
    semanticCandidate("emotion", "D", "提升自信稳定感"),
  ],
  skill_learning: [
    semanticCandidate("skill_learning", "A", "掌握一项核心技能"),
    semanticCandidate("skill_learning", "B", "完成能力提升"),
    semanticCandidate("skill_learning", "C", "形成知识体系"),
    semanticCandidate("skill_learning", "D", "完成作品证明"),
  ],
  lifestyle: [
    semanticCandidate("lifestyle", "A", "改善生活状态"),
    semanticCandidate("lifestyle", "B", "形成稳定生活习惯"),
    semanticCandidate("lifestyle", "C", "优化日常时间结构"),
    semanticCandidate("lifestyle", "D", "改善居住环境"),
  ],
  family: [
    semanticCandidate("family", "A", "改善家庭沟通"),
    semanticCandidate("family", "B", "建立家庭边界"),
    semanticCandidate("family", "C", "完成婚姻关键决定"),
    semanticCandidate("family", "D", "提升家庭稳定度"),
  ],
  social: [
    semanticCandidate("social", "A", "建立高质量社交圈"),
    semanticCandidate("social", "B", "恢复关键人际关系"),
    semanticCandidate("social", "C", "提升表达影响力"),
    semanticCandidate("social", "D", "获得稳定支持网络"),
  ],
  time: [
    semanticCandidate("time", "A", "获得每日深度工作时间"),
    semanticCandidate("time", "B", "减少时间浪费"),
    semanticCandidate("time", "C", "形成周计划节奏"),
    semanticCandidate("time", "D", "完成时间结构重建"),
  ],
  content: [
    semanticCandidate("content", "A", "稳定内容输出"),
    semanticCandidate("content", "B", "获得目标粉丝增长"),
    semanticCandidate("content", "C", "完成内容账号定位"),
    semanticCandidate("content", "D", "形成内容作品集"),
  ],
  education_exam: [
    semanticCandidate("education_exam", "A", "通过目标考试"),
    semanticCandidate("education_exam", "B", "获得目标分数"),
    semanticCandidate("education_exam", "C", "拿到证书"),
    semanticCandidate("education_exam", "D", "获得奖学金资格"),
  ],
  finance_debt: [
    semanticCandidate("finance_debt", "A", "还清债务"),
    semanticCandidate("finance_debt", "B", "建立存款缓冲"),
    semanticCandidate("finance_debt", "C", "降低固定支出"),
    semanticCandidate("finance_debt", "D", "建立现金流安全线"),
  ],
  environment: [
    semanticCandidate("environment", "A", "完成居住整理"),
    semanticCandidate("environment", "B", "改善工作环境"),
    semanticCandidate("environment", "C", "建立专注空间"),
    semanticCandidate("environment", "D", "完成搬家或空间调整"),
  ],
  spirituality: [
    semanticCandidate("spirituality", "A", "建立稳定精神支点"),
    semanticCandidate("spirituality", "B", "完成信念整理"),
    semanticCandidate("spirituality", "C", "形成内在秩序"),
    semanticCandidate("spirituality", "D", "获得平静感"),
  ],
  dream_achievement: [
    semanticCandidate("dream_achievement", "A", "完成阶段性梦想里程碑"),
    semanticCandidate("dream_achievement", "B", "获得公开认可"),
    semanticCandidate("dream_achievement", "C", "完成代表作品"),
    semanticCandidate("dream_achievement", "D", "达成个人突破"),
  ],
};

export const RESULT_CANDIDATE_LIBRARY: Record<Exclude<ResultDomain, "unknown">, Candidate[]> = {
  wealth_income: resultEntriesForDomain("wealth_income"),
  appearance: resultEntriesForDomain("appearance"),
  health_management: resultEntriesForDomain("health_management"),
  learning_growth: resultEntriesForDomain("learning_growth"),
  job_hunting: resultEntriesForDomain("job_hunting"),
  dating: resultEntriesForDomain("dating"),
  emotion_psychology: resultEntriesForDomain("emotion_psychology"),
  discipline: resultEntriesForDomain("discipline"),
  time_management: resultEntriesForDomain("time_management"),
  content_creation: resultEntriesForDomain("content_creation"),
  startup_career: resultEntriesForDomain("startup_career"),
};

export class ClarificationStateMachine {
  private state: ClarificationState = {
    currentGoalText: null,
    currentGoalKey: null,
    currentDomain: null,
    currentSemanticClass: null,
    currentResult: null,
    stage: "idle",
    candidates: [],
    pendingSwitch: null,
    lastPromptFingerprint: null,
    revision: 0,
  };

  submit(rawInput: string): ClarificationOutput {
    const input = normalizeInput(rawInput);
    if (!input) {
      return this.clarification("domain_unknown", "unknown", this.state.stage);
    }

    if (this.state.stage === "goal_switch_pending" && this.state.pendingSwitch) {
      return this.handlePendingSwitch(input);
    }

    if (isChoice(input) && this.state.stage === "choosing_result") {
      return this.selectCandidate(input);
    }

    if (isContinueCurrent(input) && this.state.currentDomain) {
      return this.outputCandidates("duplicate_goal", this.state.currentDomain);
    }

    const analysis = analyzeInput(input);
    if (isChoice(input) && this.state.stage !== "choosing_result") {
      return this.clarification("domain_unknown", this.state.currentDomain ?? "unknown", this.state.stage);
    }

    if (this.state.currentGoalKey && analysis.goalKey === this.state.currentGoalKey) {
      return this.outputCandidates("duplicate_goal", this.state.currentDomain ?? analysis.domain);
    }

    if (this.state.currentGoalKey && shouldSwitchGoal(this.state, analysis)) {
      this.state.pendingSwitch = {
        newGoalText: input,
        newGoalKey: analysis.goalKey,
        pendingDomain: analysis.domain,
        pendingSemanticClass: analysis.semanticClass,
        previousStage: this.state.stage,
        previousCandidates: this.state.candidates,
      };
      this.state.stage = "goal_switch_pending";
      this.state.revision += 1;

      if (analysis.level === "vision") {
        return this.clarification("vision_is_not_result", analysis.domain, "goal_switch_pending", analysis.domain);
      }
      if (analysis.level === "means") {
        return this.clarification("means_is_not_result", analysis.domain, "goal_switch_pending", analysis.domain);
      }

      return {
        type: "goal_switch_confirmation",
        stage: "goal_switch_pending",
        domain: this.state.currentDomain ?? "unknown",
        pendingDomain: analysis.domain,
        pendingSemanticClass: analysis.semanticClass,
        options: switchOptions(),
      };
    }

    return this.startGoal(input, analysis);
  }

  getState(): ClarificationState {
    return structuredClone(this.state);
  }

  private handlePendingSwitch(input: string): ClarificationOutput {
    const pending = this.state.pendingSwitch;
    if (!pending) {
      return this.clarification("domain_unknown", "unknown", this.state.stage);
    }

    if (input === "A" || isContinueCurrent(input)) {
      this.state.stage = pending.previousStage;
      this.state.candidates = pending.previousCandidates;
      this.state.pendingSwitch = null;
      this.state.revision += 1;
      return this.outputCandidates("candidate_selection", this.state.currentDomain ?? "unknown");
    }

    if (input === "B" || input === "C" || isSwitchCurrent(input)) {
      const nextText = pending.newGoalText;
      this.state.pendingSwitch = null;
      return this.startGoal(nextText, analyzeInput(nextText));
    }

    const analysis = analyzeInput(input);
    this.state.pendingSwitch = {
      ...pending,
      newGoalText: input,
      newGoalKey: analysis.goalKey,
      pendingDomain: analysis.domain,
      pendingSemanticClass: analysis.semanticClass,
    };
    this.state.revision += 1;
    return {
      type: "goal_switch_confirmation",
      stage: "goal_switch_pending",
      domain: this.state.currentDomain ?? "unknown",
      pendingDomain: analysis.domain,
      pendingSemanticClass: analysis.semanticClass,
      options: switchOptions(),
    };
  }

  private startGoal(input: string, analysis: InputAnalysis): ClarificationOutput {
    this.state.currentGoalText = input;
    this.state.currentGoalKey = analysis.goalKey;
    this.state.currentDomain = analysis.domain;
    this.state.currentSemanticClass = analysis.semanticClass;
    this.state.currentResult = null;
    this.state.pendingSwitch = null;
    this.state.revision += 1;

    if (analysis.level === "vision") {
      this.state.stage = "choosing_result";
      this.state.candidates = candidatesForSemanticClass(analysis.semanticClass);
      return this.clarification("vision_is_not_result", analysis.domain, "choosing_result");
    }

    if (analysis.level === "means") {
      this.state.stage = "choosing_result";
      this.state.candidates = candidatesForSemanticClass(analysis.semanticClass);
      return this.clarification("means_is_not_result", analysis.domain, "choosing_result");
    }

    this.state.stage = "choosing_result";
    this.state.candidates = candidatesForSemanticClass(analysis.semanticClass);
    return this.outputCandidates("candidate_selection", analysis.domain);
  }

  private selectCandidate(label: "A" | "B" | "C" | "D"): ClarificationOutput {
    const selected = this.state.candidates.find((candidate) => candidate.label === label);
    if (!selected) {
      return this.clarification("domain_unknown", this.state.currentDomain ?? "unknown", this.state.stage);
    }

    this.state.stage = "confirming_result";
    this.state.currentResult = selected.text;
    this.state.revision += 1;
    const promptFingerprint = `confirm:${selected.id}`;
    this.state.lastPromptFingerprint = promptFingerprint;
    return {
      type: "result_confirmation",
      stage: "confirming_result",
      domain: selected.domain,
      semanticClass: selected.semanticClass,
      confirmedResult: selected.text,
      promptFingerprint,
    };
  }

  private outputCandidates(type: "candidate_selection" | "duplicate_goal", domain: ResultDomain): ClarificationOutput {
    this.state.stage = "choosing_result";
    this.state.candidates = candidatesForSemanticClass(this.state.currentSemanticClass ?? domainToSemanticClass(domain));
    const semanticClass = this.state.currentSemanticClass ?? domainToSemanticClass(domain);
    const promptFingerprint = `choose:${semanticClass}:${this.state.currentGoalKey ?? "unknown"}`;
    this.state.lastPromptFingerprint = promptFingerprint;
    return {
      type,
      stage: "choosing_result",
      domain,
      semanticClass,
      candidates: this.state.candidates,
      promptFingerprint,
    };
  }

  private clarification(
    reason: ClarificationReason,
    domain: ResultDomain,
    stage: ClarificationStage,
    pendingDomain?: ResultDomain,
  ): ClarificationOutput {
    const semanticClass = pendingDomain ? domainToSemanticClass(pendingDomain) : (this.state.currentSemanticClass ?? domainToSemanticClass(domain));
    const candidates = candidatesForSemanticClass(semanticClass);
    if (domain !== "unknown") {
      this.state.candidates = candidates;
    }
    const promptFingerprint = `clarify:${reason}:${domain}`;
    this.state.lastPromptFingerprint = promptFingerprint;
    return {
      type: "clarification_needed",
      stage,
      reason,
      domain,
      semanticClass,
      pendingDomain,
      pendingSemanticClass: pendingDomain ? domainToSemanticClass(pendingDomain) : undefined,
      candidates,
      promptFingerprint,
    };
  }
}

export function runClarificationRegression(regressionCases: RegressionCase[]): RegressionReport {
  const failures: RegressionFailure[] = [];

  for (const regressionCase of regressionCases) {
    const machine = new ClarificationStateMachine();
    let output: ClarificationOutput | null = null;
    let previousFingerprint: string | null = null;

    for (const step of regressionCase.steps) {
      previousFingerprint = machine.getState().lastPromptFingerprint;
      output = machine.submit(step);
    }

    if (!output) {
      continue;
    }

    const failure = evaluateCase(regressionCase, output, machine.getState(), previousFingerprint);
    if (failure) {
      failures.push(failure);
    }
  }

  const attribution = failures.reduce<Record<string, number>>((counts, failure) => {
    counts[failure.category] = (counts[failure.category] ?? 0) + 1;
    return counts;
  }, {});

  return {
    total: regressionCases.length,
    passed: regressionCases.length - failures.length,
    failed: failures.length,
    passRate: (regressionCases.length - failures.length) / regressionCases.length,
    failures,
    attribution,
  };
}

type InputLevel = "vision" | "means" | "direction" | "result";

type InputAnalysis = {
  domain: ResultDomain;
  goalKey: string;
  level: InputLevel;
  resultText: string;
  semanticClass: SemanticClass | "unknown";
};

function semanticCandidate(semanticClass: SemanticClass, label: "A" | "B" | "C" | "D", text: string): Candidate {
  const domain = semanticClassToDomain(semanticClass);
  return {
    id: `${semanticClass}:${label}`,
    domain,
    semanticClass,
    label,
    text,
    resultStrength: "strong",
  };
}

function resultEntriesForDomain(domain: Exclude<ResultDomain, "unknown">): Candidate[] {
  const semanticClass = domainToSemanticClass(domain);
  if (semanticClass === "unknown") {
    return [];
  }
  return SEMANTIC_RESULT_ENTRIES[semanticClass].map((entry) => ({
    ...entry,
    domain,
    id: `${domain}:${entry.label}`,
  }));
}

function candidatesForSemanticClass(semanticClass: SemanticClass | "unknown"): Candidate[] {
  if (semanticClass === "unknown") {
    return [];
  }
  return SEMANTIC_RESULT_ENTRIES[semanticClass] ?? [];
}

function normalizeInput(input: string): string {
  const trimmed = input.trim().replace(/\s+/g, "");
  const upper = trimmed.toUpperCase();
  if (/^[ABCD]$/.test(upper)) {
    return upper;
  }
  return trimmed
    .replace(/^我想要?/, "我想")
    .replace(/但是|但/g, "")
    .replace(/不知道做什么|不知道怎么做|一点|一下/g, "");
}

function isChoice(input: string): input is "A" | "B" | "C" | "D" {
  return input === "A" || input === "B" || input === "C" || input === "D";
}

function isContinueCurrent(input: string): boolean {
  return /继续当前|不切换|先这个|还是这个/.test(input);
}

function isSwitchCurrent(input: string): boolean {
  return /换成这个|改成这个|就这个|不要原来的|直接切换/.test(input);
}

function analyzeInput(input: string): InputAnalysis {
  const semantic = normalizeToSemanticClass(input);
  const domain = semanticClassToDomain(semantic.semanticClass);
  const level = classifyLevel(input);
  const goalKey = buildGoalKey(input, domain, level);
  return {
    domain,
    level,
    goalKey,
    resultText: toResultText(input),
    semanticClass: semantic.semanticClass,
  };
}

export function normalizeToSemanticClass(input: string): { semanticClass: SemanticClass | "unknown"; confidence: number; matchedKeyword: string | null } {
  const normalized = normalizeInput(input);
  const matched = SEMANTIC_PATTERNS.find((entry) => entry.pattern.test(normalized));
  return matched
    ? { semanticClass: matched.semanticClass, confidence: 0.94, matchedKeyword: matched.label }
    : { semanticClass: "unknown", confidence: 0, matchedKeyword: null };
}

function semanticClassToDomain(semanticClass: SemanticClass | "unknown"): ResultDomain {
  switch (semanticClass) {
    case "wealth":
    case "finance_debt":
      return "wealth_income";
    case "career":
      return "job_hunting";
    case "startup":
      return "startup_career";
    case "health":
      return "health_management";
    case "appearance":
      return "appearance";
    case "relationship":
    case "family":
    case "social":
      return "dating";
    case "discipline":
      return "discipline";
    case "life_direction":
    case "dream_achievement":
    case "spirituality":
      return "unknown";
    case "emotion":
      return "emotion_psychology";
    case "skill_learning":
    case "education_exam":
      return "learning_growth";
    case "lifestyle":
    case "environment":
      return "time_management";
    case "time":
      return "time_management";
    case "content":
      return "content_creation";
    case "unknown":
      return "unknown";
  }
}

function domainToSemanticClass(domain: ResultDomain): SemanticClass | "unknown" {
  switch (domain) {
    case "wealth_income":
      return "wealth";
    case "appearance":
      return "appearance";
    case "health_management":
      return "health";
    case "learning_growth":
      return "skill_learning";
    case "job_hunting":
      return "career";
    case "dating":
      return "relationship";
    case "emotion_psychology":
      return "emotion";
    case "discipline":
      return "discipline";
    case "time_management":
      return "time";
    case "content_creation":
      return "content";
    case "startup_career":
      return "startup";
    case "unknown":
      return "unknown";
  }
}

const SEMANTIC_PATTERNS: Array<{ semanticClass: SemanticClass; pattern: RegExp; label: string }> = [
  { semanticClass: "wealth", pattern: /赚钱|搞钱|收入|副业|月入|存钱|存款|存到|第一桶金|现金流|财务自由|多赚|有钱|很多钱|不缺钱|发财|暴富/, label: "财富类" },
  { semanticClass: "career", pattern: /找工作|换工作|求职|转行|OFFER|Offer|offer|面试|大厂|升职|跳槽|岗位|产品经理/, label: "职业类" },
  { semanticClass: "startup", pattern: /创业|做项目|自媒体|产品|用户|变现|开店|直播带货/, label: "创业类" },
  { semanticClass: "health", pattern: /减肥|健身|身体|睡眠|睡|精力|体能|体脂|运动|跑步|作息|体重/, label: "健康类" },
  { semanticClass: "appearance", pattern: /变美|颜值|穿搭|皮肤|气质|外貌|好看|形象|爆痘|上镜|瘦到/, label: "形象类" },
  { semanticClass: "relationship", pattern: /脱单|恋爱|结婚|关系|异性|亲密|约会|对象|喜欢的人/, label: "关系类" },
  { semanticClass: "discipline", pattern: /拖延|自律|执行|习惯|行动|坚持|早起|三件事|复盘/, label: "自律类" },
  { semanticClass: "life_direction", pattern: /迷茫|方向|人生|意义|选择|未来|长期目标/, label: "人生方向类" },
  { semanticClass: "emotion", pattern: /焦虑|压力|内耗|害怕|自卑|情绪|安全感|边界感/, label: "情绪类" },
  { semanticClass: "skill_learning", pattern: /学习|技能|提升|成长|进步|知识|编程|英语|读很多书/, label: "技能学习类" },
  { semanticClass: "lifestyle", pattern: /生活|状态|日常|规律|居住/, label: "生活类" },
  { semanticClass: "family", pattern: /家庭|婚姻|父母|伴侣|孩子/, label: "家庭类" },
  { semanticClass: "social", pattern: /社交|人际|朋友|表达|影响力|圈子/, label: "社交类" },
  { semanticClass: "time", pattern: /时间|效率|深度工作|刷手机|计划/, label: "时间类" },
  { semanticClass: "content", pattern: /内容|公众号|文章|小红书|涨粉|稳定输出|作品集/, label: "内容类" },
  { semanticClass: "education_exam", pattern: /考研|雅思|奖学金|CPA|成绩|考试|证书|考证/, label: "考试证书类" },
  { semanticClass: "finance_debt", pattern: /债务|负债|还清|支出|预算/, label: "债务财务类" },
  { semanticClass: "environment", pattern: /环境|房间|整理|搬家|空间/, label: "环境类" },
  { semanticClass: "spirituality", pattern: /灵性|信仰|精神|平静|冥想/, label: "灵性类" },
  { semanticClass: "dream_achievement", pattern: /梦想|成功|改变命运|出人头地|逆袭|变厉害|更好的自己|突破|认可/, label: "梦想成就类" },
];

function classifyLevel(input: string): InputLevel {
  if (/成功|改变命运|自由$|出人头地|逆袭|变厉害|更好的生活|不再迷茫|更好的自己|安全感|财务自由/.test(input)) {
    return "vision";
  }
  if (/创业|做自媒体|健身|学习编程|考证|学英语|开店|直播带货|每天跑步|读很多书/.test(input)) {
    return "means";
  }
  if (isStrongResult(input)) {
    return "result";
  }
  return "direction";
}

function isStrongResult(input: string): boolean {
  return (
    /\d|一|二|三|四|五|六|七|八|九|十|百|千|万|%|kg|KG/.test(input) ||
    /不爆痘|通勤穿搭|稳定约会|产品经理offer/.test(input)
  );
}

function toResultText(input: string): string {
  return input.replace(/^我想/, "");
}

function buildGoalKey(input: string, domain: ResultDomain, level: InputLevel): string {
  if (domain === "wealth_income" && /赚钱|搞钱|收入|副业|现金流|有钱|很多钱|不缺钱|发财|暴富/.test(input) && level !== "result") {
    return "wealth_income:increase_income";
  }
  if (domain === "appearance" && /变美|好看|形象|上镜|皮肤|穿搭/.test(input) && level !== "result") {
    return "appearance:improve_appearance";
  }
  if (level === "vision") {
    return `vision:${input.replace(/^我想/, "")}`;
  }
  if (level === "means") {
    return `means:${input.replace(/^我想/, "")}`;
  }
  return `${domain}:${input.replace(/^我想/, "")}`;
}

function shouldSwitchGoal(state: ClarificationState, analysis: InputAnalysis): boolean {
  if (!state.currentGoalKey) {
    return false;
  }
  if (state.currentDomain === "unknown" || state.currentGoalKey.startsWith("vision:") || state.currentGoalKey.startsWith("means:")) {
    return false;
  }
  if (analysis.domain !== "unknown" && state.currentDomain !== analysis.domain) {
    return true;
  }
  return analysis.goalKey !== state.currentGoalKey && !analysis.goalKey.startsWith(`${state.currentDomain}:increase_income`);
}

function switchOptions(): SwitchOption[] {
  return [
    { label: "A", action: "continue_current", text: "继续当前目标" },
    { label: "B", action: "switch_goal", text: "切换到新目标" },
    { label: "C", action: "create_new_goal", text: "保存当前并新建目标" },
  ];
}

function evaluateCase(
  regressionCase: RegressionCase,
  output: ClarificationOutput,
  state: ClarificationState,
  previousFingerprint: string | null,
): RegressionFailure | null {
  const expected = regressionCase.expect;
  const checks: Array<[boolean, string, string]> = [
    [!expected.type || output.type === expected.type, "wrong_output_type", `expected type ${expected.type}, got ${output.type}`],
    [!expected.domain || output.domain === expected.domain, "wrong_domain", `expected domain ${expected.domain}, got ${output.domain}`],
    [!expected.reason || ("reason" in output && output.reason === expected.reason), "wrong_reason", `expected reason ${expected.reason}`],
    [!expected.stage || output.stage === expected.stage, "wrong_stage", `expected stage ${expected.stage}, got ${output.stage}`],
    [
      !expected.pendingDomain || ("pendingDomain" in output && output.pendingDomain === expected.pendingDomain),
      "wrong_pending_domain",
      `expected pending domain ${expected.pendingDomain}`,
    ],
    [!expected.noSwitch || state.pendingSwitch === null, "unexpected_goal_switch", "expected no pending switch"],
    [
      !expected.resultContains ||
        (output.type === "result_confirmation" && output.confirmedResult.includes(expected.resultContains)),
      "wrong_result_text",
      `expected result to contain ${expected.resultContains}`,
    ],
    [
      !expected.notRepeatPrompt ||
        (output.type === "result_confirmation" && previousFingerprint !== output.promptFingerprint),
      "selection_did_not_advance",
      "expected prompt fingerprint to change after selection",
    ],
  ];

  if (expected.candidateDomain && "candidates" in output) {
    checks.push([
      output.candidates.every((candidate) => candidate.domain === expected.candidateDomain),
      "cross_domain_candidate",
      `expected every candidate in ${expected.candidateDomain}`,
    ]);
  }

  if (expected.forbidPatterns && "candidates" in output) {
    const forbidden = expected.forbidPatterns.find((pattern) =>
      output.candidates.some((candidate) => new RegExp(pattern).test(candidate.text)),
    );
    checks.push([!forbidden, "forbidden_candidate", `candidate contained forbidden pattern ${forbidden ?? ""}`]);
  }

  const failed = checks.find(([passed]) => !passed);
  if (!failed) {
    return null;
  }

  return {
    id: regressionCase.id,
    category: failed[1],
    message: failed[2],
    expected,
    actual: output,
  };
}
