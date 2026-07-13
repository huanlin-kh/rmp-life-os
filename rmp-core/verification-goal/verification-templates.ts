/**
 * 验证目标本地模板 — 与 Swift VerificationGoalAIService.localResult 对齐（确定性层）
 * 禁止 AI 脑补；未知 resultId 走 corpus 规则。
 */

export type VerificationTierSet = {
  conservative: string;
  standard: string;
  aggressive: string;
  goalType: string;
  whyReasons: string[];
};

export const VERIFICATION_BY_RESULT_ID: Record<string, VerificationTierSet> = {
  "wealth.side_income": {
    conservative: "30天内获得1笔副业收入并可核对",
    standard: "30天内获得 >= 1000元副业收入并可核对",
    aggressive: "90天内副业月收入达到5000元且连续2个月稳定",
    goalType: "付费验证",
    whyReasons: ["用真实交易验证副业方向", "金额可核对", "能判断主线是否值得继续投入"],
  },
  "wealth.monthly_raise": {
    conservative: "30天内月收入较基线提升1000元并可核对",
    standard: "90天内月收入提升3000元并可核对",
    aggressive: "90天内月收入提升5000元且连续3个月维持",
    goalType: "付费验证",
    whyReasons: ["用工资/收入变化验证", "可核对流水或合同", "验证的是结果不是加班时长"],
  },
  "wealth.first_pot": {
    conservative: "60天内存款增加5000元并可核对",
    standard: "90天内存款达到1万元并可核对",
    aggressive: "180天内存款达到3万元并可核对",
    goalType: "付费验证",
    whyReasons: ["用资产变化验证方向", "余额可核对", "验证积累结果而非记账行为"],
  },
  "wealth.stable_cashflow": {
    conservative: "30天内建立可追踪的月度现金流记录并出现正向净流入",
    standard: "90天内连续3个月维持稳定正现金流",
    aggressive: "180天内现金流覆盖基本生活费且可预测",
    goalType: "付费验证",
    whyReasons: ["现金流可核对", "验证稳定性而非单次收入", "判断能否持续投入"],
  },
  "job.offer": {
    conservative: "60天内获得2个有效面试机会",
    standard: "90天内获得目标岗位Offer",
    aggressive: "90天内获得Offer且薪资达到预期上限",
    goalType: "结果验证",
    whyReasons: ["Offer可核对", "验证求职结果而非投递数量", "判断职业路径是否有效"],
  },
  "job.interview": {
    conservative: "30天内获得1个面试邀请",
    standard: "60天内获得3个有效面试机会",
    aggressive: "90天内完成5次面试且进入终面至少1次",
    goalType: "结果验证",
    whyReasons: ["面试机会可核对", "验证市场反馈", "判断简历与定位是否有效"],
  },
  "job.career_switch": {
    conservative: "完成1次新领域可展示作品或项目",
    standard: "90天内获得新领域实习/试用机会",
    aggressive: "90天内完成转行并获得正式Offer",
    goalType: "结果验证",
    whyReasons: ["转行结果可观察", "验证新路径可行性", "避免只学不验"],
  },
  "startup.first_paid_user": {
    conservative: "30天内完成10次付费意向访谈",
    standard: "90天内获得1位真实付费用户",
    aggressive: "90天内获得3位付费用户且1位复购",
    goalType: "付费验证",
    whyReasons: ["付费行为可核对", "验证愿意付钱而非愿意试用", "判断产品方向"],
  },
  "startup.hundred_users": {
    conservative: "30天内获得10位真实注册用户",
    standard: "90天内获得100位真实用户",
    aggressive: "90天内100位用户中至少5位活跃留存",
    goalType: "用户验证",
    whyReasons: ["用户数可核对", "验证需求是否真实", "区分虚荣指标与有效用户"],
  },
  "startup.first_product": {
    conservative: "30天内交付可演示的最小可用版本",
    standard: "60天内上线第一个可对外使用的产品",
    aggressive: "90天内产品获得10位真实用户体验反馈",
    goalType: "用户验证",
    whyReasons: ["可演示产物可核对", "验证能交付而非只写文档", "用户反馈可收集"],
  },
  "health.lose_5kg": {
    conservative: "30天内减重2kg并可测量核对",
    standard: "90天内减重5kg并可测量核对",
    aggressive: "90天内减重5kg且体脂下降2%",
    goalType: "结果验证",
    whyReasons: ["体重可测量", "验证身体变化而非运动时长", "指标可复测"],
  },
  "health.lose_10kg": {
    conservative: "60天内减重5kg并可测量核对",
    standard: "180天内减重10kg并可测量核对",
    aggressive: "180天内减重10kg且体脂达标",
    goalType: "结果验证",
    whyReasons: ["体重可测量", "验证阶段性目标", "避免只看打卡"],
  },
  "health.exercise_habit": {
    conservative: "连续7天完成计划运动并可记录核对",
    standard: "连续30天完成计划运动且无中断记录",
    aggressive: "连续30天运动且体能指标有可观察改善",
    goalType: "结果验证",
    whyReasons: ["连续记录可核对", "验证习惯形成", "体能变化可观察"],
  },
  "appearance.body_fat": {
    conservative: "30天内体脂下降1%或可观察围度变化",
    standard: "90天内体脂下降3%或达到目标体脂",
    aggressive: "90天内体脂达标且体态照片可对比",
    goalType: "结果验证",
    whyReasons: ["体脂/围度可测量", "验证外形变化", "可拍照对比"],
  },
  "appearance.skin": {
    conservative: "14天内皮肤状态稳定不恶化并可记录",
    standard: "30天内皮肤状态明显改善并可对比记录",
    aggressive: "60天内皮肤问题复发次数下降50%",
    goalType: "结果验证",
    whyReasons: ["皮肤状态可观察记录", "验证护理方案有效", "避免只看产品用量"],
  },
  "appearance.overall_score": {
    conservative: "完成1组形象前后对比记录",
    standard: "30天内形象自评与第三方评价同步提升",
    aggressive: "60天内形象评分提升2分（10分制）",
    goalType: "结果验证",
    whyReasons: ["评分可记录", "验证整体形象改善", "可有第三方反馈"],
  },
  "relationship.single": {
    conservative: "30天内认识3位新的潜在约会对象",
    standard: "90天内完成3次有效约会并出现进展信号",
    aggressive: "90天内进入互有好感的稳定约会关系",
    goalType: "关系验证",
    whyReasons: ["约会次数可核对", "验证社交策略有效", "关系进展可观察"],
  },
  "relationship.stable": {
    conservative: "连续2周出现可观察的关系改善信号",
    standard: "90天内建立稳定恋爱关系（双方确认）",
    aggressive: "90天内关系满意度自评提升30%",
    goalType: "关系验证",
    whyReasons: ["关系状态可观察", "验证相处模式改善", "有双方确认信号"],
  },
  "discipline.execute_30d": {
    conservative: "连续7天完成计划关键行动无中断",
    standard: "连续30天完成计划关键行动无中断",
    aggressive: "连续30天无中断且关键指标达到预设标准",
    goalType: "结果验证",
    whyReasons: ["连续记录可核对", "验证执行力结果", "避免只看打卡形式"],
  },
  "life.direction": {
    conservative: "列出3个可验证的方向候选并完成1次小实验",
    standard: "90天内选定1个方向并完成最小验证实验",
    aggressive: "90天内方向验证实验获得2条一致正向反馈",
    goalType: "用户验证",
    whyReasons: ["方向选择可记录", "用小实验验证而非空想", "反馈可核对"],
  },
};

