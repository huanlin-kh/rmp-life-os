export type RMPAction = {
  action: string;
  timeLimit: "15min";
  successCriteria: string;
  fallback: string;
};

export function ActionEngine(step: string): RMPAction {
  return {
    action: step,
    timeLimit: "15min",
    successCriteria: "产生可验证结果",
    fallback: "拆解为更小动作",
  };
}
