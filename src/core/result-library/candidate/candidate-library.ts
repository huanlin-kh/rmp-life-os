import type { RawResultCandidate } from "../types";

export const CANDIDATE_LIBRARY = [
  { id: "wealth_001", title: "获得副业收入", domainId: "wealth_income", categoryId: "income", description: "通过主业之外的方式获得第一份收入", verificationTemplateId: "vt_income" },
  { id: "wealth_002", title: "增加月收入", domainId: "wealth_income", categoryId: "income", description: "让每月收入比当前更高", verificationTemplateId: "vt_income" },
  { id: "wealth_003", title: "获得第一桶金", domainId: "wealth_income", categoryId: "income", description: "完成一笔有代表性的财富积累", verificationTemplateId: "vt_income" },
  { id: "wealth_004", title: "获得稳定现金流", domainId: "wealth_income", categoryId: "income", description: "形成持续、可重复的收入来源", verificationTemplateId: "vt_income" },

  { id: "career_001", title: "获得面试机会", domainId: "career_job", categoryId: "career_opportunity", description: "获得真实公司或岗位的面试机会", verificationTemplateId: "vt_career_opportunity" },
  { id: "career_002", title: "获得Offer", domainId: "career_job", categoryId: "career_opportunity", description: "拿到正式录用机会", verificationTemplateId: "vt_career_opportunity" },
  { id: "career_003", title: "完成转行", domainId: "career_job", categoryId: "career_opportunity", description: "从当前方向切换到新职业路径", verificationTemplateId: "vt_career_opportunity" },
  { id: "career_004", title: "进入理想公司", domainId: "career_job", categoryId: "career_opportunity", description: "进入自己认可的公司或平台", verificationTemplateId: "vt_career_opportunity" },

  { id: "startup_001", title: "获得第一位用户", domainId: "startup_business", categoryId: "business_validation", description: "有人真实开始使用你的产品或服务", verificationTemplateId: "vt_business_validation" },
  { id: "startup_002", title: "获得第一位付费用户", domainId: "startup_business", categoryId: "business_validation", description: "有人愿意为你的产品或服务付费", verificationTemplateId: "vt_business_validation" },
  { id: "startup_003", title: "获得100位用户", domainId: "startup_business", categoryId: "business_validation", description: "产品或服务获得第一批规模化用户", verificationTemplateId: "vt_business_validation" },
  { id: "startup_004", title: "完成产品上线", domainId: "startup_business", categoryId: "business_validation", description: "把产品发布到真实用户可以使用的环境", verificationTemplateId: "vt_business_validation" },

  { id: "health_001", title: "减重5kg", domainId: "health_weight", categoryId: "body_management", description: "完成一个可感知的阶段性减重目标", verificationTemplateId: "vt_body_management" },
  { id: "health_002", title: "减重10kg", domainId: "health_weight", categoryId: "body_management", description: "完成较明显的体重下降目标", verificationTemplateId: "vt_body_management" },
  { id: "health_003", title: "形成运动习惯", domainId: "health_weight", categoryId: "body_management", description: "连续稳定执行运动计划", verificationTemplateId: "vt_body_management" },
  { id: "health_004", title: "改善饮食习惯", domainId: "health_weight", categoryId: "body_management", description: "建立更稳定、更健康的饮食节奏", verificationTemplateId: "vt_body_management" },

  { id: "appearance_001", title: "改善皮肤状态", domainId: "appearance", categoryId: "image_upgrade", description: "让皮肤状态比现在更稳定、更清爽", verificationTemplateId: "vt_image_upgrade" },
  { id: "appearance_002", title: "减脂塑形", domainId: "appearance", categoryId: "image_upgrade", description: "通过减脂和体态变化提升整体外形", verificationTemplateId: "vt_image_upgrade" },
  { id: "appearance_003", title: "提升穿搭水平", domainId: "appearance", categoryId: "image_upgrade", description: "形成更适合自己的穿搭风格", verificationTemplateId: "vt_image_upgrade" },
  { id: "appearance_004", title: "改善整体形象", domainId: "appearance", categoryId: "image_upgrade", description: "从发型、穿搭、体态等方面整体提升", verificationTemplateId: "vt_image_upgrade" },

  { id: "relationship_001", title: "脱单", domainId: "relationship", categoryId: "intimate_relationship", description: "从单身状态进入真实恋爱机会", verificationTemplateId: "vt_intimate_relationship" },
  { id: "relationship_002", title: "建立稳定恋爱关系", domainId: "relationship", categoryId: "intimate_relationship", description: "建立持续、稳定、明确的亲密关系", verificationTemplateId: "vt_intimate_relationship" },
  { id: "relationship_003", title: "完成第一次约会", domainId: "relationship", categoryId: "intimate_relationship", description: "完成一次真实线下或明确约会互动", verificationTemplateId: "vt_intimate_relationship" },
  { id: "relationship_004", title: "提升恋爱沟通能力", domainId: "relationship", categoryId: "intimate_relationship", description: "改善聊天、表达、推进关系的能力", verificationTemplateId: "vt_intimate_relationship" },

  { id: "execution_001", title: "连续执行计划7天", domainId: "execution", categoryId: "execution_habit", description: "连续7天完成每天的关键行动", verificationTemplateId: "vt_execution_habit" },
  { id: "execution_002", title: "连续执行计划30天", domainId: "execution", categoryId: "execution_habit", description: "连续30天稳定完成关键行动", verificationTemplateId: "vt_execution_habit" },
  { id: "execution_003", title: "减少拖延", domainId: "execution", categoryId: "execution_habit", description: "明显减少想做但迟迟不开始的情况", verificationTemplateId: "vt_execution_habit" },
  { id: "execution_004", title: "提升专注时长", domainId: "execution", categoryId: "execution_habit", description: "每天稳定完成更长时间的专注行动", verificationTemplateId: "vt_execution_habit" },

  { id: "life_001", title: "找到人生方向", domainId: "life_direction", categoryId: "direction_clarity", description: "明确自己下一阶段最值得投入的方向", verificationTemplateId: "vt_direction_clarity" },
  { id: "life_002", title: "明确长期目标", domainId: "life_direction", categoryId: "direction_clarity", description: "明确未来1-3年真正想达成的目标", verificationTemplateId: "vt_direction_clarity" },
  { id: "life_003", title: "做出关键选择", domainId: "life_direction", categoryId: "direction_clarity", description: "在多个选择中确定当前最重要的一条路", verificationTemplateId: "vt_direction_clarity" },
  { id: "life_004", title: "建立人生主线", domainId: "life_direction", categoryId: "direction_clarity", description: "形成一条长期持续投入的人生主线", verificationTemplateId: "vt_direction_clarity" },

  { id: "exam_001", title: "通过考试", domainId: "exam_certificate", categoryId: "credential", description: "通过当前目标考试", verificationTemplateId: "vt_credential" },
  { id: "exam_002", title: "获得证书", domainId: "exam_certificate", categoryId: "credential", description: "拿到目标证书或资格证明", verificationTemplateId: "vt_credential" },
  { id: "exam_003", title: "达到分数要求", domainId: "exam_certificate", categoryId: "credential", description: "达到考试或资格认定所需分数", verificationTemplateId: "vt_credential" },
  { id: "exam_004", title: "满足职业资格", domainId: "exam_certificate", categoryId: "credential", description: "通过考试或证书满足职业准入要求", verificationTemplateId: "vt_credential" },

  { id: "family_001", title: "改善家庭沟通", domainId: "family_harmony", categoryId: "family_relationship", description: "减少误解和争吵，让沟通更顺畅", verificationTemplateId: "vt_family_relationship" },
  { id: "family_002", title: "减少家庭冲突", domainId: "family_harmony", categoryId: "family_relationship", description: "降低家庭矛盾爆发频率", verificationTemplateId: "vt_family_relationship" },
  { id: "family_003", title: "改善亲子关系", domainId: "family_harmony", categoryId: "family_relationship", description: "改善与父母或子女之间的关系", verificationTemplateId: "vt_family_relationship" },
  { id: "family_004", title: "建立家庭和睦状态", domainId: "family_harmony", categoryId: "family_relationship", description: "让家庭整体关系更稳定、更和谐", verificationTemplateId: "vt_family_relationship" },

  { id: "emotion_001", title: "缓解焦虑", domainId: "emotion_state", categoryId: "emotional_stability", description: "降低焦虑强度，让状态更稳定", verificationTemplateId: "vt_emotional_stability" },
  { id: "emotion_002", title: "减少内耗", domainId: "emotion_state", categoryId: "emotional_stability", description: "减少反复纠结和消耗自己的状态", verificationTemplateId: "vt_emotional_stability" },
  { id: "emotion_003", title: "恢复情绪稳定", domainId: "emotion_state", categoryId: "emotional_stability", description: "让情绪从崩溃、波动回到可控状态", verificationTemplateId: "vt_emotional_stability" },
  { id: "emotion_004", title: "提升安全感", domainId: "emotion_state", categoryId: "emotional_stability", description: "减少不安和恐惧，增强内在稳定感", verificationTemplateId: "vt_emotional_stability" },
] as const satisfies RawResultCandidate[];