export function corpusTiers(corpus: string): VerificationTierSet {
  const text = corpus.toLowerCase();
  if (text.includes("offer") || text.includes("面试") || text.includes("求职")) {
    return VERIFICATION_BY_RESULT_ID["job.offer"];
  }
  if (text.includes("用户") || text.includes("mvp") || text.includes("产品")) {
    return VERIFICATION_BY_RESULT_ID["startup.first_paid_user"];
  }
  if (text.includes("减") || text.includes("健身") || text.includes("健康")) {
    return VERIFICATION_BY_RESULT_ID["health.lose_5kg"];
  }
  if (text.includes("恋爱") || text.includes("脱单") || text.includes("关系")) {
    return VERIFICATION_BY_RESULT_ID["relationship.single"];
  }
  if (text.includes("收入") || text.includes("副业") || text.includes("赚钱")) {
    return VERIFICATION_BY_RESULT_ID["wealth.side_income"];
  }
  return {
    conservative: "完成1次可展示的最小验证成果",
    standard: "收集3条来自目标对象的真实反馈",
    aggressive: "收集5条真实反馈且2条指向同一改进方向",
    goalType: "用户验证",
    whyReasons: [
      "验证主线有效性而非任务清单",
      "有外部信号可判断继续或调整",
      "90天内可落地",
    ],
  };
}
