/**
 * 模块契约 — 强制 JSON 输入 / 固定 schema 输出 / 禁止脑补。
 */

export type ModuleStatus = "ok" | "NEED_MORE_INPUT" | "NOT_IMPLEMENTED";

export type ModuleOkOutput<TData = Record<string, unknown>> = {
  status: "ok";
  module: string;
  patch: Record<string, unknown>;
  data: TData;
};

export type ModuleNeedMoreInput = {
  status: "NEED_MORE_INPUT";
  module: string;
  reason: string;
  missing: string[];
};

export type ModuleNotImplemented = {
  status: "NOT_IMPLEMENTED";
  module: string;
  reason: string;
};

export type ModuleOutput<TData = Record<string, unknown>> =
  | ModuleOkOutput<TData>
  | ModuleNeedMoreInput
  | ModuleNotImplemented;

export function ok<TData>(
  module: string,
  patch: Record<string, unknown>,
  data: TData
): ModuleOkOutput<TData> {
  return { status: "ok", module, patch, data };
}

export function needMoreInput(
  module: string,
  reason: string,
  missing: string[]
): ModuleNeedMoreInput {
  return { status: "NEED_MORE_INPUT", module, reason, missing };
}

export function notImplemented(module: string, reason: string): ModuleNotImplemented {
  return { status: "NOT_IMPLEMENTED", module, reason };
}

/** 校验模块输入是否为非空对象 */
export function assertJsonInput(
  input: unknown,
  requiredFields: string[]
): ModuleNeedMoreInput | null {
  if (input === null || typeof input !== "object" || Array.isArray(input)) {
    return needMoreInput("unknown", "输入必须是 JSON 对象", ["input"]);
  }
  const record = input as Record<string, unknown>;
  const missing = requiredFields.filter(
    (field) => record[field] === undefined || record[field] === null || record[field] === ""
  );
  if (missing.length > 0) {
    return needMoreInput("unknown", "缺少必填字段", missing);
  }
  return null;
}
