const VERIFICATION_BY_RESULT: Record<string, string> = {
  获得副业收入: "30天副业收入 ≥ 1000元",
  增加月收入: "30天月收入增加 ≥ 1000元",
  获得第一桶金: "30天累计收入 ≥ 1万元",
  获得稳定现金流: "30天形成 ≥ 1个可重复收入来源",
  获得Offer: "30天获得 ≥ 1次面试 + 1次Offer",
  获得面试机会: "30天获得 ≥ 3次有效面试机会",
  完成转行: "30天完成转行路径验证 + 1次目标岗位面试",
  获得第一位用户: "30天获得 ≥ 1位真实用户",
  获得第一位付费用户: "30天获得 ≥ 1位付费用户",
  获得100用户: "30天获得 ≥ 100位注册或体验用户",
  减重5kg: "30天减重 ≥ 1kg",
  减重10kg: "30天减重 ≥ 2kg",
  形成运动习惯: "30天完成 ≥ 20次运动记录",
};

export function VerificationEngine(result: string): string {
  return VERIFICATION_BY_RESULT[result] ?? `30天内完成「${result}」的可验证指标`;
}
