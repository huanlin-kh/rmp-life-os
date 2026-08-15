import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const read = (path: string) => readFileSync(path, "utf8");

describe("MVP-T07 Application entry audit", () => {
  test("records intent and accepted/rejected command outcomes through the injected runtime", () => {
    const handler = read("mylifeos/mylifeos/Application/Planning/PlanningEntryHandler.swift");
    const coordinator = read("mylifeos/mylifeos/Application/Planning/RuntimeCoordination/PlanningRuntimeCoordinator.swift");
    const session = read("mylifeos/mylifeos/Application/Planning/PlanningApplicationSession.swift");
    expect(handler).toContain("GovernanceAuditRecording");
    expect(handler).toContain(".intentReceived");
    expect(handler).toContain(".commandRejected");
    expect(coordinator).toContain(".commandAccepted");
    expect(coordinator).toContain(".commandRejected");
    expect(session).toContain("governanceAudit");
  });

  test("records explicit Human Decision evidence before governed dispatch", () => {
    const bridge = read("mylifeos/mylifeos/Application/Planning/PlanningExistingFlowBridge.swift");
    expect(bridge).toContain("GovernanceAuditRecording");
    expect(bridge).toContain(".humanDecision");
    expect(bridge).toContain("actorType: .human");
    expect(bridge).toContain("await recordGovernanceEvent(for: command)");
    expect(bridge).not.toContain("try? await governanceAudit.record");
  });
});

describe("MVP-T13 audit failure presentation", () => {
  test("keeps protected audit failure fail-closed and safely mapped", () => {
    const handler = read("mylifeos/mylifeos/Application/Intent/ApplicationIntentHandler.swift");
    const mapper = read("mylifeos/mylifeos/Application/Intent/ApplicationSafeErrorMapper.swift");
    expect(handler).toContain(".auditUnavailable");
    expect(mapper).toContain("application.error.audit_unavailable");
    expect(mapper).not.toContain("localizedDescription");
  });
});

describe("MVP-T12 unified Application entry audit", () => {
  test("fails closed when Intent audit recording is unavailable", () => {
    const handler = read("mylifeos/mylifeos/Application/Intent/ApplicationIntentHandler.swift");
    const app = read("mylifeos/mylifeos/mylifeosApp.swift");
    expect(handler).toContain("return .failure(.auditUnavailable)");
    expect(handler).not.toContain("try? await audit(intent, .accepted)");
    expect(app).toContain(".environment(\\.applicationIntent, applicationCompositionRoot.intentRouter)");
    expect(app).not.toContain(".environment(\\.applicationAI");
  });
});

describe("MVP-T14 audited production-flow entry", () => {
  test("routes production mutations through the existing audited Intent session", () => {
    const router = read("mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift");
    expect(router).toContain("mutateProductionPreferences");
    expect(router).toContain("await session.dispatch(");
    expect(router).not.toContain("try? await session.dispatch");
  });
});
