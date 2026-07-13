import type { ResultCategory } from "../types";

export const CATEGORY_LIBRARY = [
  { id: "income", domainId: "wealth_income", title: "收入增长", description: "以收入或现金流变化验证财富结果" },
  { id: "career_opportunity", domainId: "career_job", title: "职业机会", description: "以真实职业机会验证职业结果" },
  { id: "business_validation", domainId: "startup_business", title: "业务验证", description: "以用户、付费或上线验证业务结果" },
  { id: "body_management", domainId: "health_weight", title: "身体管理", description: "以体重、习惯或饮食验证健康结果" },
  { id: "image_upgrade", domainId: "appearance", title: "形象升级", description: "以皮肤、体态或穿搭验证外形结果" },
  { id: "intimate_relationship", domainId: "relationship", title: "亲密关系推进", description: "以约会、关系状态或沟通验证亲密关系结果" },
  { id: "execution_habit", domainId: "execution", title: "执行习惯", description: "以连续完成和专注时长验证执行结果" },
  { id: "direction_clarity", domainId: "life_direction", title: "方向清晰度", description: "以可选择、可投入的主线验证方向结果" },
  { id: "credential", domainId: "exam_certificate", title: "考试证书", description: "以分数、通过状态或证书验证考试结果" },
  { id: "family_relationship", domainId: "family_harmony", title: "家庭关系改善", description: "以冲突频率和沟通质量验证家庭结果" },
  { id: "emotional_stability", domainId: "emotion_state", title: "情绪稳定", description: "以情绪频率、强度和恢复能力验证情绪结果" },
] as const satisfies ResultCategory[];

