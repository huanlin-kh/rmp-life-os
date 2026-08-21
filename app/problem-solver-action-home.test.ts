import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import sharp from "sharp";

const viewPath = "mylifeos/mylifeos/Views/ProblemSolverActionHomePage.swift";
const assetPath =
  "mylifeos/mylifeos/Assets.xcassets/b6be.imageset/b6be075489c28c3ba139ed4415d790d1.png";
const referencePath =
  "/Users/macmini/Library/Containers/com.tencent.qq/Data/Library/Application Support/QQ/nt_qq_dfc8d5c48355d8f5cba9b1e82745f6d4/nt_data/Pic/2026-08/Ori/7ffb9b3a987ea99f09408440f10c500f.png";
const actionLayoutPath = "mylifeos/mylifeos/Views/ActionPageLayout.swift";
const homeViewPath = "mylifeos/mylifeos/Views/HomeView.swift";
const insightLayoutPath = "mylifeos/mylifeos/Views/InsightPageLayout.swift";
const contentViewPath = "mylifeos/mylifeos/ContentView.swift";
const gameContainerPath = "mylifeos/mylifeos/Views/GamePageContainer.swift";
const expeditionHomePath = "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift";
const archiveViewPath =
  "mylifeos/mylifeos/Views/ProblemArchiveWorkspacePage.swift";
const archiveModelPath =
  "mylifeos/mylifeos/Models/ProblemArchiveWorkspace.swift";

