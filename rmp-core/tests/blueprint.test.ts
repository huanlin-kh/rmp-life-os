import { describe, expect, it } from "vitest";
import { BlueprintEngine } from "../modules/blueprint-engine";

describe("BlueprintEngine", () => {
  it("generates the four evidence stages for a verification goal", () => {
    expect(BlueprintEngine("30天副业收入 ≥ 1000元").stages).toEqual([
      { name: "方向验证", gates: ["明确目标用户"], steps: ["访谈3个用户"] },
      { name: "需求验证", gates: ["获得体验用户"], steps: ["发送10个邀约"] },
      { name: "付费验证", gates: ["获得第一位付费用户"], steps: ["进行报价测试"] },
      { name: "结果验证", gates: ["完成目标指标"], steps: ["扩展执行"] },
    ]);
  });
});
