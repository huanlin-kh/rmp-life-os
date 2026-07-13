import type { VerificationTemplate } from "../types";

export const VERIFICATION_TEMPLATE_LIBRARY = [
  { id: "vt_income", title: "收入验证", defaultGoal: "30天内获得第一笔副业收入或累计≥1000元", variables: ["周期", "金额", "收入来源"] },
  { id: "vt_career_opportunity", title: "职业机会验证", defaultGoal: "在限定周期内获得可追踪的面试、录用或岗位机会", variables: ["周期", "机会数量", "目标岗位"] },
  { id: "vt_business_validation", title: "业务验证", defaultGoal: "在限定周期内获得真实用户、付费或上线证据", variables: ["周期", "用户数", "付费数"] },
  { id: "vt_body_management", title: "身体管理验证", defaultGoal: "在限定周期内记录体重、运动或饮食的稳定变化", variables: ["周期", "指标", "频率"] },
  { id: "vt_image_upgrade", title: "形象升级验证", defaultGoal: "在限定周期内完成可对比的形象改善证据", variables: ["周期", "改善项", "对比证据"] },
  { id: "vt_intimate_relationship", title: "亲密关系验证", defaultGoal: "在限定周期内完成真实互动、约会或关系确认", variables: ["周期", "互动次数", "关系状态"] },
  { id: "vt_execution_habit", title: "执行习惯验证", defaultGoal: "在限定周期内连续完成关键行动并留下完成记录", variables: ["周期", "连续天数", "关键行动"] },
  { id: "vt_direction_clarity", title: "方向清晰验证", defaultGoal: "在限定周期内形成一个可投入、可舍弃、可解释的方向选择", variables: ["周期", "方向", "选择证据"] },
  { id: "vt_credential", title: "考试证书验证", defaultGoal: "90天内通过目标考试并获得证书或通过证明", variables: ["周期", "考试名称", "达标条件"] },
  { id: "vt_family_relationship", title: "家庭关系验证", defaultGoal: "14天内完成3次低冲突沟通，并记录一次正向反馈", variables: ["周期", "沟通次数", "冲突频率"] },
  { id: "vt_emotional_stability", title: "情绪稳定验证", defaultGoal: "在限定周期内降低情绪波动强度或提升恢复速度", variables: ["周期", "情绪指标", "恢复方式"] },
] as const satisfies VerificationTemplate[];
