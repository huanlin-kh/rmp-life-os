import { describe, expect, it } from "vitest";
import { VerificationEngine } from "../modules/verification-engine";

describe("VerificationEngine", () => {
  it("maps stable results to measurable verification goals", () => {
    expect(VerificationEngine("获得副业收入")).toBe("30天副业收入 ≥ 1000元");
    expect(VerificationEngine("获得第一桶金")).toBe("30天累计收入 ≥ 1万元");
    expect(VerificationEngine("减重10kg")).toBe("30天减重 ≥ 2kg");
    expect(VerificationEngine("获得Offer")).toBe("30天获得 ≥ 1次面试 + 1次Offer");
  });
});
