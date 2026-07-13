import { describe, expect, it } from "vitest";
import { ResultEngine } from "../modules/result-engine";

describe("ResultEngine", () => {
  it("returns the stable result candidates for a domain", () => {
    expect(ResultEngine("wealth")).toEqual([
      "获得副业收入",
      "增加月收入",
      "获得第一桶金",
      "获得稳定现金流",
    ]);
  });

  it("does not invent results for unknown or vision domains", () => {
    expect(ResultEngine("unknown")).toEqual([]);
    expect(ResultEngine("vision")).toEqual([]);
  });
});
