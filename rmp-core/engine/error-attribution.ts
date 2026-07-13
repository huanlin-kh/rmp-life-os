import type { RMPError } from "../core/rmp-types";

export function ErrorAttribution(error: RMPError): string {
  if (error.type === "cross_domain") {
    return "Domain Lock missing";
  }
  if (error.type === "premature_convergence") {
    return "Result threshold too low";
  }
  if (error.type === "loop") {
    return "State not advancing";
  }
  return "Unknown RMP error";
}
