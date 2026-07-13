import type { ResultDomain } from "../types";

export const DOMAIN_LIBRARY = [
  { id: "wealth_income", title: "财富收入", description: "收入、现金流、副业与财富积累结果" },
  { id: "career_job", title: "职业求职", description: "求职、转行、Offer 与职业平台结果" },
  { id: "startup_business", title: "创业业务", description: "用户、付费、上线与业务验证结果" },
  { id: "health_weight", title: "健康体重", description: "体重、运动、饮食与身体状态结果" },
  { id: "appearance", title: "外形形象", description: "皮肤、穿搭、体态与整体形象结果" },
  { id: "relationship", title: "亲密关系", description: "脱单、约会、恋爱与沟通结果" },
  { id: "execution", title: "执行自律", description: "连续执行、拖延改善与专注结果" },
  { id: "life_direction", title: "人生方向", description: "方向、长期目标、关键选择与人生主线结果" },
  { id: "exam_certificate", title: "考试证书", description: "考试、分数、证书与资格结果" },
  { id: "family_harmony", title: "家庭关系", description: "家庭沟通、冲突、亲子与和睦结果" },
  { id: "emotion_state", title: "情绪状态", description: "焦虑、内耗、情绪稳定与安全感结果" },
] as const satisfies ResultDomain[];