describe("problem solver action home", () => {
  it("provides the dedicated SwiftUI landing page", () => {
    expect(existsSync(viewPath)).toBe(true);
  });

  it("uses the supplied clean background and real controls", () => {
    const source = existsSync(viewPath) ? readFileSync(viewPath, "utf8") : "";

    expect(source).toContain('Image("b6be")');
    expect(source).toContain(".scaledToFill()");
    expect(source).toContain('Text("把这件事交给我")');
    expect(source).toContain('Text("说出你的困扰，我们一起找到解决办法~")');
    expect(source).toContain('Text("安全保密 · 仅你可见")');
    expect(source).toContain("ScrollView(.horizontal, showsIndicators: false)");
    expect(source).toContain("TextField(");
    expect(source).toContain("ActionHomeSurfaceSwitcher");
    expect(source).not.toMatch(/AIService|Repository|SwiftData|UserDefaults|@AppStorage/);
  });

  it("styles the selected surface in white with a sparkle and removes the archive placeholder", () => {
    const source = readFileSync(viewPath, "utf8");

    expect(source).toContain("let isSelected = surface == target");
    expect(source).toContain("if isSelected");
    expect(source).toContain('Text("✨")');
    expect(source).toContain("Color.white.opacity(isSelected ? 1 : 0.65)");
    expect(source).not.toContain('Image(systemName: "clock.arrow.circlepath")');
    expect(source).not.toContain('accessibilityLabel("问题档案，暂未开放")');
    expect(source).not.toContain("colors: [.white.opacity(0.16), .white.opacity(0)]");
  });

  it("mounts a native single-page problem archive without raster destinations", () => {
    const source = readFileSync(viewPath, "utf8");
    const archive = existsSync(archiveViewPath)
      ? readFileSync(archiveViewPath, "utf8")
      : "";
    const model = readFileSync(
      "mylifeos/mylifeos/Models/ProblemSolverActionHomeState.swift",
      "utf8",
    );

    expect(model).toContain("case problemArchive");
    expect(source).toContain("ProblemArchiveWorkspacePage {");
    expect(source).toContain('Text("问题档案")');
    expect(source).toContain('.accessibilityLabel("打开问题档案")');
    expect(source).not.toContain("ProblemArchiveDestination");
    expect(source).not.toContain("ProblemArchiveReplicaPage");
    expect(source).not.toContain("archiveHomeHotspots");
    expect(source).not.toContain("replicaHotspot");
    expect(archive).toContain("struct ProblemArchiveWorkspacePage: View");
  });

  it("routes every visible workbench mutation through the application intent boundary", () => {
    const archive = existsSync(archiveViewPath)
      ? readFileSync(archiveViewPath, "utf8")
      : "";
    const model = readFileSync(archiveModelPath, "utf8");

    expect(archive).not.toContain("@EnvironmentObject private var store: ProblemArchiveWorkspaceStore");
    expect(archive).toContain("@Environment(\\.applicationIntent) private var applicationIntent");
    expect(archive).toContain("applicationIntent.problemArchiveViewState");
    expect(archive).toContain("applicationIntent.deleteProblemArchiveModule(");
    expect(archive).not.toMatch(
      /store\.(?:toggleGroup|selectWorkspace|selectLayout|createModule|updateModule|duplicateModule|deleteModule|moveModule|moveModules)\s*\(/,
    );
    expect(archive).not.toContain("UserDefaultsProblemArchiveRepository(");
    expect(archive).not.toContain("ProblemArchiveWorkspaceStore(repository:");
    expect(model).toContain("protocol ProblemArchiveRepository");
    expect(model).toContain("repository.save(next)");
  });

  it("keeps group headers scoped to expansion without changing the selected workspace", () => {
    const archive = readFileSync(archiveViewPath, "utf8");
    const groupStart = archive.indexOf(
      "private func sidebarGroup(_ group: ProblemArchiveSidebarGroup)",
    );
    const groupEnd = archive.indexOf(
      "private func sidebarWorkspaceButton",
      groupStart,
    );
    const groupSource = archive.slice(groupStart, groupEnd);

    expect(groupSource).toContain("applicationIntent.toggleProblemArchiveGroup(group.id)");
    expect(groupSource).not.toContain(
      "applicationIntent.selectProblemArchiveWorkspace(group.landingWorkspaceID)",
    );
  });

  it("supports native drag ordering in every grid layout", () => {
    const archive = readFileSync(archiveViewPath, "utf8");
    const model = readFileSync(archiveModelPath, "utf8");

    expect(archive).toContain(".draggable(module.id.uuidString)");
    expect(archive).toContain(".dropDestination(for: String.self)");
    expect(archive).toContain("applicationIntent.moveProblemArchiveModule(id: id, before: targetID)");
    expect(archive).toContain("applicationIntent.moveProblemArchiveModule(id: id, after: targetID)");
    expect(archive).toContain("location.y >= 44");
    expect(model).toContain("func moveModule(id: UUID, before targetID: UUID)");
    expect(model).toContain("func moveModule(id: UUID, after targetID: UUID)");
  });

  it("keeps the module menu outside the card edit button", () => {
    const archive = readFileSync(archiveViewPath, "utf8");
    const cardStart = archive.indexOf(
      "private func moduleCard(_ module: ProblemArchiveModule, index: Int)",
    );
    const cardEnd = archive.indexOf(
      "private func moduleCardBody",
      cardStart,
    );
    const cardSource = archive.slice(cardStart, cardEnd);

    expect(cardSource).toContain("ZStack(alignment: .topTrailing)");
    expect(cardSource).toContain("moduleMenu(module, index: index)");
    expect(cardSource).toMatch(
      /label:\s*\{\s*moduleCardBody\(module, index: index\)\s*\}[\s\S]*?\.buttonStyle\(\.plain\)[\s\S]*?moduleMenu\(module, index: index\)/,
    );
  });

  it("fills the complete screen, exposes a real back button, and renders no page screenshot or fake time", () => {
    const archive = existsSync(archiveViewPath)
      ? readFileSync(archiveViewPath, "utf8")
      : "";

    expect(archive).toContain(".ignoresSafeArea()");
    expect(archive).toContain('Text("返回")');
    expect(archive).toContain('.accessibilityIdentifier("problem-archive-back")');
    expect(archive).not.toContain("9:41");
    expect(archive).not.toMatch(
      /problemArchiveReference|problemArchiveThesis|problemArchiveWater/,
    );
    expect(archive).not.toContain("Color.clear\n                    .frame");
  });

  it("keeps native content below the dynamic island while painting through the safe area", () => {
    const archive = readFileSync(archiveViewPath, "utf8");

    expect(archive).toContain("let contentTopInset = max(proxy.safeAreaInsets.top, 54)");
    expect(archive).toContain("topInset: contentTopInset");
    expect(archive).toContain(".ignoresSafeArea()");
  });

  it("uses bc69 inside the existing circular coach avatar", () => {
    const archive = readFileSync(archiveViewPath, "utf8");
    const headerStart = archive.indexOf("private var sidebarHeader");
    const headerEnd = archive.indexOf("private func sidebarGroup", headerStart);
    const header = archive.slice(headerStart, headerEnd);

    expect(header).toMatch(
      /Image\("bc69"\)[\s\S]*?\.resizable\(\)[\s\S]*?\.scaledToFit\(\)[\s\S]*?\.padding\(6\)[\s\S]*?\.clipShape\(Circle\(\)\)/,
    );
    expect(header).toContain(".accessibilityHidden(true)");
    expect(header).not.toContain('Image(systemName: "cloud.sun.fill")');
  });

  it("keeps sidebar icons inside the leading safe area", () => {
    const archive = readFileSync(archiveViewPath, "utf8");
    const bodyStart = archive.indexOf("var body: some View");
    const bodyEnd = archive.indexOf("private var deleteConfirmation", bodyStart);
    const body = archive.slice(bodyStart, bodyEnd);
    const sidebarStart = archive.indexOf("private func sidebar(");
    const sidebarEnd = archive.indexOf("private var sidebarHeader", sidebarStart);
    const sidebar = archive.slice(sidebarStart, sidebarEnd);

    expect(body).toContain(
      "width: max(106, min(132, proxy.size.width * 0.255)) + proxy.safeAreaInsets.leading",
    );
    expect(body).toContain("leadingInset: proxy.safeAreaInsets.leading");
    expect(sidebar).toContain("leadingInset: CGFloat");
    expect(sidebar).toContain(
      ".frame(width: max(0, width - leadingInset - 14), alignment: .leading)",
    );
    expect(sidebar).toContain(".padding(.leading, leadingInset + 7)");
    expect(sidebar).toContain(".padding(.trailing, 7)");
    expect(sidebar).toContain(".frame(width: width)");
    expect(sidebar).toContain(".clipped()");
  });

  it("gives both surface tabs a stable full-size hit target above the page content", () => {
    const home = readFileSync(viewPath, "utf8");
    const layout = readFileSync(actionLayoutPath, "utf8");

    expect(home).toContain('.accessibilityIdentifier("action-home-tab-\\(target.rawValue)")');
    expect(home).toContain(".frame(minWidth: 118 * scale, minHeight: 54 * scale)");
    expect(home).toContain(".contentShape(Rectangle())");
    expect(home).toContain(".highPriorityGesture(");
    expect(home).toContain("onSelect(target)");
    expect(layout).toContain(".allowsHitTesting(true)");
    expect(layout).toContain(".contentShape(Rectangle())");
    expect(home).toMatch(
      /switch surfaceStore\.surface[\s\S]*?\.overlay\(alignment: \.top\) \{[\s\S]*?ActionHomeSurfaceSwitcher/,
    );

    const expedition = readFileSync(expeditionHomePath, "utf8");
    expect(expedition).toContain("private var backgroundTapSurfaceTopExclusion: CGFloat");
    expect(expedition).toContain("screenHeight - backgroundTapSurfaceTopExclusion");
    expect(expedition).toContain(".offset(y: backgroundTapSurfaceTopExclusion)");
    expect(expedition).toContain("private var firstStepHintHitSize: CGSize");
    expect(expedition).toContain(".frame(width: firstStepHintHitSize.width, height: firstStepHintHitSize.height)");
  });

  it("keeps the supplied raster dimensions", async () => {
    const asset = await sharp(assetPath).metadata();
    expect(asset.width).toBe(852);
    expect(asset.height).toBe(1847);

    if (existsSync(referencePath)) {
      const reference = await sharp(referencePath).metadata();
      expect(reference.width).toBe(853);
      expect(reference.height).toBe(1844);
    }
  });

  it("mounts exactly one home surface so a reopened route cannot reuse a hidden stale view", () => {
    const source = readFileSync(actionLayoutPath, "utf8");
    const host = readFileSync(viewPath, "utf8");

    expect(source).toContain(
      "@State private var problemSolverHomeState = ProblemSolverActionHomeState()",
    );
    expect(source).toContain("let onSubmitProblem: ((ProblemSolverSubmission) -> Void)?");
    expect(source).toContain("let onStartProblemVoice: (() -> Void)?");
    expect(host).toContain("ProblemSolverActionHomePage(");
    expect(host).toContain("ActionHomeSurfaceSwitcher(");
    expect(source).toContain("ActionHomeSurfaceHost(");
    expect(host).toContain("switch surfaceStore.surface");
    expect(host).toContain("case .actionRoute:");
    expect(host).toContain("case .problemSolver:");
    expect(source).toContain("expeditionHomeReplicaMount(");
    expect(source).not.toContain(".opacity(problemSolverHomeState.surface == .actionRoute");
    expect(source).not.toContain(".allowsHitTesting(problemSolverHomeState.surface == .actionRoute)");
    expect(source).not.toContain("@State private var problemSolverRouteModel");
  });

  it("resigns the focused composer before switching to the expedition route", () => {
    const home = readFileSync(viewPath, "utf8");
    const layout = readFileSync(actionLayoutPath, "utf8");

    expect(home).toContain("let onSelect: (ActionHomeSurface) -> Void");
    expect(home).toContain("onSelect(target)");
    expect(home).not.toContain("surface = target");
    expect(layout).toContain("onSelect: switchProblemSolverSurface");
    expect(layout).toContain("private func switchProblemSolverSurface(_ target: ActionHomeSurface)");
    expect(layout).toContain("#selector(UIResponder.resignFirstResponder)");
    expect(layout).not.toContain("DispatchQueue.main.async {\n            withAnimation(.easeOut(duration: 0.18)) {\n                problemSolverHomeState.surface = target");
    expect(layout).toContain("problemSolverHomeSurfaceStore.select(target)");
  });

  it("uses an observable reference store so every tap redraws the current launch before persistence", () => {
    const layout = readFileSync(actionLayoutPath, "utf8");
    const model = readFileSync(
      "mylifeos/mylifeos/Models/ProblemSolverActionHomeState.swift",
      "utf8",
    );

    expect(layout).toContain("@StateObject private var problemSolverHomeSurfaceStore: ActionHomeSurfaceStore");
    expect(layout).not.toContain("@State private var problemSolverHomeSurface:");
    expect(layout).toContain("problemSolverHomeSurfaceStore.select(target)");
    expect(readFileSync(viewPath, "utf8")).toContain("@ObservedObject var surfaceStore: ActionHomeSurfaceStore");
    expect(model).toContain("final class ActionHomeSurfaceStore: ObservableObject");
    expect(model).toContain("@Published private(set) var surface: ActionHomeSurface");
    expect(model.indexOf("surface = target")).toBeLessThan(
      model.indexOf("defaults.set(target.rawValue"),
    );
  });

  it("hides the movable global companion on both standalone problem surfaces", () => {
    const home = readFileSync(viewPath, "utf8");
    const layout = readFileSync(actionLayoutPath, "utf8");

    expect(home).toContain("let onSurfaceVisible: (ActionHomeSurface) -> Void");
    expect(home).toContain(".onAppear { onSurfaceVisible(surfaceStore.surface) }");
    expect(home).toContain(".onChange(of: surfaceStore.surface) { _, surface in");
    expect(home).toContain("onSurfaceVisible(surface)");
    expect(layout).toContain("private func syncActionHomeSurfaceCompanionVisibility(_ surface: ActionHomeSurface)");
    expect(layout).toContain("object: surface == .problemSolver");
    expect(layout).toContain("onSurfaceVisible: syncActionHomeSurfaceCompanionVisibility");
  });

  it("dismisses the composer keyboard when the user taps the problem page background", () => {
    const source = readFileSync(viewPath, "utf8");

    expect(source).toContain("private var keyboardDismissBackground: some View");
    expect(source).toContain("keyboardDismissBackground");
    expect(source).toContain("inputFocused = false");
    expect(source).toMatch(/Image\("b6be"\)[\s\S]*?\.allowsHitTesting\(false\)[\s\S]*?keyboardDismissBackground[\s\S]*?heroCopy/);
  });

  it("top-aligns the action crystal pill with the rank badge", () => {
    const expedition = readFileSync(expeditionHomePath, "utf8");
    const headerStart = expedition.indexOf("private var headerRow: some View");
    const headerEnd = expedition.indexOf("private var rankBadgeChip: some View");
    const header = expedition.slice(headerStart, headerEnd);

    expect(header).toContain(
      "HStack(alignment: .top, spacing: AEHR.pt(5, width: screenWidth))",
    );
  });

  it("restores the last selected problem-solver surface", () => {
    const model = readFileSync(
      "mylifeos/mylifeos/Models/ProblemSolverActionHomeState.swift",
      "utf8",
    );
    const layout = readFileSync(actionLayoutPath, "utf8");

    expect(model).toContain("enum ActionHomeSurface: String, Equatable");
    expect(layout).toContain("@StateObject private var problemSolverHomeSurfaceStore: ActionHomeSurfaceStore");
    expect(model).toContain("defaults.set(target.rawValue, forKey: ActionHomeSurface.persistenceKey)");
    expect(model).toContain('static let persistenceKey = "problem_solver_action_home_surface_v1"');
    expect(model).toContain("ActionHomeSurface.restored(");
  });

  it("restores the route before the second-launch view tree is created", () => {
    const layout = readFileSync(actionLayoutPath, "utf8");
    const model = readFileSync(
      "mylifeos/mylifeos/Models/ProblemSolverActionHomeState.swift",
      "utf8",
    );

    expect(layout).toContain("_problemSolverHomeSurfaceStore = StateObject(");
    expect(model).toContain("defaults.string(forKey: ActionHomeSurface.persistenceKey)");
    expect(model).toContain("ActionHomeSurface.persistenceKey");
    expect(layout).not.toContain("problemSolverHomeState.surface");
  });

  it("routes text and voice through the existing insight flow", () => {
    const home = readFileSync(homeViewPath, "utf8");
    const insight = readFileSync(insightLayoutPath, "utf8");

    expect(home).toContain("@State private var pendingInsightInitialEntry: InsightInitialEntry?");
    expect(home).toContain("onSubmitProblem: { submission in");
    expect(home).toContain("pendingInsightInitialEntry = .text(");
    expect(home).toContain("onStartProblemVoice:");
    expect(home).toContain("pendingInsightInitialEntry = .voice(");
    expect(home).toContain("InsightPageContent(");
    expect(home).toContain("initialEntry: $pendingInsightInitialEntry");
    expect(insight).toContain("@Binding private var initialEntry: InsightInitialEntry?");
    expect(insight).toContain("consumedProblemSubmissionID = id");
    expect(insight).toContain("private func consumeInitialEntryIfNeeded()");
    expect(insight).toContain("cognition.startTextFlow(opening: text)");
    expect(insight).toContain("await cognition.fetchOpeningAssistantReply()");
    expect(insight).toContain("flowState = .listening");
  });

  it("shows the real iOS status bar only on the problem-solver home", () => {
    const action = readFileSync(actionLayoutPath, "utf8");
    const content = readFileSync(contentViewPath, "utf8");
    const container = readFileSync(gameContainerPath, "utf8");

    expect(action).toContain("syncProblemSolverStatusBarVisibility()");
    expect(action).toContain("object: !isProblemSolverHomeVisible");
    expect(content).toContain("@State private var statusBarHidden = true");
    expect(content).toContain(".statusBarHidden(statusBarHidden)");
    expect(container).toContain("static let problemSolverStatusBarHiddenChanged");
    expect(container).toContain("StatusBarHiddenBridge(hidden: statusBarHidden)");
  });
});
