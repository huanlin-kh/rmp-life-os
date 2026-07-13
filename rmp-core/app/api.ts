import { runKernelPipeline, type KernelPipelineResult } from "../../src/core/kernel";

export function runRMP(input: string): KernelPipelineResult {
  return runKernelPipeline({
    rawInput: input,
    confirmResult: true,
  });
}
