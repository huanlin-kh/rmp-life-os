import type { BlueprintStage } from "../../core/rmp-types";

export type Blueprint = {
  verificationGoal: string;
  stages: BlueprintStage[];
};

export function BlueprintEngine(goal: string): Blueprint {
  return {
    verificationGoal: goal,
    stages: [
      {
        name: "方向验证",
        gates: ["明确目标用户"],
        steps: ["访谈3个用户"],
      },
      {
        name: "需求验证",
        gates: ["获得体验用户"],
        steps: ["发送10个邀约"],
      },
      {
        name: "付费验证",
        gates: ["获得第一位付费用户"],
        steps: ["进行报价测试"],
      },
      {
        name: "结果验证",
        gates: ["完成目标指标"],
        steps: ["扩展执行"],
      },
    ],
  };
}
