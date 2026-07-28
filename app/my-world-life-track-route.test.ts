import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const overviewSource = readFileSync("mylifeos/mylifeos/Views/MyWorldOverviewPage.swift", "utf8");
const readIfExists = (path: string) => existsSync(path) ? readFileSync(path, "utf8") : "";
const lifeExperienceRecordSource = readIfExists("mylifeos/mylifeos/Models/LifeExperienceRecord.swift");
const lifeExperienceRepositorySource = readIfExists("mylifeos/mylifeos/Models/LifeExperienceRepository.swift");
const lifeExperienceStoreSource = readIfExists("mylifeos/mylifeos/Models/LifeExperienceStore.swift");
const lifeExperienceDetailSource = readIfExists("mylifeos/mylifeos/Views/LifeExperienceDetailPage.swift");
const lifeExperienceStageReviewSource = readIfExists("mylifeos/mylifeos/Views/LifeExperienceStageReviewPage.swift");
const requestedAssets = ["105fa", "bc16", "51a", "724c", "ed66", "fcfcd", "7e63", "0256", "7a74", "abd4e", "0b0", "6eb", "517f", "e8e", "3642", "d874"];
const lifeTrackPageSource =
  overviewSource.match(/private struct MyWorldLifeTrackPage[\s\S]*?private struct MyWorldLifeRecordPage/)?.[0] ?? "";
const stableLifeTrackPageSource =
  overviewSource.match(/private struct MyWorldLifeTrackStablePage[\s\S]*?private struct MyWorldLifeTrackPage/)?.[0] ?? "";
const stableLifeTrackTopBarSource =
  stableLifeTrackPageSource.match(/private func lifeTrackTopBar[\s\S]*?private func lifeTrackOverview/)?.[0] ?? "";
const timelineRowSource =
  overviewSource.match(/private func newLifeTimeline[\s\S]*?private func expandedLifeNode/)?.[0] ?? "";
const recordPageSource =
  overviewSource.match(/private struct MyWorldLifeRecordPage[\s\S]*?private struct MyWorldRecordTimelinePage/)?.[0] ?? "";
const recordLibraryBackSource =
  recordPageSource.match(/private func recordLibraryBackButton[\s\S]*?private func recordLibraryTopRightPlusButton/)?.[0] ?? "";
const recordLibraryPlusSource =
  recordPageSource.match(/private func recordLibraryTopRightPlusButton[\s\S]*?private func recordTypePanel/)?.[0] ?? "";
const recordTimelinePageSource =
  overviewSource.match(/private struct MyWorldRecordTimelinePage[\s\S]*?private struct MyWorldLifeArchivePage/)?.[0] ?? "";
const archivePageSource =
  overviewSource.match(/private struct MyWorldLifeArchivePage[\s\S]*?private struct MyWorldLifeArchiveSedimentPage/)?.[0] ?? "";
const archiveSedimentPageSource =
  overviewSource.match(/private struct MyWorldLifeArchiveSedimentPage[\s\S]*?private struct MyWorldLifeArchiveStatusPage/)?.[0] ?? "";
const archiveStatusPageSource =
  overviewSource.match(/private struct MyWorldLifeArchiveStatusPage[\s\S]*?private struct MyWorldAIInsightPage/)?.[0] ?? "";
const aiInsightPageSource =
  overviewSource.match(/private struct MyWorldAIInsightPage[\s\S]*?#if DEBUG/)?.[0] ?? "";
const aiInsightPortraitSource =
  overviewSource.match(/private func aiPortraitCard[\s\S]*?private func aiMetric/)?.[0] ?? "";
const aiInsightMetricSource =
  overviewSource.match(/private func aiMetric[\s\S]*?private func aiJourneyHeader/)?.[0] ?? "";
const aiInsightJourneyHeaderSource =
  overviewSource.match(/private func aiJourneyHeader[\s\S]*?private func aiJourney/)?.[0] ?? "";
const aiInsightStageRowSource =
  overviewSource.match(/private func aiStageRow[\s\S]*?private func aiInsightCard/)?.[0] ?? "";
const aiInsightNavItemSource =
  overviewSource.match(/private func aiInsightNavItem[\s\S]*?private func aiInsightCard/)?.[0] ?? "";
const heroIslandSource =
  overviewSource.match(/private func newHeroIsland[\s\S]*?private func newStatsPanel/)?.[0] ?? "";
const heroTitleSource =
  overviewSource.match(/private func newHeroTitle[\s\S]*?private func newHeroIsland/)?.[0] ?? "";
const lifeTrackBackgroundSource =
  overviewSource.match(/private func newBackground[\s\S]*?private func newHeaderChrome/)?.[0] ?? "";
const bc16TopImageSource =
  overviewSource.match(/case "bc16":[\s\S]*?case "698":/)?.[0] ?? "";
const expandedNodeSource =
  overviewSource.match(/private func expandedLifeNode[\s\S]*?private func timelineYearColumn/)?.[0] ?? "";
const timelineYearColumnSource =
  overviewSource.match(/private func timelineYearColumn[\s\S]*?private func detailPill/)?.[0] ?? "";
const floatingActionSource =
  overviewSource.match(/private func newFloatingActionButton[\s\S]*?private func newBottomNav/)?.[0] ?? "";
const bottomNavSource =
  overviewSource.match(/private func newBottomNav[\s\S]*?private func newCircleButton/)?.[0] ?? "";
const headerChromeSource =
  overviewSource.match(/private func newHeaderChrome[\s\S]*?private func newHeroTitle/)?.[0] ?? "";
const explorationCardSource =
  overviewSource.match(/private func explorationCard[\s\S]*?private func bottomNav/)?.[0] ?? "";

describe("MyWorldOverviewPage life track route", () => {
  it("opens one my-world AI insight page from every bottom navigation", () => {
    expect(lifeTrackPageSource).toContain("@State private var showAIInsightPage = false");
    expect(lifeTrackPageSource).toContain("if showAIInsightPage {");
    expect(lifeTrackPageSource).toContain("MyWorldAIInsightPage(");
    expect(lifeTrackPageSource).toContain('lifeTrackNavItem(asset: "0b0", title: "AI洞察", selected: false, scale: s, action: { showAIInsightPage = true })');
    expect(recordPageSource).toContain("let onOpenAIInsight: () -> Void");
    expect(recordPageSource).toContain('recordLibraryNavItem(asset: "0b0", title: "AI洞察", selected: false, scale: s, action: onOpenAIInsight)');
    expect(archivePageSource).toContain("let onOpenAIInsight: () -> Void");
    expect(archivePageSource).toContain('archiveNavItem(asset: "0b0", title: "AI洞察", selected: false, scale: s, action: onOpenAIInsight)');
    expect(archiveSedimentPageSource).toContain("let onOpenAIInsight: () -> Void");
    expect(archiveSedimentPageSource).toContain('sedimentNavItem(asset: "0b0", title: "AI洞察", selected: false, scale: s, action: onOpenAIInsight)');
  });

  it("recreates the requested AI insight page with asset 815 and the existing bottom nav", () => {
    expect(aiInsightPageSource).toContain("private struct MyWorldAIInsightPage: View");
    expect(aiInsightPageSource).toContain('Image("815")');
    expect(aiInsightPageSource).toContain('Text("✦ AI眼中的你")');
    expect(aiInsightPageSource).toContain('Text("你的人生理解旅程")');
    expect(aiInsightPageSource).toContain('aiMetric(icon: "doc.text.fill", label: "人生记录", value: "128", unit: "条"');
    expect(aiInsightPageSource).toContain('aiMetric(icon: "link", label: "事件连接", value: "32", unit: "条"');
    expect(aiInsightPageSource).toContain('aiMetric(icon: "chart.line.uptrend.xyaxis", label: "认知变化", value: "18", unit: "次"');
    expect(aiInsightPageSource).toContain('aiMetric(icon: "questionmark", label: "未解问题", value: "7", unit: "个"');
    for (const title of ["人生模式分析", "人生因果链", "人生转折点识别", "选择分析", "认知变化地图", "未完成人生问题"]) {
      expect(aiInsightPageSource).toContain(`title: "${title}"`);
    }
    expect(aiInsightPageSource).toContain('aiInsightNavItem(asset: "7a74", title: "人生轨迹", selected: false');
    expect(aiInsightPageSource).toContain('aiInsightNavItem(asset: "abd4e", title: "人生记录", selected: false');
    expect(aiInsightPageSource).toContain('aiInsightNavItem(asset: "0b0", title: "AI洞察", selected: true');
    expect(aiInsightPageSource).toContain('aiInsightNavItem(asset: "0256", title: "人生档案", selected: false');
  });

  it("keeps the AI insight hero fixed while only the lower modules scroll", () => {
    expect(aiInsightPageSource).toContain("aiInsightHeader(scale: s)\n                    .offset(x: ox)\n                    .zIndex(20)");
    expect(aiInsightPageSource).toContain("ScrollView(.vertical, showsIndicators: false) {\n                    VStack(spacing: 0) {");
    expect(aiInsightPageSource).toContain("aiPortraitCard(scale: s)\n                            .padding(.top, 463 * s)");
    expect(aiInsightPageSource).not.toContain("aiInsightHeader(scale: s)\n                        aiPortraitCard(scale: s)");
    expect(aiInsightPageSource).not.toContain(".position(x: 426.5 * s, y: 805 * s)");
    expect(aiInsightPageSource).not.toContain(".position(x: 426.5 * s, y: 1315 * s)");
  });

  it("moves the portrait card blank space into the gap before the AI journey title", () => {
    expect(aiInsightPageSource).toContain("aiPortraitCard(scale: s)\n                            .padding(.top, 463 * s)");
    expect(aiInsightPortraitSource).toContain(".padding(.vertical, 18 * s)");
    expect(aiInsightPortraitSource).toContain(".frame(width: 780 * s, height: 236 * s, alignment: .topLeading)");
    expect(aiInsightPortraitSource).toContain(".lineLimit(1)");
    expect(aiInsightPageSource).toContain("aiJourneyHeader(scale: s)\n                            .padding(.top, 36 * s)");
    expect(aiInsightPortraitSource).not.toContain(".frame(width: 780 * s, height: 260 * s, alignment: .topLeading)");
  });

  it("adds breathing room between AI insight journey rows while keeping all rows on one screen", () => {
    expect(aiInsightPageSource).toContain("VStack(spacing: 18 * s)");
    expect(aiInsightPageSource).toContain(".frame(width: 800 * s, height: 882 * s, alignment: .topLeading)");
    expect(aiInsightPageSource).not.toContain("VStack(spacing: 12 * s) {\n                aiStageRow(number: \"01\"");
    expect(aiInsightPageSource).not.toContain(".frame(width: 800 * s, height: 890 * s, alignment: .topLeading)");
  });

  it("uses the requested six AI insight journey thumbnail assets", () => {
    for (const asset of ["0bf5", "0c4e25b8", "0d4b", "3f30", "4c7", "4e4"]) {
      expect(aiInsightPageSource).toContain(`thumbnail: "${asset}"`);
    }
    expect(aiInsightStageRowSource).toContain("Image(thumbnail)");
    expect(aiInsightStageRowSource).toContain(".scaledToFit()");
    expect(aiInsightStageRowSource).toContain(".frame(width: 118 * s, height: 86 * s)");
    expect(aiInsightStageRowSource).not.toContain(".opacity(0.62)");
    expect(aiInsightStageRowSource).not.toContain('Image("873")');
    expect(aiInsightStageRowSource).not.toContain('Image("815")');
  });

  it("enlarges AI insight body typography while keeping the image title unchanged", () => {
    expect(aiInsightPageSource).not.toContain('Text("AI洞察")');
    expect(aiInsightPortraitSource).toContain(".font(.system(size: 34 * s, weight: .black))");
    expect(aiInsightPortraitSource).toContain(".font(.system(size: 24 * s, weight: .medium))");
    expect(aiInsightMetricSource).toContain(".font(.system(size: 20 * s, weight: .semibold))");
    expect(aiInsightMetricSource).toContain(".font(.system(size: 34 * s, weight: .black))");
    expect(aiInsightMetricSource).toContain(".font(.system(size: 18 * s, weight: .bold))");
    expect(aiInsightJourneyHeaderSource).toContain(".font(.system(size: 34 * s, weight: .black))");
    expect(aiInsightJourneyHeaderSource).toContain(".font(.system(size: 21 * s, weight: .bold))");
    expect(aiInsightStageRowSource).toContain(".font(.system(size: 23 * s, weight: .black))");
    expect(aiInsightStageRowSource).toContain(".font(.system(size: 29 * s, weight: .black))");
    expect(aiInsightStageRowSource).toContain(".font(.system(size: 20 * s, weight: .medium))");
    expect(aiInsightStageRowSource).toContain(".font(.system(size: 19 * s, weight: .bold))");
    expect(aiInsightNavItemSource).toContain(".font(.system(size: 25 * s, weight: selected ? .black : .semibold))");
  });

  it("removes all fixed hand-drawn status bars from the my world pages", () => {
    expect(overviewSource).not.toMatch(/Text\("[0-9]{1,2}:[0-9]{2}"\)/);
    expect(overviewSource).not.toContain("Image(systemName: \"wifi\")");
    expect(overviewSource).not.toContain("ForEach([4, 7, 10, 12], id: \\.self)");
    expect(overviewSource).not.toContain("ForEach([16, 22, 29, 35], id: \\.self)");
    expect(overviewSource).not.toContain("ForEach([12, 17, 22], id: \\.self)");
    expect(overviewSource).not.toContain("private func statusBar");
    expect(overviewSource).not.toContain("private func newStatusBar");
    expect(overviewSource).not.toContain("private func archiveStatusStatusBar");
  });

  it("crops status-bar chrome out of top image assets before displaying them", () => {
    expect(overviewSource).toContain("private func topChromeCroppedImage(_ asset: String");
    expect(lifeTrackPageSource).toContain("topChromeCroppedImage(\"bc16\"");
    expect(recordPageSource).toContain("topChromeCroppedImage(\"39f1\"");
    expect(archiveStatusPageSource).toContain("topChromeCroppedImage(\"51a\"");
  });

  it("uses the bc16 life track header and keeps the title away from the device island", () => {
    expect(overviewSource).toContain("case \"bc16\":");
    expect(bc16TopImageSource).toContain("Image(\"bc16\")");
    expect(bc16TopImageSource).toContain(".scaledToFit()");
    expect(bc16TopImageSource).not.toContain(".scaledToFill()");
    expect(lifeTrackPageSource).toContain("let heroHeight = 337.34 * s");
    expect(lifeTrackPageSource).toContain("let heroTopInset = 108 * s");
    expect(lifeTrackPageSource).toContain("topChromeCroppedImage(\"bc16\", width: 853 * s, height: heroHeight, topCrop: 0 * s)");
    expect(lifeTrackPageSource).not.toContain(".offset(y: 58 * s)");
    expect(lifeTrackPageSource).toContain(".position(x: 426.5 * s, y: heroHeight / 2 + heroTopInset)");
    expect(lifeTrackPageSource).toContain("StatusBarHiddenBridge(hidden: true)");
    expect(lifeTrackPageSource).not.toContain("topChromeCroppedImage(\"698\", width: 853 * s");
    expect(lifeTrackPageSource).not.toContain("topChromeCroppedImage(\"3b0\", width: 853 * s");
  });

  it("uses one continuous bc16 image through the life track safe area", () => {
    expect(lifeTrackPageSource).not.toContain("Color(red: 0.69, green: 0.88, blue: 0.99)");
    expect(lifeTrackPageSource).toContain("topChromeCroppedImage(\"bc16\", width: 853 * s, height: heroHeight, topCrop: 0 * s)");
    expect(lifeTrackPageSource).toContain(".frame(width: 853 * s, height: heroHeight)");
    expect(lifeTrackBackgroundSource).not.toContain("lifeTrackTopSkyBlend(scale: s, width: width)");
    expect(lifeTrackBackgroundSource).not.toContain("private func lifeTrackTopSkyBlend");
  });

  it("pixel-aligns the life track page to the compact bc16 reference screenshot", () => {
    expect(lifeTrackPageSource).toContain("topChromeCroppedImage(\"bc16\", width: 853 * s, height: heroHeight, topCrop: 0 * s)");
    expect(lifeTrackPageSource).toContain(".position(x: 426.5 * s, y: heroHeight / 2 + heroTopInset)");
    expect(lifeTrackPageSource).toContain(".frame(width: 690 * s, height: 184 * s, alignment: .topLeading)");
    expect(lifeTrackPageSource).toContain(".position(x: 426.5 * s, y: 538 * s)");
    expect(lifeTrackPageSource).toContain(".position(x: 426.5 * s, y: 714 * s)");
    expect(timelineRowSource).toContain(".position(x: 426.5 * s, y: 1186 * s)");
  });

  it("opens the life world portal from Life Sediment and routes the exploration card to the real world map", () => {
    expect(overviewSource).not.toContain("@State private var showWorldLifeTrackPage = false");
    expect(overviewSource).not.toContain("if showWorldLifeTrackPage {");
    expect(overviewSource).not.toContain("onBack: { showWorldLifeTrackPage = false }");
    expect(overviewSource).not.toContain("showWorldLifeTrackPage = true");
    expect(overviewSource).toContain("@State private var presentedWorldLifeSection: MyWorldLifeSection?");
    expect(overviewSource).toContain(".fullScreenCover(item: $presentedWorldLifeSection)");
    expect(overviewSource).toContain("MyWorldLifePortalPage(");
    expect(overviewSource).toContain('title: "人生沉淀", subtitle: "留下什么"');
    expect(overviewSource).toContain("action: { presentedWorldLifeSection = .track }");
    expect(overviewSource).toContain("@State private var showWorldMap = false");
    expect(overviewSource).toContain(".fullScreenCover(isPresented: $showWorldMap)");
    expect(overviewSource).toContain("WorldMapReplicaPage(onDismiss:");
    expect(overviewSource).toContain("explorationCard(scale: s, onOpenWorldMap: { showWorldMap = true })");
    expect(overviewSource).not.toContain("showWorldMapComingSoon");
    expect(overviewSource).not.toContain("explorationCard(scale: s, onOpenWorldMap: { onOpenSecondaryPage(.blueprint) })");
    expect(overviewSource).toContain("private func explorationCard(scale s: CGFloat, onOpenWorldMap: @escaping () -> Void) -> some View");
    expect(overviewSource).toContain("Button(action: onOpenWorldMap) {");
    expect(explorationCardSource).toContain('Image("0c72")');
    expect(explorationCardSource).not.toContain("Text(\"查看我的人生 ›\")");
    expect(explorationCardSource).not.toContain('Image("19ed")');
    expect(explorationCardSource).toContain("Text(\"查看世界地图 ›\")");
  });

  it("keeps the life world portal wired to track, record, AI insight, and archive pages", () => {
    expect(overviewSource).toContain("private enum MyWorldLifeSection: String, Identifiable");
    expect(overviewSource).toContain("case track");
    expect(overviewSource).toContain("case record");
    expect(overviewSource).toContain("case insight");
    expect(overviewSource).toContain("case archive");
    expect(overviewSource).toContain("private struct MyWorldLifePortalPage: View");
    expect(overviewSource).toContain("MyWorldLifeTrackStablePage(");
    expect(overviewSource).toContain("MyWorldLifeRecordPage(");
    expect(overviewSource).toContain("MyWorldAIInsightPage(");
    expect(overviewSource).toContain("MyWorldLifeArchivePage(");
    expect(overviewSource).toContain("selectedSection = .record");
    expect(overviewSource).toContain("selectedSection = .insight");
    expect(overviewSource).toContain("selectedSection = .archive");
  });

  it("keeps the stable life track hero fixed while the lower modules scroll vertically", () => {
    expect(stableLifeTrackPageSource).toContain("private struct MyWorldLifeTrackStablePage: View");
    expect(stableLifeTrackPageSource).toContain("lifeTrackTopBar(scale: s, safeTop: geo.safeAreaInsets.top)\n                    .zIndex(20)");
    expect(stableLifeTrackPageSource).toContain("ScrollView(.vertical, showsIndicators: false)");
    expect(stableLifeTrackPageSource).toContain("lifeTrackOverview(scale: s)\n                            .padding(.top, geo.safeAreaInsets.top + 184 * s)");
    expect(stableLifeTrackPageSource).toContain(".padding(.bottom, max(148 * s, geo.safeAreaInsets.bottom + 118 * s))");
    expect(stableLifeTrackPageSource).toContain("lifeTrackBottomNav(scale: s)");
    expect(stableLifeTrackPageSource).not.toContain("ScrollView(.vertical, showsIndicators: false) {\n                    VStack(spacing: 0) {\n                        lifeTrackTopBar");
  });

  it("keeps the complete-experience header below the real device island", () => {
    expect(stableLifeTrackPageSource).toContain(
      "let fullExperienceSafeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())",
    );
    expect(stableLifeTrackPageSource).toContain(
      "safeTop: fullExperienceSafeTop, safeBottom: geo.safeAreaInsets.bottom",
    );
  });

  it("opens persisted life experience details from all five timeline rows", () => {
    expect(stableLifeTrackPageSource).toContain("@State private var selectedExperienceID: String?");
    expect(stableLifeTrackPageSource).toContain("@StateObject private var lifeExperienceStore");
    expect(stableLifeTrackPageSource).toContain("Button(action: { selectedExperienceID = entry.id })");
    expect(stableLifeTrackPageSource).toContain("LifeExperienceDetailPage(");
    for (const id of ["2001", "2005", "2008", "2015", "2023"]) {
      expect(lifeExperienceRecordSource).toContain(`id: "${id}"`);
    }
  });

  it("uses 1f4 only for the 2001 experience hero", () => {
    expect(lifeExperienceRecordSource).toContain(
      'id: "2001", year: "2001", date: "2001.08.12", title: "来到这个世界", location: "江西小城",\n            summary: "出生在江西一座小城，家人把我带进烟火气很足的日常。", heroAssetName: "1f4"',
    );
    expect(lifeExperienceRecordSource).toContain('id: "2005", year: "2005"');
    expect(lifeExperienceRecordSource).toContain('heroAssetName: "e8e"');
    expect(lifeExperienceRecordSource).toContain('heroAssetName: "3642"');
    expect(lifeExperienceRecordSource).toContain('heroAssetName: "d874"');
    expect(lifeExperienceRecordSource).toContain('heroAssetName: "517f"');
  });

  it("renders the persisted year-story detail with the requested reference assets and actions", () => {
    for (const title of ["那一年发生了什么", "重要小事", "我的关键词", "编辑这一年", "添加回忆", "查看这一阶段"]) {
      expect(lifeExperienceDetailSource).toContain(`Text("${title}")`);
    }
    for (const removed of ["我的记录", "我的想法 & 感想", "我的故事（系统整理）", "关联经历"]) {
      expect(lifeExperienceDetailSource).not.toContain(`Text("${removed}")`);
    }
    expect(lifeExperienceDetailSource).toContain('Image("1f4")');
    expect(lifeExperienceDetailSource).toContain('Image("a9541")');
    expect(lifeExperienceDetailSource).toContain("value: record.age");
    expect(lifeExperienceDetailSource).toContain("value: record.season");
    expect(lifeExperienceDetailSource).toContain("ForEach(record.keywords.prefix(5)");
    expect(lifeExperienceDetailSource).toContain('roundButton("chevron.left", scale: s, action: onBack)');
    expect(lifeExperienceDetailSource).toContain("Button(action: { showStageReview = true })");
    expect(lifeExperienceDetailSource).toContain("PhotosPicker(");
    expect(lifeExperienceDetailSource).toContain("store.addSupplement");
    expect(lifeExperienceDetailSource).toContain("store.update");
    expect(lifeExperienceDetailSource).toContain("store.delete");
    expect(lifeExperienceDetailSource).toContain("ShareLink(");
  });

  it("uses the white structured life experience editor", () => {
    for (const section of ["基本信息", "年度故事"]) {
      expect(lifeExperienceDetailSource).toContain(`Text("${section}")`);
    }
    expect(lifeExperienceDetailSource).toContain('title: "经历内容"');
    expect(lifeExperienceDetailSource).toContain('title: "重要小事"');
    for (const label of [
      "时间",
      "事件",
      "地点",
      "简要说明",
      "发生了什么",
      "当时环境",
      "我的感受",
      "人生阶段",
      "这一年发生",
      "这一年的关键词",
      "意义",
    ]) {
      expect(lifeExperienceDetailSource).toContain(`Text("${label}")`);
    }
    expect(lifeExperienceDetailSource).toContain("Color.white.ignoresSafeArea()");
    expect(lifeExperienceDetailSource).toContain("$draft.lifeStage");
    expect(lifeExperienceDetailSource).toContain("$draft.importantStories[index].event");
    expect(lifeExperienceDetailSource).toContain("$draft.importantStories[index].location");
    expect(lifeExperienceDetailSource).toContain("$draft.importantStories[index].meaning");
    expect(lifeExperienceDetailSource).toContain('Button("保存") { onSave(draft) }');
  });

  it("adds and removes multiple experiences and important stories inline", () => {
    for (const label of ["添加经历", "添加小事", "经历 ", "删除这条经历？", "删除这件小事？"]) {
      expect(lifeExperienceDetailSource).toContain(label);
    }
    expect(lifeExperienceDetailSource).toContain("draft.experiences.append(");
    expect(lifeExperienceDetailSource).toContain("draft.importantStories.append(");
    expect(lifeExperienceDetailSource).toContain("$draft.experiences[index].event");
    expect(lifeExperienceDetailSource).toContain("$draft.experiences[index].environment");
    expect(lifeExperienceDetailSource).toContain("$draft.experiences[index].feelings");
    expect(lifeExperienceDetailSource).toContain("draft.experiences.removeAll");
    expect(lifeExperienceDetailSource).toContain("draft.importantStories.removeAll");
    expect(lifeExperienceDetailSource).toContain("scrollProxy.scrollTo(");
  });

  it("renders all structured experiences and important stories on the fourth page", () => {
    expect(lifeExperienceDetailSource).toContain("ForEach(record.experiences)");
    expect(lifeExperienceDetailSource).toContain("Text(experience.event)");
    expect(lifeExperienceDetailSource).toContain("Text(experience.environment)");
    expect(lifeExperienceDetailSource).toContain("Text(experience.feelings)");
    expect(lifeExperienceDetailSource).toContain("ForEach(record.importantStories)");
    expect(lifeExperienceDetailSource).toContain("Text(story.event)");
    expect(lifeExperienceDetailSource).toContain("Text(story.location)");
    expect(lifeExperienceDetailSource).toContain("Text(story.meaning)");
    expect(lifeExperienceDetailSource).not.toContain("ForEach(record.importantMoments.prefix(3)");
  });

  it("opens the interactive stage review from a year story", () => {
    expect(lifeExperienceDetailSource).toContain("showStageReview = true");
    expect(lifeExperienceDetailSource).toContain("LifeExperienceStageReviewPage(");
    for (const label of ["我的回忆", "我的想法＆感受", "后来回看", "时间会带来新的理解", "收藏", "时间轴定位", "导出/分享", "更多"]) {
      expect(lifeExperienceStageReviewSource).toContain(`Text("${label}")`);
    }
    expect(lifeExperienceStageReviewSource).toContain("Text(record.thoughts)");
    expect(lifeExperienceStageReviewSource).toContain("Text(record.retrospective)");
    expect(lifeExperienceStageReviewSource).toContain("Text(record.retrospectiveDate)");
    expect(lifeExperienceStageReviewSource).toContain("PhotosPicker(selection:");
    expect(lifeExperienceStageReviewSource).toContain("store.mediaURL(relativePath:");
    expect(lifeExperienceStageReviewSource).toContain("store.toggleFavorite");
    expect(lifeExperienceStageReviewSource).toContain("store.addSupplement");
    expect(lifeExperienceStageReviewSource).toContain("store.update");
    expect(lifeExperienceStageReviewSource).toContain("store.delete");
    expect(lifeExperienceStageReviewSource).toContain("ShareLink(");
    expect(lifeExperienceStageReviewSource).toContain("onLocateTimeline(record.id)");
    expect(lifeExperienceStageReviewSource).toContain("safeBottom");
    expect(lifeExperienceStageReviewSource).toContain(".padding(.bottom, safeBottom +");
  });

  it("removes a memory photo through the persistent store", () => {
    expect(lifeExperienceStageReviewSource).toContain("@State private var pendingRemovalAttachmentID: String?");
    expect(lifeExperienceStageReviewSource).toContain('Image(systemName: "xmark")');
    expect(lifeExperienceStageReviewSource).toContain('alert("确认移除这张照片？"');
    expect(lifeExperienceStageReviewSource).toContain(
      "store.removeAttachment(recordID: record.id, attachmentID: attachmentID)",
    );
  });

  it("locates a stage review back on its timeline row", () => {
    expect(stableLifeTrackPageSource).toContain("@State private var locatedExperienceID: String?");
    expect(stableLifeTrackPageSource).toContain("ScrollViewReader { proxy in");
    expect(stableLifeTrackPageSource).toContain("proxy.scrollTo(locatedID, anchor: .center)");
    expect(stableLifeTrackPageSource).toContain(".id(entry.id)");
    expect(stableLifeTrackPageSource).toContain("locatedExperienceID == entry.id");
    expect(stableLifeTrackPageSource).toContain("onLocateTimeline: locateExperienceOnTimeline");
  });

  it("keeps detail persistence behind the store and repository", () => {
    expect(lifeExperienceStoreSource).toContain("LifeExperienceRepositoryProtocol");
    expect(lifeExperienceRepositorySource).toContain("Application Support");
    expect(lifeExperienceRepositorySource).toContain("records.json");
    expect(lifeExperienceRepositorySource).toContain("options: .atomic");
    expect(lifeExperienceDetailSource).not.toContain("UserDefaults.standard");
    expect(lifeExperienceDetailSource).not.toContain("JSONEncoder()");
    expect(lifeExperienceDetailSource).not.toContain("FileManager.default");
  });

  it("uses the requested image assets for the redesigned life track page", () => {
    expect(overviewSource).toContain("private enum MyWorldLifeTrackUI");
    expect(overviewSource).toContain("static let refW: CGFloat = 853");
    expect(overviewSource).toContain("static let refH: CGFloat = 1844");
    for (const asset of requestedAssets) {
      expect(overviewSource).toContain(`Image("${asset}")`);
    }
  });

  it("uses the plain 105fa beach header with SwiftUI life track title copy", () => {
    expect(stableLifeTrackTopBarSource).toContain('Image("105fa")');
    expect(stableLifeTrackTopBarSource).toContain(".scaledToFill()");
    expect(stableLifeTrackTopBarSource).toContain('Text("人生轨迹")');
    expect(stableLifeTrackTopBarSource).toContain(".font(.system(size: 30 * s, weight: .black))");
    expect(stableLifeTrackTopBarSource).toContain(".foregroundStyle(MyWorldLifeTrackUI.ink)");
    expect(stableLifeTrackTopBarSource).toContain('Text("记录时间，记录你的人生旅程")');
    expect(stableLifeTrackTopBarSource).not.toContain('Image("bc16")');
    expect(stableLifeTrackTopBarSource).not.toContain('Text("沿着时间，记录你的人生旅程")');
    expect(stableLifeTrackTopBarSource).not.toContain(".font(.system(size: 52 * s, weight: .black))");
    expect(stableLifeTrackTopBarSource).not.toContain(".font(.system(size: 34 * s, weight: .black))");
  });

  it("uses a smaller stable life track typography scale", () => {
    expect(stableLifeTrackTopBarSource).toContain(".font(.system(size: 30 * s, weight: .black))");
    expect(stableLifeTrackTopBarSource).toContain(".font(.system(size: 13 * s, weight: .medium))");
    expect(stableLifeTrackPageSource).toContain(".font(.system(size: 18 * s, weight: .black))");
    expect(stableLifeTrackPageSource).toContain(".font(.system(size: 22 * s, weight: .black))");
    expect(stableLifeTrackPageSource).toContain(".font(.system(size: 19 * s, weight: .black))");
    expect(stableLifeTrackPageSource).toContain(".font(.system(size: 14 * s, weight: .black))");
    expect(stableLifeTrackPageSource).toContain(".font(.system(size: 10 * s, weight: .medium))");
    expect(stableLifeTrackPageSource).toContain(".font(.system(size: 9 * s, weight: .bold))");
    expect(stableLifeTrackPageSource).not.toContain(".font(.system(size: 25 * s, weight: .black))");
    expect(stableLifeTrackPageSource).not.toContain(".font(.system(size: 21 * s, weight: .black))");
    expect(stableLifeTrackPageSource).not.toContain(".font(.system(size: 16 * s, weight: .black))");
  });

  it("lowers the stable life track title while lifting the overview and timeline into one screen", () => {
    expect(stableLifeTrackTopBarSource).toContain(".frame(height: 176 * s + safeTop)");
    expect(stableLifeTrackTopBarSource).toContain(".position(x: 196.5 * s, y: safeTop + 88 * s)");
    expect(stableLifeTrackPageSource).toContain("lifeTrackOverview(scale: s)\n                            .padding(.top, geo.safeAreaInsets.top + 184 * s)");
    expect(stableLifeTrackPageSource).toContain("lifeTrackTimeline(scale: s)\n                            .padding(.top, 18 * s)");
  });

  it("wires the stable life track search and add-node header buttons", () => {
    expect(stableLifeTrackPageSource).toContain("@State private var showStableLifeTrackSearch = false");
    expect(stableLifeTrackPageSource).toContain("@State private var stableLifeTrackSearchText = \"\"");
    expect(stableLifeTrackPageSource).toContain("@State private var showAddLifeNodeSheet = false");
    expect(stableLifeTrackTopBarSource).toContain("Button(action: { showStableLifeTrackSearch = true })");
    expect(stableLifeTrackTopBarSource).toContain("Button(action: { showAddLifeNodeSheet = true })");
    expect(stableLifeTrackPageSource).toContain("stableLifeTrackSearchBar(scale: s)");
    // Keep the search bar clear of the notch and stop keyboard avoidance from shifting the page.
    expect(stableLifeTrackPageSource).toContain(".position(x: w / 2, y: max(geo.safeAreaInsets.top, 54) + 100 * s)");
    expect(stableLifeTrackPageSource).toContain(".ignoresSafeArea(.keyboard)");
    expect(stableLifeTrackPageSource).toContain("TextField(\"搜索人生节点、事件、年份\", text: $stableLifeTrackSearchText)");
    expect(stableLifeTrackPageSource).toContain("private var filteredStableLifeRecords: [StableLifeRecord]");
    expect(stableLifeTrackPageSource).toContain("ForEach(filteredStableLifeRecords)");
    expect(stableLifeTrackPageSource).toContain("Text(\"没有找到匹配的人生节点\")");
    expect(stableLifeTrackPageSource).toContain("addLifeNodeSheet(scale: s, width: w, height: h)");
    expect(stableLifeTrackPageSource).toContain("Text(\"新增人生节点\")");
    expect(stableLifeTrackPageSource).toContain("addLifeNodeOption(emoji: \"⭐\", title: \"重要人生事件\", subtitle: \"记录改变你的重要经历\", scale: s)");
    expect(stableLifeTrackPageSource).toContain("addLifeNodeOption(emoji: \"🔄\", title: \"人生转折点\", subtitle: \"记录方向改变的关键时刻\", scale: s)");
    expect(stableLifeTrackPageSource).toContain("addLifeNodeOption(emoji: \"📌\", title: \"手动添加节点\", subtitle: \"自由记录任意人生节点\", scale: s)");
  });

  it("supports tap/swipe/long-press management on stable life track records", () => {
    // 点击=查看详情（默认展开）
    expect(stableLifeTrackPageSource).toContain("Button(action: { toggleStableRecordDetail(record.id) })");
    // 左滑编辑已移除，编辑入口在详情面板头部
    expect(stableLifeTrackPageSource).not.toContain("DragGesture");
    expect(stableLifeTrackPageSource).not.toContain("swipedRecordID");
    expect(stableLifeTrackPageSource).toContain("Button(action: { beginEditingRecord(record.id) })");
    expect(stableLifeTrackPageSource).toContain('Image(systemName: "pencil")');
    // 编辑内容覆盖标题事件、小字内容、详情页展开内容
    expect(stableLifeTrackPageSource).toContain('("标题事件", $editDraftTitle)');
    expect(stableLifeTrackPageSource).toContain('("小字内容", $editDraftSubtitle)');
    expect(stableLifeTrackPageSource).toContain('("年份", $editDraftYear)');
    expect(stableLifeTrackPageSource).toContain('("日期", $editDraftDate)');
    expect(stableLifeTrackPageSource).toContain('("详情标题", $editDraftDetailTitle)');
    expect(stableLifeTrackPageSource).toContain('("事件", $editDraftEvent)');
    expect(stableLifeTrackPageSource).toContain('("当时想法", $editDraftThought)');
    expect(stableLifeTrackPageSource).toContain('("我的选择", $editDraftChoice)');
    expect(stableLifeTrackPageSource).toContain('("后来理解", $editDraftLater)');
    expect(stableLifeTrackPageSource).toContain('("形成的身份", $editDraftIdentity)');
    expect(stableLifeTrackPageSource).toContain('("留下的作品", $editDraftWorks)');
    expect(stableLifeTrackPageSource).toContain("apply(editDraftEvent) { stableLifeRecords[index].event = $0 }");
    // 长按弹窗已按需求移除
    expect(stableLifeTrackPageSource).not.toContain("LongPressGesture");
    expect(stableLifeTrackPageSource).not.toContain("confirmationDialog");
    expect(stableLifeTrackPageSource).not.toContain("managedRecordID");
    // 完整经历进入全屏年份经历页（复刻参考稿）
    expect(stableLifeTrackPageSource).toContain('Text("完整经历")');
    expect(stableLifeTrackPageSource).toContain("Button(action: { fullExperienceRecordID = record.id })");
    expect(stableLifeTrackPageSource).toContain("fullExperiencePage(record: fullRecord, scale: s, width: w, height: h, safeTop: fullExperienceSafeTop, safeBottom: geo.safeAreaInsets.bottom)");
    expect(stableLifeTrackPageSource).toContain('fullExperienceTab("时间线", scale: s)');
    expect(stableLifeTrackPageSource).toContain('fullExperienceTab("阶段总结", scale: s)');
    expect(stableLifeTrackPageSource).toContain('Text("2001 - 2023")');
    expect(lifeExperienceRecordSource).toContain('title: "来到这个世界"');
    expect(lifeExperienceRecordSource).toContain('title: "第一次有记忆"');
    expect(lifeExperienceRecordSource).toContain('title: "小学阶段"');
    expect(lifeExperienceRecordSource).toContain('title: "青春的开始"');
    expect(lifeExperienceRecordSource).toContain('title: "考上大学"');
    expect(stableLifeTrackPageSource).toContain('Text("添加年份经历")');
    expect(lifeExperienceDetailSource).toContain('systemImage: "square.and.arrow.up"');
    expect(lifeExperienceDetailSource).toContain('roundButton("ellipsis", scale: s)');
    // 删除入口在详情页，需要二次确认
    expect(stableLifeTrackPageSource).toContain('"确认删除该人生节点？"');
    expect(stableLifeTrackPageSource).toContain('Button("删除", role: .destructive) { confirmDeleteRecord() }');
    expect(stableLifeTrackPageSource).toContain("Button(action: { pendingDeleteRecordID = record.id })");
    // 记录集合可变，支持编辑/删除
    expect(stableLifeTrackPageSource).toContain("@State private var stableLifeRecords: [StableLifeRecord] = MyWorldLifeTrackStablePage.defaultStableLifeRecords");
    expect(stableLifeTrackPageSource).toContain("private func saveEditedRecord()");
    expect(stableLifeTrackPageSource).toContain("stableLifeRecords.removeAll { $0.id == id }");
    expect(stableLifeTrackPageSource).toContain("editLifeNodeSheet(scale: s, width: w, height: h)");
  });

  it("expands stable timeline records with independent multi-open detail panels", () => {
    expect(stableLifeTrackPageSource).toContain("@State private var expandedRecordIDs: Set<String> = []");
    expect(stableLifeTrackPageSource).toContain("toggleStableRecordDetail");
    expect(stableLifeTrackPageSource).toContain("stableLifeNodeDetail");
    expect(stableLifeTrackPageSource).toContain('label: "事件"');
    expect(stableLifeTrackPageSource).toContain('label: "当时想法"');
    expect(stableLifeTrackPageSource).toContain('label: "我的选择"');
    expect(stableLifeTrackPageSource).toContain('label: "后来理解"');
    expect(stableLifeTrackPageSource).toContain('label: "形成的身份"');
    expect(stableLifeTrackPageSource).toContain('label: "留下的作品"');
    expect(stableLifeTrackPageSource).not.toContain("chevron.up");
    expect(stableLifeTrackPageSource).toContain("expandedRecordIDs.contains");
    expect(stableLifeTrackPageSource).not.toMatch(/@State private var expandedRecordID: String\?/);
  });

  it("uses the clean reference-style life track background", () => {
    expect(lifeTrackBackgroundSource).toContain("LinearGradient(");
    expect(lifeTrackBackgroundSource).toContain("Color(red: 0.80, green: 0.92, blue: 0.98)");
    expect(lifeTrackBackgroundSource).toContain("Color(red: 0.985, green: 0.975, blue: 0.945)");
    expect(lifeTrackBackgroundSource).not.toContain("Image(\"07d4\")");
    expect(lifeTrackBackgroundSource).not.toContain("lifeTrackDrawnBeachBackground(scale: s, width: width, height: height)");
    expect(lifeTrackBackgroundSource).not.toContain("Image(\"916d\")");
    expect(lifeTrackBackgroundSource).not.toContain("Image(\"77bb\")");
    expect(lifeTrackBackgroundSource).not.toContain("Image(\"1f5\")");
    expect(lifeTrackBackgroundSource).not.toContain("Image(\"0c9f\")");
  });

  it("recreates the redesigned life track content", () => {
    expect(overviewSource).toContain("private struct MyWorldLifeTrackPage: View");
    expect(overviewSource).toContain("@State private var expandedLifeNodeYear: String? = nil");
    expect(lifeTrackPageSource).toContain("lifeTrackHeroAsset(scale: s)");
    expect(lifeTrackPageSource).toContain("newHeaderChrome(scale: s)");
    expect(lifeTrackPageSource).not.toContain("newHeroTitle(scale: s)");
    expect(lifeTrackPageSource).toContain("topChromeCroppedImage(\"bc16\", width: 853 * s, height: heroHeight, topCrop: 0 * s)");
    expect(lifeTrackPageSource).not.toContain("topChromeCroppedImage(\"3b06\", width: 853 * s");
    expect(lifeTrackPageSource).not.toContain("topChromeCroppedImage(\"ab00\", width: 853 * s");
    expect(lifeTrackPageSource).toContain(".position(x: 426.5 * s, y: heroHeight / 2 + heroTopInset)");
    expect(overviewSource).toContain("Text(\"人生轨迹\")");
    expect(overviewSource).toContain("Text(\"沿着时间，记录你的人生旅程\")");
    expect(overviewSource).toContain("Text(\"人生概览\")");
    expect(overviewSource).toContain("newStatCell(icon: \"calendar\", value: \"25\", label: \"人生年数\"");
    expect(overviewSource).toContain("newStatCell(icon: \"flag\", value: \"28\", label: \"重要事件\"");
    expect(overviewSource).toContain("newStatCell(icon: \"arrow.triangle.branch\", value: \"5\", label: \"人生转折点\"");
    expect(overviewSource).toContain("newStatCell(icon: \"chart.bar\", value: \"3\", label: \"重要成就\"");
    expect(lifeTrackPageSource).not.toContain("label: \"记录事件\"");
    expect(lifeTrackPageSource).not.toContain("label: \"人生阶段\"");
    expect(lifeTrackPageSource).not.toContain("label: \"重要时刻\"");
    expect(lifeTrackPageSource).not.toContain("label: \"人生主题\"");
    expect(overviewSource).toContain("Text(\"人生时间线\")");
    expect(overviewSource).toContain("Text(\"筛选\")");
    expect(overviewSource).toContain("lifeNodeCard(year: \"2001\", phase: \"出生\", image: \"6eb\", title: \"出生于江西\", subtitle: \"在充满烟火气的小城里\"");
    expect(overviewSource).toContain("lifeNodeCard(year: \"2023\", phase: \"22岁\", image: \"517f\", title: \"考上大学\", subtitle: \"开启了全新生活的新篇章\"");
    expect(overviewSource).toContain("lifeNodeCard(year: \"2023\", phase: \"22岁末\", image: \"e8e\", title: \"第一次独自旅行\", subtitle: \"重新认识了自己和世界\"");
    expect(overviewSource).toContain("lifeNodeCard(year: \"2024\", phase: \"23岁初\", image: \"3642\", title: \"开始工作\", subtitle: \"步入社会，全新起点\"");
    expect(overviewSource).toContain("lifeNodeCard(year: \"2025\", phase: \"24岁初\", image: \"d874\", title: \"开始做自己的产品\"");
    expect(overviewSource).toContain("action: { toggleLifeNodeDetail(\"2001\") })");
    expect(overviewSource).toContain("action: { toggleLifeNodeDetail(\"2023-school\") })");
    expect(overviewSource).toContain("action: { toggleLifeNodeDetail(\"2023\") })");
    expect(overviewSource).toContain("action: { toggleLifeNodeDetail(\"2024\") })");
    expect(overviewSource).toContain("action: { toggleLifeNodeDetail(\"2025\") })");
    expect(lifeTrackPageSource).not.toContain("newFloatingActionButton(scale: s)");
    expect(lifeTrackPageSource).toContain("newBottomNav(scale: s)");
  });

  it("uses larger readable typography for life timeline node content", () => {
    expect(timelineRowSource).toContain(".font(.system(size: 30 * s, weight: .black))");
    expect(timelineRowSource).toContain(".font(.system(size: 22 * s, weight: .medium))");
    expect(timelineRowSource).toContain(".font(.system(size: 18 * s, weight: .bold))");
    expect(timelineRowSource).toContain(".font(.system(size: 21 * s, weight: .medium))");
    expect(timelineYearColumnSource).toContain(".font(.system(size: 31 * s, weight: .black))");
    expect(timelineYearColumnSource).toContain(".font(.system(size: 20 * s, weight: .bold))");
    expect(expandedNodeSource).toContain(".font(.system(size: 30 * s, weight: .black))");
    expect(expandedNodeSource).toContain(".font(.system(size: 22 * s, weight: .medium))");
    expect(expandedNodeSource).toContain(".font(.system(size: 18 * s, weight: .bold))");
    expect(expandedNodeSource).toContain(".font(.system(size: 21 * s, weight: .medium))");
  });

  it("opens the requested life record library page from the record button", () => {
    expect(overviewSource).toContain("@State private var showLifeRecordPage = false");
    expect(overviewSource).toContain("if showLifeRecordPage {");
    expect(overviewSource).toContain("MyWorldLifeRecordPage(\n                        onBack: { showLifeRecordPage = false },");
    expect(overviewSource).toContain("lifeTrackNavItem(asset: \"abd4e\", title: \"人生记录\", selected: false, scale: s, action: { showLifeRecordPage = true })");
    expect(overviewSource).toContain("private struct MyWorldLifeRecordPage: View");
    expect(recordPageSource).toContain("recordLibraryBackground(scale: s, width: w, height: h, verticalOffset: recordHeaderVerticalOffset)");
    expect(recordPageSource).toContain("topChromeCroppedImage(\"39f1\", width: width, height: width * 790 / 1991, topCrop: 0)");
    expect(recordPageSource).not.toContain("Image(\"8f82\")");
    expect(recordPageSource).not.toContain("Image(\"3b0\")");
    expect(recordPageSource).toContain(".frame(width: width, height: height, alignment: .top)");
    expect(recordPageSource).not.toContain(".frame(width: 853 * s, height: 284 * s)");
    expect(recordPageSource).toContain("Color(red: 0.985, green: 0.975, blue: 0.945)");
    expect(recordPageSource).not.toContain("Image(\"07d4\")");
    expect(recordPageSource).not.toContain("Image(\"0c9f\")");
    expect(recordPageSource).not.toContain("recordLibraryHeader(scale: s)");
    expect(recordPageSource).not.toContain("private func recordLibraryHeader");
    expect(recordPageSource).not.toContain("Text(\"人生记录库\")");
    expect(recordPageSource).not.toContain("Text(\"记录每一个瞬间，见证成长的足迹\")");
    expect(recordPageSource).toContain("recordLibraryBackButton(scale: s, action: onBack)");
    expect(recordLibraryBackSource).toContain("Button(action: action)");
    expect(recordLibraryBackSource).toContain("Color.clear");
    expect(recordLibraryBackSource).not.toContain("Image(systemName: \"chevron.left\")");
    expect(recordLibraryBackSource).toContain(".frame(width: max(44, 72 * s), height: max(44, 72 * s))");
    expect(recordLibraryBackSource).toContain(".contentShape(Circle())");
    expect(recordLibraryBackSource).toContain(".accessibilityLabel(\"返回\")");
    expect(recordPageSource).toContain("Text(\"今天想记录什么？\")");
    expect(recordPageSource).toContain("recordLibraryType(icon: \"star.bubble\", title: \"人生节点\"");
    expect(recordPageSource).toContain("recordLibraryType(icon: \"lightbulb\", title: \"思想变化\"");
    expect(recordPageSource).toContain("recordLibraryType(icon: \"safari\", title: \"关键选择\"");
    expect(recordPageSource).toContain("recordLibraryType(icon: \"person.2\", title: \"重要关系\"");
    expect(recordPageSource).toContain("recordLibraryType(icon: \"trophy\", title: \"人生作品\"");
  });

  it("opens a record type sheet from the life record library plus button", () => {
    expect(recordPageSource).toContain("@State private var showRecordTypeSheet = false");
    expect(recordLibraryPlusSource).toContain("Button(action: { showRecordTypeSheet = true })");
    expect(recordPageSource).toContain("recordLibraryTopRightPlusButton(scale: s)");
    expect(recordPageSource).toContain(".position(x: w - max(72 * s, geo.safeAreaInsets.trailing + 58 * s), y: max(94 * s, geo.safeAreaInsets.top + 72 * s) + recordHeaderVerticalOffset)");
    expect(recordPageSource).toContain(".zIndex(70)");
    expect(recordPageSource).toContain(".allowsHitTesting(true)");
    expect(recordPageSource).toContain("private func recordLibraryTopRightPlusButton(scale s: CGFloat) -> some View");
    expect(recordLibraryPlusSource).toContain("Color.clear");
    expect(recordLibraryPlusSource).not.toContain("Image(systemName: \"plus\")");
    expect(recordLibraryPlusSource).toContain(".accessibilityLabel(\"新增记录\")");
    expect(recordPageSource).not.toContain(".position(x: 734 * s, y: 122 * s)");
    expect(recordPageSource).toContain("if showRecordTypeSheet {");
    expect(recordPageSource).toContain("recordTypeSheet(scale: s)");
    expect(recordPageSource).toContain("Text(\"今天想记录什么？\")");
    expect(recordPageSource).toContain("recordTypeSheetOption(icon: \"star.fill\", title: \"人生节点\", subtitle: \"记录改变你的重要经历\"");
    expect(recordPageSource).toContain("recordTypeSheetOption(icon: \"lightbulb.fill\", title: \"思想变化\", subtitle: \"记录你改变的想法\"");
    expect(recordPageSource).toContain("recordTypeSheetOption(icon: \"safari.fill\", title: \"关键选择\", subtitle: \"记录影响方向的决定\"");
    expect(recordPageSource).toContain("recordTypeSheetOption(icon: \"person.2.fill\", title: \"重要关系\", subtitle: \"记录影响你的人\"");
    expect(recordPageSource).toContain("recordTypeSheetOption(icon: \"trophy.fill\", title: \"人生作品\", subtitle: \"记录你留下的东西\"");
  });

  it("lowers the whole record-library header area without moving the bottom navigation", () => {
    expect(recordPageSource).toContain("let recordHeaderVerticalOffset = 140 * s");
    expect(recordPageSource).toContain('topChromeCroppedImage("39f1", width: width, height: width * 790 / 1991, topCrop: 0)');
    expect(recordPageSource).not.toContain('topChromeCroppedImage("39f1", width: width, height: width * 790 / 1991, topCrop: 132 * s)');
    expect(recordPageSource).toContain("let recordContentAdditionalOffset = 50 * s");
    expect(recordPageSource).toContain("recordLibraryBackground(scale: s, width: w, height: h, verticalOffset: recordHeaderVerticalOffset)");
    expect(recordPageSource).toContain(".offset(y: verticalOffset)");
    expect(recordPageSource).toContain(".offset(x: ox, y: oy + recordHeaderVerticalOffset + recordContentAdditionalOffset)");
    expect(recordPageSource).toContain("y: max(94 * s, geo.safeAreaInsets.top + 72 * s) + recordHeaderVerticalOffset");
    expect(recordPageSource).toContain(".frame(width: 853 * s, height: 1844 * s + recordHeaderVerticalOffset + recordContentAdditionalOffset)");

    const bottomNavCall = recordPageSource.match(/recordLibraryBottomNav\(scale: s\)[\s\S]*?\.allowsHitTesting\(true\)/)?.[0] ?? "";
    expect(bottomNavCall).not.toContain("recordHeaderVerticalOffset");
  });

  it("fills the status-bar gap with the sampled island sky blue", () => {
    expect(recordPageSource).toContain("let islandSkyBlue = Color(red: 0.852, green: 0.928, blue: 0.982)");
    expect(recordPageSource).toContain(".fill(islandSkyBlue)");
    expect(recordPageSource).toContain(".frame(width: width, height: verticalOffset + 4 * s)");
  });

  it("opens the life archive page from archive navigation and recreates the requested archive design", () => {
    expect(lifeTrackPageSource).toContain("@State private var showLifeArchivePage = false");
    expect(lifeTrackPageSource).toContain("if showLifeArchivePage {");
    expect(lifeTrackPageSource).toContain("MyWorldLifeArchivePage(");
    expect(lifeTrackPageSource).toContain("onBack: { showLifeArchivePage = false }");
    expect(lifeTrackPageSource).toContain("onOpenTrack: { showLifeArchivePage = false }");
    expect(overviewSource).toContain("lifeTrackNavItem(asset: \"0256\", title: \"人生档案\", selected: false, scale: s, action: { showLifeArchivePage = true })");
    expect(recordPageSource).toContain("recordLibraryNavItem(asset: \"0256\", title: \"人生档案\", selected: false, scale: s, action: { showLifeArchivePage = true })");
    expect(archivePageSource).toContain("private struct MyWorldLifeArchivePage: View");
    expect(archivePageSource).toContain("Color.white.ignoresSafeArea()");
    expect(archivePageSource).not.toContain("Image(\"0c9f\")");
    expect(archivePageSource).not.toContain("Image(\"07d4\")");
    expect(archivePageSource).not.toContain("Text(\"记录现在的自己，沉淀一生的价值\")");
    expect(archivePageSource).toContain("Text(\"切换视图\")");
    expect(archivePageSource).toContain("archiveSegment(title: \"状态档案\", subtitle: \"现在的我\", selected: true");
    expect(archivePageSource).toContain("archiveSegment(title: \"沉淀档案\", subtitle: \"留下的我\", selected: false");
    expect(archivePageSource).toContain("Text(\"Teofilia\")");
    expect(archivePageSource).toContain("Text(\"25 岁  ·  创造者探索阶段\")");
    expect(archivePageSource).toContain("Text(\"中国 · 深圳\")");
    expect(archivePageSource).toContain("Text(\"创造有价值的产品，帮助更多人活出自己的人生。\")");
    expect(archivePageSource).toContain("archiveRow(icon: \"🏆\", title: \"我的事业\", subtitle: \"创造产品，影响世界\", value: \"RMP Life OS\"");
    expect(archivePageSource).toContain("archiveRow(icon: \"wallet.pass.fill\", title: \"我的资产\", subtitle: \"财富 · 能力 · 资源\", value: \"3 项资产\"");
    expect(archivePageSource).toContain("archiveRow(icon: \"heart.fill\", title: \"我的关系\", subtitle: \"家人 · 朋友 · 伙伴\", value: \"12 位重要人物\"");
    expect(archivePageSource).toContain("archiveRow(icon: \"star.fill\", title: \"我的信念\", subtitle: \"价值观 · 人生原则\", value: \"6 个核心信念\"");
    expect(archivePageSource).toContain("archiveRow(icon: \"safari.fill\", title: \"我的未来\", subtitle: \"规划 · 目标 · 愿景\", value: \"5/10 年规划\"");
    expect(archivePageSource).toContain("archiveRow(icon: \"book.fill\", title: \"人生轨迹\", subtitle: \"我的人生时间线\", value: \"查看全部轨迹\"");
    expect(archivePageSource).toContain("Text(\"人生数据概览\")");
    expect(archivePageSource).toContain("archiveDataMetric(label: \"记录天数\", value: \"429 天\"");
    expect(archivePageSource).toContain("archiveDataMetric(label: \"记录节点\", value: \"156 个\"");
    expect(archivePageSource).toContain("archiveDataMetric(label: \"总字数\", value: \"128,560\"");
    expect(archivePageSource).toContain("archiveDataMetric(label: \"图片/文件\", value: \"1,268 个\"");
  });

  it("adds a lower compact black life archive title with a switch-view button while keeping every overview module in one screen", () => {
    expect(archivePageSource).toContain("archiveTitle(scale: s)");
    expect(archivePageSource).toContain("private func archiveTitle(scale s: CGFloat) -> some View");
    expect(archivePageSource).toContain("Text(\"人生档案\")");
    expect(archivePageSource).toContain(".foregroundStyle(Color.black)");
    expect(archivePageSource).toContain("Button(action: { showArchiveStatusDetailPage = true })");
    expect(archivePageSource).toContain("Text(\"切换视图\")");
    expect(archivePageSource).toContain("archiveSegments(scale: s)");
    expect(archivePageSource).toContain(".position(x: 375 * s, y: 120 * s)");
    expect(archivePageSource).toContain(".position(x: 375 * s, y: 200 * s)");
    expect(archivePageSource).toContain(".position(x: 375 * s, y: 366 * s)");
    expect(archivePageSource).toContain(".position(x: 375 * s, y: 892 * s)");
    expect(archivePageSource).toContain(".position(x: 375 * s, y: 1388 * s)");
    expect(archivePageSource).toContain(".foregroundStyle(selected ? Color.white : Color.black.opacity(0.82))");
    expect(archivePageSource).toContain(".fill(Color.white.opacity(0.92))");
    expect(archivePageSource).toContain(".fill(Color.white.opacity(0.96))");
    expect(archivePageSource).toContain("let navBottomPadding = max(18 * s, geo.safeAreaInsets.bottom + 8 * s)");
    expect(archivePageSource).toContain("archiveBottomNav(scale: s)");
    expect(archivePageSource).toContain(".position(x: w / 2, y: h - navBottomPadding - 62 * s)");
    expect(archivePageSource).toContain("archiveNavItem(asset: \"7a74\", title: \"人生轨迹\", selected: false, scale: s, action: onOpenTrack)");
    expect(archivePageSource).toContain("archiveNavItem(asset: \"abd4e\", title: \"人生记录\", selected: false, scale: s, action: onOpenRecord)");
    expect(archivePageSource).toContain("archiveNavItem(asset: \"0b0\", title: \"AI洞察\", selected: false");
    expect(archivePageSource).toContain("archiveNavItem(asset: \"0256\", title: \"人生档案\", selected: true");
  });

  it("returns to the life track root when opening archive from records and tapping the life track tab", () => {
    expect(archivePageSource).toContain("let onOpenTrack: () -> Void");
    expect(archivePageSource).toContain("let onOpenRecord: () -> Void");
    expect(recordPageSource).toContain("MyWorldLifeArchivePage(\n                        onBack: { showLifeArchivePage = false },\n                        onOpenTrack: {\n                            showLifeArchivePage = false\n                            onBack()\n                        },\n                        onOpenRecord: { showLifeArchivePage = false },\n                        onOpenAIInsight: onOpenAIInsight\n                    )");
    expect(overviewSource).toContain("onOpenRecord: {\n                            showLifeArchivePage = false\n                            showLifeRecordPage = true\n                        }");
    expect(archivePageSource).toContain("archiveNavItem(asset: \"7a74\", title: \"人生轨迹\", selected: false, scale: s, action: onOpenTrack)");
    expect(archivePageSource).toContain("onOpenTrack: onOpenTrack");
  });

  it("removes the archive status bar and keeps all archive modules visible in one screen", () => {
    expect(archivePageSource).not.toContain("archiveStatusBar(scale: s)");
    expect(archivePageSource).not.toContain("private func archiveStatusBar");
    expect(archivePageSource).not.toContain("Text(\"9:41\")");
    expect(archivePageSource).not.toContain("Image(systemName: \"wifi\")");
    expect(archivePageSource).toContain("archiveProfileCard(scale: s)");
    expect(archivePageSource).toContain(".position(x: 375 * s, y: 366 * s)");
    expect(archivePageSource).toContain("archiveRows(scale: s)");
    expect(archivePageSource).toContain(".position(x: 375 * s, y: 892 * s)");
    expect(archivePageSource).toContain("VStack(spacing: 22 * s)");
    expect(archivePageSource).toContain(".frame(width: 704 * s, height: 112 * s)");
    expect(archivePageSource).not.toContain(".frame(width: 704 * s, height: 88 * s)");
    expect(archivePageSource).toContain(".position(x: 375 * s, y: 1388 * s)");
  });

  it("opens the status archive detail page from the status archive segment", () => {
    expect(archivePageSource).toContain("@State private var showArchiveStatusDetailPage = false");
    expect(archivePageSource).toContain("if showArchiveStatusDetailPage {");
    expect(archivePageSource).toContain("MyWorldLifeArchiveStatusPage(");
    expect(archivePageSource).toContain("archiveSegment(title: \"状态档案\", subtitle: \"现在的我\", selected: true, icon: \"person.fill\", scale: s, action: { showArchiveStatusDetailPage = true })");
    expect(archivePageSource).toContain("onSwitch: openArchiveOverviewFromStatusSwitch");
    expect(archivePageSource).toContain("private func openArchiveOverviewFromStatusSwitch()");
    expect(archivePageSource).toContain("showArchiveStatusDetailPage = false");
    expect(archivePageSource).toContain("showArchiveSedimentDetailPage = false");
    expect(archiveStatusPageSource).toContain(".contentShape(Rectangle())");
    expect(archiveStatusPageSource).toContain(".allowsHitTesting(true)");
    expect(archiveStatusPageSource).toContain(".zIndex(200)");
    expect(archiveStatusPageSource).toContain("private struct MyWorldLifeArchiveStatusPage: View");
    expect(archiveStatusPageSource).toContain("Text(\"现在的我\")");
    expect(archiveStatusPageSource).toContain("Text(\"你正在书写的人生篇章\")");
    expect(archiveStatusPageSource).toContain("Text(\"编辑总览\")");
    expect(archiveStatusPageSource).toContain("archiveStatusInfoCard(title: \"基本信息\"");
    expect(archiveStatusPageSource).toContain("archiveStatusInfoCard(title: \"我的事业\"");
    expect(archiveStatusPageSource).toContain("archiveStatusDonutCard(title: \"我的资产\"");
    expect(archiveStatusPageSource).toContain("archiveStatusInfoCard(title: \"我的关系\"");
    expect(archiveStatusPageSource).toContain("archiveStatusInfoCard(title: \"我的信念\"");
    expect(archiveStatusPageSource).toContain("archiveStatusInfoCard(title: \"我的未来\"");
    expect(archiveStatusPageSource).not.toContain("Text(\"人生状态指数\")");
    expect(archiveStatusPageSource).not.toContain("archiveStatusMetric(label: \"能量值\", value: \"82/100\"");
    expect(archiveStatusPageSource).not.toContain("archiveStatusMetric(label: \"成长值\", value: \"75/100\"");
    expect(archiveStatusPageSource).not.toContain("archiveStatusMetric(label: \"幸福值\", value: \"70/100\"");
    expect(archiveStatusPageSource).not.toContain("archiveStatusMetric(label: \"意义值\", value: \"88/100\"");
  });

  it("wires the status detail switch-view button to return to the archive overview page", () => {
    expect(archiveStatusPageSource).toContain("private func archiveStatusTopBar(scale s: CGFloat) -> some View");
    expect(archiveStatusPageSource).toContain("Button(action: onSwitch)");
    expect(archiveStatusPageSource).toContain("Text(\"切换视图\")");
    expect(archivePageSource).toContain("archiveProfileCard(scale: s)");
    expect(archivePageSource).toContain("archiveRows(scale: s)");
    expect(archivePageSource).toContain("archiveDataPanel(scale: s)");
  });

  it("keeps the status detail back button above the scroll view hit layer", () => {
    expect(archiveStatusPageSource).toContain("ZStack(alignment: .topLeading) {\n                ScrollView(.vertical, showsIndicators: false)");
    expect(archiveStatusPageSource).toContain("archiveStatusTopBar(scale: s)\n                    .position(x: w / 2, y: max(112 * s, geo.safeAreaInsets.top + 68 * s))\n                    .zIndex(500)\n                    .allowsHitTesting(true)");
    expect(archiveStatusPageSource).toContain("Button(action: onBack)");
    expect(archiveStatusPageSource).toContain(".contentShape(Rectangle())");
    expect(archiveStatusPageSource).toContain(".frame(width: 704 * s, height: 82 * s)");
    expect(archiveStatusPageSource).toContain(".frame(width: 74 * s, height: 74 * s)");
    expect(archiveStatusPageSource).toContain(".frame(width: 164 * s, height: 62 * s)");
    expect(archiveStatusPageSource).toContain(".background(Color.white.opacity(0.001))");
  });

  it("keeps the status detail sediment segment above the scroll view hit layer", () => {
    expect(archiveStatusPageSource).toContain("let contentTop = max(0, oy)");
    expect(archiveStatusPageSource).toContain(".offset(x: ox, y: contentTop)");
    expect(archiveStatusPageSource).toContain("archiveStatusSegments(scale: s)\n                    .position(x: w / 2, y: contentTop + 205 * s)\n                    .zIndex(450)\n                    .allowsHitTesting(true)");
    expect(archiveStatusPageSource).toContain("archiveStatusSegment(title: \"沉淀档案\", subtitle: \"留下的我\", selected: false, icon: \"star.fill\", scale: s, action: onOpenSediment)");
  });

  it("opens the sediment archive page from switch view and restores the compact sediment overview", () => {
    expect(archivePageSource).toContain("@State private var showArchiveSedimentDetailPage = false");
    expect(archivePageSource).toContain("if showArchiveSedimentDetailPage {");
    expect(archivePageSource).toContain("MyWorldLifeArchiveSedimentPage(");
    expect(archivePageSource).toContain("Button(action: { showArchiveStatusDetailPage = true })");
    expect(archivePageSource).toContain("onOpenStatus: {");
    expect(archivePageSource).toContain("showArchiveSedimentDetailPage = false");
    expect(archivePageSource).toContain("showArchiveStatusDetailPage = true");
    expect(archivePageSource).toContain("archiveSegment(title: \"沉淀档案\", subtitle: \"留下的我\", selected: false, icon: \"star.fill\", scale: s, action: { showArchiveSedimentDetailPage = true })");
    expect(archiveStatusPageSource).toContain("archiveStatusSegment(title: \"沉淀档案\", subtitle: \"留下的我\", selected: false, icon: \"star.fill\", scale: s, action: onOpenSediment)");
    expect(archivePageSource).toContain("onOpenSediment: {\n                    showArchiveStatusDetailPage = false\n                    showArchiveSedimentDetailPage = true\n                }");
    expect(archiveSedimentPageSource).toContain("private struct MyWorldLifeArchiveSedimentPage: View");
    expect(archiveSedimentPageSource).toContain("let onOpenStatus: () -> Void");
    expect(archiveSedimentPageSource).toContain("Text(\"人生档案\")");
    expect(archiveSedimentPageSource).toContain("sedimentSegment(title: \"沉淀档案\", subtitle: \"留下的我\", selected: true");
    expect(archiveSedimentPageSource).toContain("Text(\"切换视图\")");
    expect(archiveSedimentPageSource).toContain("sedimentCategoryTabs(scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentHeroBanner(scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentAssetOverview(height: assetModuleHeight, scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentRecentItems(height: recentModuleHeight, scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentBottomNav(scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentCategoryTab(title: \"全部档案\", value: \"286\"");
    expect(archiveSedimentPageSource).toContain("sedimentCategoryTab(title: \"人生里程碑\", value: \"68\"");
    expect(archiveSedimentPageSource).toContain("sedimentAssetCard(asset: \"4045\", title: \"人生作品\"");
    expect(archiveSedimentPageSource).toContain("sedimentAssetCard(asset: \"d9b4\", title: \"人生成就\"");
    expect(archiveSedimentPageSource).toContain("sedimentAssetCard(asset: \"cebc\", title: \"人生经验库\"");
    expect(archiveSedimentPageSource).toContain("sedimentAssetCard(asset: \"df44\", title: \"我的方法论\"");
    expect(archiveSedimentPageSource).toContain("sedimentAssetCard(asset: \"a954\", title: \"我的收藏\"");
    expect(archiveSedimentPageSource).toContain("sedimentAssetCard(asset: \"f0b0\", title: \"人生影响\"");
    expect(archiveSedimentPageSource).toContain("value: \"28 个作品\"");
    expect(archiveSedimentPageSource).toContain("sedimentRecentRow(asset: \"4045\", badge: \"新作品\", title: \"RMP Life OS 2.0 版本上线\"");
    expect(archiveSedimentPageSource).toContain("sedimentRecentRow(asset: \"d9b4\", badge: \"新成就\", title: \"连续开发 120 天\"");
    expect(archiveSedimentPageSource).toContain("sedimentRecentRow(asset: \"cebc\", badge: \"新经验\", title: \"先验证，再创造\"");
    expect(archiveSedimentPageSource).toContain(".frame(width: 704 * s, height: 124 * s)");
    expect(archiveSedimentPageSource).toContain("VStack(spacing: 7 * s)");
    expect(archiveSedimentPageSource).toContain(".frame(width: 42 * s, height: 42 * s)");
    expect(archiveSedimentPageSource).toContain(".font(.system(size: 22 * s, weight: .black))");
    expect(archiveSedimentPageSource).toContain(".frame(width: 176 * s, height: 96 * s)");
    expect(archiveSedimentPageSource).toContain("Image(asset)");
    expect(archiveSedimentPageSource).not.toContain("private func sedimentAssetCard(icon:");
    expect(archiveSedimentPageSource).not.toContain("private func sedimentRecentRow(icon:");
    expect(archiveSedimentPageSource).toContain("let textScale = contentScale * 0.86");
    expect(archiveSedimentPageSource).toContain(".font(.system(size: 18 * s * textScale, weight: .black))");
    expect(archiveSedimentPageSource).toContain(".font(.system(size: 13 * s * textScale, weight: .semibold))");
    expect(archiveSedimentPageSource).toContain(".font(.system(size: 19 * s * textScale, weight: .black))");
    expect(archiveSedimentPageSource).toContain(".font(.system(size: 12 * s * textScale, weight: .black))");
    expect(archiveSedimentPageSource).toContain(".font(.system(size: 14 * s * textScale, weight: .semibold))");
    expect(archiveSedimentPageSource).toContain("let sedimentModuleGap = 18 * s");
    expect(archiveSedimentPageSource).toContain("let segmentCenterY = titleCenterY + 26 * s + sedimentModuleGap + 43 * s");
    expect(archiveSedimentPageSource).toContain("let categoryCenterY = segmentCenterY + 43 * s + sedimentModuleGap + 43 * s");
    expect(archiveSedimentPageSource).toContain("let heroCenterY = categoryCenterY + 43 * s + sedimentModuleGap + 90 * s");
    expect(archiveSedimentPageSource).toContain("let heroBottomY = heroCenterY + 90 * s");
    expect(archiveSedimentPageSource).toContain("let availableModuleHeight = max(610 * s, bottomNavTopY - heroBottomY - 3 * sedimentModuleGap)");
    expect(archiveSedimentPageSource).toContain("let assetModuleHeight = availableModuleHeight * 0.54");
    expect(archiveSedimentPageSource).toContain("let recentModuleHeight = availableModuleHeight - assetModuleHeight");
    expect(archiveSedimentPageSource).toContain("let assetCenterY = heroBottomY + sedimentModuleGap + assetModuleHeight / 2");
    expect(archiveSedimentPageSource).toContain("let recentCenterY = assetCenterY + assetModuleHeight / 2 + sedimentModuleGap + recentModuleHeight / 2");
    expect(archiveSedimentPageSource).toContain(".position(x: 375 * s, y: segmentCenterY)");
    expect(archiveSedimentPageSource).toContain(".position(x: 375 * s, y: categoryCenterY)");
    expect(archiveSedimentPageSource).toContain(".position(x: 375 * s, y: heroCenterY)");
    expect(archiveSedimentPageSource).toContain(".position(x: 375 * s, y: assetCenterY)");
    expect(archiveSedimentPageSource).toContain(".position(x: 375 * s, y: recentCenterY)");
    expect(archiveSedimentPageSource).not.toContain("sedimentTwoColumnGrid(scale: s)");
    expect(archiveSedimentPageSource).not.toContain("sedimentArchiveTimeline(scale: s)");
    expect(archiveSedimentPageSource).not.toContain("sedimentArchiveBottomNav(scale: s)");
  });

  it("keeps the compact sediment overview and switches into the full sediment board", () => {
    expect(archiveSedimentPageSource).toContain("@State private var showSedimentBoardPage = false");
    expect(archiveSedimentPageSource).toContain("MyWorldLifeArchiveSedimentBoardPage(");
    expect(archiveSedimentPageSource).toContain("private struct MyWorldLifeArchiveSedimentBoardPage: View");
    expect(archiveSedimentPageSource).not.toContain("sedimentBoardBottomNav(scale: s)");
    expect(archiveSedimentPageSource).not.toContain("private func sedimentBoardBottomNav");
    expect(archiveSedimentPageSource).not.toContain("private func sedimentBoardNavItem");
    expect(archiveSedimentPageSource).not.toContain("sedimentBoardTimeline(scale: s)");
    expect(archiveSedimentPageSource).not.toContain("private func sedimentBoardTimeline");
    expect(archiveSedimentPageSource).not.toContain("Text(\"人生档案时间轴\")");
    expect(archiveSedimentPageSource).not.toContain("sedimentBoardQuote(scale: s)");
    expect(archiveSedimentPageSource).not.toContain("private func sedimentBoardQuote");
    expect(archiveSedimentPageSource).not.toContain("你无法回到过去");
    expect(archiveSedimentPageSource).toContain("sedimentHeroBanner(scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentAssetOverview(height: assetModuleHeight, scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentRecentItems(height: recentModuleHeight, scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardTopBar(scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardSegments(scale: s)");
    expect(archiveSedimentPageSource).toContain(".position(x: 426.5 * s, y: 128 * s)");
    expect(archiveSedimentPageSource).toContain(".position(x: 426.5 * s, y: 228 * s)");
    expect(archiveSedimentPageSource).toContain(".position(x: 426.5 * s, y: 376 * s)");
    expect(archiveSedimentPageSource).toContain(".font(.system(size: 42 * s * sedimentBoardTextScale, weight: .black))");
    expect(archiveSedimentPageSource).toContain(".frame(width: 704 * s, height: 96 * s)");
    expect(archiveSedimentPageSource).toContain(".font(.system(size: 24 * s * sedimentBoardTextScale, weight: .black))");
    expect(archiveSedimentPageSource).toContain(".font(.system(size: 19 * s * sedimentBoardTextScale, weight: .semibold))");
    expect(archiveSedimentPageSource).toContain(".frame(width: 784 * s, height: 170 * s)");
    expect(archiveSedimentPageSource).toContain(".font(.system(size: 28 * s, weight: .bold))");
    expect(archiveSedimentPageSource).toContain(".frame(width: 54 * s, height: 54 * s)");
    expect(archiveSedimentPageSource).toContain(".font(.system(size: 26 * s * sedimentBoardTextScale, weight: .black))");
    expect(archiveSedimentPageSource).toContain(".frame(width: 383 * s, height: 360 * s, alignment: .topLeading)");
    expect(archiveSedimentPageSource).toContain("Button(action: onBack)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardSegment(title: \"状态档案\", subtitle: \"现在的我\", selected: false");
    expect(archiveSedimentPageSource).toContain("sedimentBoardSegment(title: \"沉淀档案\", subtitle: \"留下的我\", selected: true");
    expect(archiveSedimentPageSource).not.toContain("Text(\"Life Archive\")");
    expect(archiveSedimentPageSource).not.toContain("Text(\"时间轴视图\")");
    expect(archiveSedimentPageSource).not.toContain("Text(\"新增内容\")");
  });

  it("starts the full sediment board empty and keeps every module addable", () => {
    expect(archiveSedimentPageSource).toContain("@State private var sedimentBoardItems: [SedimentBoardSectionKind: [SedimentBoardItem]] = [:]");
    expect(archiveSedimentPageSource).toContain("@State private var activeAddSection: SedimentBoardSectionKind?");
    expect(archiveSedimentPageSource).toContain(".sheet(item: $activeAddSection)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardSection(.achievement, scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardSection(.works, scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardSection(.experience, scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardSection(.methods, scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardSection(.influence, scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardSection(.collection, scale: s)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardStat(icon: \"trophy.fill\", title: \"人生成就\", value: sedimentBoardCountText(.achievement)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardStat(icon: \"paperplane.fill\", title: \"我的作品\", value: sedimentBoardCountText(.works)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardStat(icon: \"book.fill\", title: \"经验总结\", value: sedimentBoardCountText(.experience)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardStat(icon: \"wrench.and.screwdriver.fill\", title: \"方法体系\", value: sedimentBoardCountText(.methods)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardStat(icon: \"heart.fill\", title: \"影响他人\", value: sedimentBoardCountText(.influence)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardStat(icon: \"photo.on.rectangle\", title: \"我的收藏\", value: sedimentBoardCountText(.collection)");
    expect(archiveSedimentPageSource).toContain("private func sedimentBoardCountText(_ section: SedimentBoardSectionKind) -> String");
    expect(archiveSedimentPageSource).toContain("let rows = sedimentBoardItems[section, default: []]");
    expect(archiveSedimentPageSource).toContain("if rows.isEmpty");
    expect(archiveSedimentPageSource).toContain("Text(\"暂无内容\")");
    expect(archiveSedimentPageSource).toContain("Button(action: { beginAdding(to: section) })");
    expect(archiveSedimentPageSource).toContain("private func addSedimentBoardItem(to section: SedimentBoardSectionKind)");
    expect(archiveSedimentPageSource).toContain("sedimentBoardItems[section, default: []].append");
    expect(archiveSedimentPageSource).not.toContain("独立开发 RMP Life OS 上线");
    expect(archiveSedimentPageSource).not.toContain("RMP Life OS 用户突破 1000");
    expect(archiveSedimentPageSource).not.toContain("产品设计方法");
    expect(archiveSedimentPageSource).not.toContain("ForEach([\"77bb\", \"51a\", \"07d4\", \"0c9f\", \"724c\", \"ed66\"]");
  });

  it("aligns archive overview typography with the status detail reading scale", () => {
    expect(archivePageSource).toContain('Text("人生档案")\n                .font(.system(size: 31 * s, weight: .black))');
    expect(archivePageSource).toContain('Text("切换视图")\n                            .font(.system(size: 21 * s, weight: .bold))');
    expect(archivePageSource).toContain('Text("Teofilia")\n                            .font(.system(size: 27 * s, weight: .black))');
    expect(archivePageSource).toContain('.font(.system(size: 22 * s, weight: .semibold))');
    expect(archivePageSource).toContain('.font(.system(size: 27 * s, weight: .black))');
    expect(archivePageSource).toContain('.font(.system(size: 25 * s, weight: .black))');
  });

  it("enlarges the status archive page and removes the bottom status index panel", () => {
    expect(archiveStatusPageSource).toContain("let canvasH = 1600 * s");
    expect(archiveStatusPageSource).toContain("archiveStatusCards(scale: s)");
    expect(archiveStatusPageSource).toContain(".position(x: 375 * s, y: 1040 * s)");
    expect(archiveStatusPageSource).not.toContain("archiveStatusIndexPanel(scale: s)");
    expect(archiveStatusPageSource).not.toContain("private func archiveStatusIndexPanel");
    expect(archiveStatusPageSource).not.toContain("private func archiveStatusMetric");
    expect(archiveStatusPageSource).toContain(".font(.system(size: 44 * s, weight: .black))");
    expect(archiveStatusPageSource).toContain(".font(.system(size: 29 * s, weight: .bold))");
    expect(archiveStatusPageSource).toContain(".font(.system(size: 27 * s, weight: .black))");
    expect(archiveStatusPageSource).toContain(".font(.system(size: 23 * s, weight: .bold))");
    expect(archiveStatusPageSource).toContain(".font(.system(size: 25 * s, weight: .bold))");
    expect(archiveStatusPageSource).toContain(".font(.system(size: 25 * s, weight: .black))");
    expect(archiveStatusPageSource).toContain(".font(.system(size: 22 * s, weight: .bold))");
    expect(archiveStatusPageSource).toContain(".font(.system(size: 22 * s, weight: .black))");
    expect(archiveStatusPageSource).toContain(".padding(.top, 6 * s)");
    expect(archiveStatusPageSource).toContain(".frame(width: 341 * s, height: 332 * s, alignment: .topLeading)");
    expect(archiveStatusPageSource).not.toContain(".frame(width: 341 * s, height: 304 * s, alignment: .topLeading)");
  });

  it("pixel-matches the requested life record library structure", () => {
    expect(recordPageSource).toContain("let s = min(w / 853, h / 1844)");
    expect(recordPageSource).toContain(".frame(width: 853 * s, height: 1844 * s + recordHeaderVerticalOffset + recordContentAdditionalOffset)");
    expect(recordPageSource).toContain("recordLibraryStatus(label: \"记录天数\", value: \"429\", unit: \"天\"");
    expect(recordPageSource).toContain("recordLibraryStatus(label: \"记录数量\", value: \"1,268\", unit: \"条\"");
    expect(recordPageSource).toContain("recordLibraryStatus(label: \"人生阶段\", value: \"探索期\", unit: \"\"");
    expect(recordPageSource).toContain("recordLibraryStatus(label: \"最近记录\", value: \"今天\", unit: \"\"");
    expect(recordPageSource).toContain("Text(\"记录分类\")");
    expect(recordPageSource).toContain("recordCategory(icon: \"rectangle.stack\", title: \"全部记录\", count: \"1,268\"");
    expect(recordPageSource).toContain("recordCategory(icon: \"star.bubble\", title: \"人生节点\", count: \"268\"");
    expect(recordPageSource).toContain("recordCategory(icon: \"lightbulb\", title: \"思想变化\", count: \"356\"");
    expect(recordPageSource).toContain("recordCategory(icon: \"safari\", title: \"关键选择\", count: \"187\"");
    expect(recordPageSource).toContain("recordCategory(icon: \"person.2\", title: \"重要关系\", count: \"213\"");
    expect(recordPageSource).toContain("recordCategory(icon: \"trophy\", title: \"人生作品\", count: \"244\"");
    expect(recordPageSource).toContain("Text(\"时间视图\")");
    expect(recordPageSource).toContain("recordViewMode(icon: \"point.3.connected.trianglepath.dotted\", title: \"时间线\", mode: .timeline, selected: selectedRecordViewMode == .timeline");
    expect(recordPageSource).toContain("recordViewMode(icon: \"calendar\", title: \"月视图\", mode: .month, selected: selectedRecordViewMode == .month");
    expect(recordPageSource).toContain("recordViewMode(icon: \"map\", title: \"地图视图\", mode: .map, selected: selectedRecordViewMode == .map");
    expect(recordPageSource).not.toContain("recordTypePicker");
    expect(recordPageSource).not.toContain("recordTypeOption");
  });

  it("keeps the record library tall with consistent gaps between every module", () => {
    expect(recordPageSource).toContain("let recordModuleGap = 34 * s");
    expect(recordPageSource).toContain("let recordTypePanelHeight = 326 * s");
    expect(recordPageSource).toContain("let recordStatsHeight = 146 * s");
    expect(recordPageSource).toContain("let recordCategoryHeight = 514 * s");
    expect(recordPageSource).toContain("let recordViewHeight = 214 * s");
    expect(recordPageSource).toContain("let recordTypePanelY = 314 * s");
    expect(recordPageSource).toContain("let recordStatsY = recordTypePanelY + recordTypePanelHeight / 2 + recordModuleGap + recordStatsHeight / 2");
    expect(recordPageSource).toContain("let recordCategoryY = recordStatsY + recordStatsHeight / 2 + recordModuleGap + recordCategoryHeight / 2");
    expect(recordPageSource).toContain("let recordViewY = recordCategoryY + recordCategoryHeight / 2 + recordModuleGap + recordViewHeight / 2");
    expect(recordPageSource).toContain(".position(x: 426.5 * s, y: recordTypePanelY)");
    expect(recordPageSource).toContain(".position(x: 426.5 * s, y: recordStatsY)");
    expect(recordPageSource).toContain(".position(x: 426.5 * s, y: recordCategoryY)");
    expect(recordPageSource).toContain(".position(x: 426.5 * s, y: recordViewY)");
    expect(recordPageSource).toContain(".frame(width: 760 * s, height: recordTypePanelHeight, alignment: .topLeading)");
    expect(recordPageSource).toContain(".frame(width: 760 * s, height: recordStatsHeight)");
    expect(recordPageSource).toContain(".frame(width: 760 * s, height: recordCategoryHeight, alignment: .topLeading)");
    expect(recordPageSource).toContain(".frame(width: 760 * s, height: recordViewHeight, alignment: .topLeading)");
    expect(recordPageSource).toContain(".foregroundStyle(Color.white)");
    expect(recordPageSource).toContain("let navBottomPadding = max(18 * s, geo.safeAreaInsets.bottom + 8 * s)");
    expect(recordPageSource).toContain("recordLibraryBottomNav(scale: s)");
    expect(recordPageSource).toContain(".position(x: w / 2, y: h - navBottomPadding - 62 * s)");
    expect(recordPageSource).toContain(".zIndex(50)");
    expect(recordPageSource).toContain(".allowsHitTesting(true)");
    expect(recordPageSource).toContain(".contentShape(Rectangle())");
    expect(recordPageSource).toContain("recordLibraryNavItem(asset: \"7a74\", title: \"人生轨迹\", selected: false, scale: s, action: onBack)");
    expect(recordPageSource).toContain("recordLibraryNavItem(asset: \"abd4e\", title: \"人生记录\", selected: true");
    expect(recordPageSource).not.toContain("recordWhiteCard(cornerRadius: 3, scale: s)");
  });

  it("uses consistent larger bottom navigation icons and labels on life track, record, and archive pages", () => {
    expect(bottomNavSource).toContain(".frame(width: 58 * s, height: 58 * s)");
    expect(bottomNavSource).toContain(".font(.system(size: 25 * s, weight: selected ? .black : .semibold))");
    expect(bottomNavSource).toContain(".frame(width: 132 * s, height: 98 * s)");
    expect(bottomNavSource).not.toContain(".frame(width: 42 * s, height: 42 * s)");
    expect(bottomNavSource).not.toContain(".font(.system(size: 20 * s, weight: selected ? .black : .medium))");
    expect(recordPageSource).toContain(".frame(width: 58 * s, height: 58 * s)");
    expect(recordPageSource).toContain(".font(.system(size: 25 * s, weight: selected ? .black : .semibold))");
    expect(recordPageSource).toContain(".frame(width: 132 * s, height: 98 * s)");
    expect(recordPageSource).not.toContain(".frame(width: 45 * s, height: 45 * s)");
    expect(recordPageSource).not.toContain(".font(.system(size: 20 * s, weight: selected ? .black : .semibold))");
    expect(archivePageSource).toContain(".frame(width: 42 * s, height: 42 * s)");
    expect(archivePageSource).toContain(".font(.system(size: 22 * s, weight: .black))");
    expect(archivePageSource).not.toContain(".frame(width: 27 * s, height: 27 * s)");
    expect(archivePageSource).not.toContain(".font(.system(size: 17 * s, weight: .black))");
  });

  it("removes the duplicate hand-drawn status bar and keeps record stats inside the card", () => {
    expect(recordPageSource).not.toContain("recordStatusBar(scale: s)");
    expect(recordPageSource).not.toContain("private func recordStatusBar");
    expect(recordPageSource).toContain(".frame(width: 760 * s, height: recordStatsHeight)");
    expect(recordPageSource).toContain("let recordStatsHeight = 146 * s");
    expect(recordPageSource).toContain(".frame(width: 174 * s, height: 98 * s, alignment: .leading)");
    expect(recordPageSource).toContain(".padding(.leading, 14 * s)");
    expect(recordPageSource).not.toContain(".frame(width: 188 * s, height: 112 * s, alignment: .leading)");
    expect(recordPageSource).not.toContain(".padding(.leading, 24 * s)");
  });

  it("keeps time view unselected by default and enters the timeline page only after selection", () => {
    expect(recordPageSource).toContain("@State private var selectedRecordViewMode: RecordViewMode? = nil");
    expect(recordPageSource).toContain("@State private var showRecordTimelinePage = false");
    expect(recordPageSource).toContain("if showRecordTimelinePage {");
    expect(recordPageSource).toContain("MyWorldRecordTimelinePage(onBack: { showRecordTimelinePage = false })");
    expect(recordPageSource).toContain("recordViewMode(icon: \"point.3.connected.trianglepath.dotted\", title: \"时间线\", mode: .timeline, selected: selectedRecordViewMode == .timeline");
    expect(recordPageSource).toContain("recordViewEnterButton(enabled: selectedRecordViewMode == .timeline, scale: s)");
    expect(recordPageSource).toContain("selectedRecordViewMode = mode");
    expect(recordPageSource).toContain("guard selectedRecordViewMode == .timeline else { return }");
    expect(recordPageSource).not.toContain("recordViewMode(icon: \"point.3.connected.trianglepath.dotted\", title: \"时间线\", selected: true");
  });

  it("recreates the record timeline page from the requested reference", () => {
    expect(recordTimelinePageSource).toContain("private struct MyWorldRecordTimelinePage: View");
    expect(recordTimelinePageSource).toContain("@State private var showRecordTypeSheet = false");
    expect(recordTimelinePageSource).toContain("Color(red: 0.985, green: 0.975, blue: 0.945)");
    expect(recordTimelinePageSource).not.toContain("Image(\"51a\")");
    expect(recordTimelinePageSource).toContain("let timelineTopOffset = max(120 * s, geo.safeAreaInsets.top + 60 * s)");
    expect(recordTimelinePageSource).toContain("let addButtonBottomPadding = max(30 * s, geo.safeAreaInsets.bottom + 24 * s)");
    expect(recordTimelinePageSource).toContain("ScrollView(.vertical, showsIndicators: false)");
    expect(recordTimelinePageSource).toContain(".frame(width: canvasW, height: 2360 * s, alignment: .topLeading)");
    expect(recordTimelinePageSource).toContain(".padding(.top, max(0, oy) + timelineTopOffset)");
    expect(recordTimelinePageSource).toContain("timelineCenteredSearchButton(scale: s)");
    expect(recordTimelinePageSource).toContain(".position(x: w / 2, y: chromeTopY)");
    expect(recordTimelinePageSource).toContain("timelineInlineBackButton(scale: s, action: onBack)");
    expect(recordTimelinePageSource).not.toContain("timelineBackButton(scale: s, action: onBack)");
    expect(recordTimelinePageSource).not.toContain("timelineSearchButton(scale: s)");
    expect(recordTimelinePageSource).toContain(".contentShape(Rectangle())");
    expect(recordTimelinePageSource).toContain(".allowsHitTesting(true)");
    expect(recordTimelinePageSource).toContain(".zIndex(60)");
    expect(recordTimelinePageSource).toContain("recordTimelineAddButton(scale: s)");
    expect(recordTimelinePageSource).toContain("recordTimelineTypeSheet(scale: s)");
    expect(recordTimelinePageSource).toContain("timelineTab(\"全部\", selected: selectedTimelineCategory == \"全部\"");
    expect(recordTimelinePageSource).toContain("timelineTab(\"人生节点\", selected: selectedTimelineCategory == \"人生节点\"");
    expect(recordTimelinePageSource).toContain("timelineTab(\"思想变化\", selected: selectedTimelineCategory == \"思想变化\"");
    expect(recordTimelinePageSource).toContain("timelineTab(\"关键选择\", selected: selectedTimelineCategory == \"关键选择\"");
    expect(recordTimelinePageSource).toContain("timelineTab(\"重要关系\", selected: selectedTimelineCategory == \"重要关系\"");
    expect(recordTimelinePageSource).toContain("timelineTab(\"人生作品\", selected: selectedTimelineCategory == \"人生作品\"");
    expect(recordTimelinePageSource).toContain("date: \"12/15\\n周日\"");
    expect(recordTimelinePageSource).toContain("title: \"RMP Life OS 上线第一个版本\"");
    expect(recordTimelinePageSource).toContain("date: \"11/28\\n周四\"");
    expect(recordTimelinePageSource).toContain("title: \"关于长期主义的新思考\"");
    expect(recordTimelinePageSource).toContain("date: \"10/15\\n周六\"");
    expect(recordTimelinePageSource).toContain("title: \"决定全职投入 RMP 项目\"");
    expect(recordTimelinePageSource).toContain("date: \"12/31\\n周日\"");
    expect(recordTimelinePageSource).toContain("title: \"和老朋友的深度对话\"");
    expect(recordTimelinePageSource).toContain("Text(\"2024年\")");
    expect(recordTimelinePageSource).toContain("Text(\"2023年\")");
    expect(recordTimelinePageSource).not.toContain(".fill(Color.white.opacity(0.92))");
    expect(recordTimelinePageSource).not.toContain(".frame(width: 1160 * s, height: 2100 * s)");
    expect(recordTimelinePageSource).toContain("Text(\"今天想记录什么？\")");
    expect(recordTimelinePageSource).toContain(".font(.system(size: 38 * s, weight: selected ? .black : .black))");
    expect(recordTimelinePageSource).toContain(".frame(width: 820 * s)");
    expect(recordTimelinePageSource).toContain(".frame(width: 724 * s, height: 112 * s)");
    expect(recordTimelinePageSource).toContain("recordTypeSheetOption(icon: \"star.fill\", title: \"人生节点\", subtitle: \"记录改变你的重要经历\"");
    expect(recordTimelinePageSource).toContain("recordTypeSheetOption(icon: \"lightbulb.fill\", title: \"思想变化\", subtitle: \"记录你改变的想法\"");
    expect(recordTimelinePageSource).toContain("recordTypeSheetOption(icon: \"safari.fill\", title: \"关键选择\", subtitle: \"记录影响方向的决定\"");
    expect(recordTimelinePageSource).toContain("recordTypeSheetOption(icon: \"person.2.fill\", title: \"重要关系\", subtitle: \"记录影响你的人\"");
    expect(recordTimelinePageSource).toContain("recordTypeSheetOption(icon: \"trophy.fill\", title: \"人生作品\", subtitle: \"记录你留下的东西\"");
    expect(recordTimelinePageSource).not.toContain("timelineTopChrome(scale: s)");
    expect(recordTimelinePageSource).not.toContain("timelineSearchChrome(scale: s)");
    expect(recordTimelinePageSource).not.toContain("recordTimelineBottomNav(scale: s)");
    expect(recordTimelinePageSource).not.toContain("private func recordTimelineBottomNav");
  });

  it("moves timeline back into tabs and centers search at the top", () => {
    const tabsSource = recordTimelinePageSource.match(/private func timelineTabs[\s\S]*?private func timelineTab/)?.[0] ?? "";
    expect(tabsSource).toContain("timelineInlineBackButton(scale: s, action: onBack)");
    expect(tabsSource.indexOf("timelineInlineBackButton(scale: s, action: onBack)")).toBeLessThan(tabsSource.indexOf("timelineTab(\"全部\""));
    expect(recordTimelinePageSource).toContain("private func timelineCenteredSearchButton(scale s: CGFloat) -> some View");
    expect(recordTimelinePageSource).toContain("Image(systemName: \"magnifyingglass\")");
    expect(recordTimelinePageSource).not.toContain("private func timelineBackButton");
    expect(recordTimelinePageSource).not.toContain("private func timelineSearchButton");
    expect(recordTimelinePageSource).not.toContain("private func timelineCircleControl");
  });

  it("keeps record timeline controls tappable and makes search interactive", () => {
    expect(recordTimelinePageSource).toContain("@State private var showTimelineSearch = false");
    expect(recordTimelinePageSource).toContain("timelineInlineBackButton(scale: s, action: onBack)");
    expect(recordTimelinePageSource).toContain("timelineCenteredSearchButton(scale: s)");
    expect(recordTimelinePageSource).toContain(".position(x: w / 2, y: chromeTopY)");
    expect(recordTimelinePageSource).not.toContain(".position(x: max(74 * s, geo.safeAreaInsets.leading + 50 * s), y: chromeTopY)");
    expect(recordTimelinePageSource).not.toContain(".position(x: w - max(74 * s, geo.safeAreaInsets.trailing + 50 * s), y: chromeTopY)");
    expect(recordTimelinePageSource).toContain(".zIndex(200)");
    expect(recordTimelinePageSource).toContain(".frame(width: max(118 * s, 64), height: max(118 * s, 64))");
    expect(recordTimelinePageSource).toContain("Button(action: action)");
    expect(recordTimelinePageSource).toContain("Button(action: { showTimelineSearch = true })");
    expect(recordTimelinePageSource).toContain("if showTimelineSearch {");
    expect(recordTimelinePageSource).toContain("recordTimelineSearchOverlay(scale: s)");
    expect(recordTimelinePageSource).toContain(".zIndex(190)");
    expect(recordTimelinePageSource).toContain("TextField(\"搜索记录标题、内容、标签\", text: $timelineSearchText)");
    expect(recordTimelinePageSource).not.toContain("timelineTopControls(scale: s, onBack: onBack)");
    expect(recordTimelinePageSource).not.toContain("private func timelineTopControls");
  });

  it("makes timeline category tabs selectable, readable, and keeps header controls above content", () => {
    expect(recordTimelinePageSource).toContain("@State private var selectedTimelineCategory = \"全部\"");
    expect(recordTimelinePageSource).toContain("timelineTab(\"全部\", selected: selectedTimelineCategory == \"全部\"");
    expect(recordTimelinePageSource).toContain("timelineTab(\"人生节点\", selected: selectedTimelineCategory == \"人生节点\"");
    expect(recordTimelinePageSource).toContain("Button(action: { selectedTimelineCategory = title })");
    expect(recordTimelinePageSource).toContain(".foregroundStyle(Color.black)");
    expect(recordTimelinePageSource).toContain(".fill(selected ? Color.black : Color.black.opacity(0.38))");
    expect(recordTimelinePageSource).toContain(".frame(width: 146 * s, height: 76 * s)");
    expect(recordTimelinePageSource).toContain(".lineLimit(1)");
    expect(recordTimelinePageSource).toContain(".minimumScaleFactor(0.86)");
    expect(recordTimelinePageSource).toContain(".position(x: 610 * s, y: 96 * s)");
    expect(recordTimelinePageSource).toContain("timelineInlineBackButton(scale: s, action: onBack)");
    expect(recordTimelinePageSource).toContain(".position(x: w / 2, y: chromeTopY)");
    expect(recordTimelinePageSource).toContain(".zIndex(200)");
    expect(recordTimelinePageSource).toContain(".font(.system(size: 42 * s, weight: .black))");
    expect(recordTimelinePageSource).toContain(".font(.system(size: 34 * s, weight: .bold))");
  });

  it("renders record timeline dates and category tabs in black on the light background", () => {
    const tabsSource = recordTimelinePageSource.match(/private func timelineTabs[\s\S]*?private func timelineYearLine/)?.[0] ?? "";
    const entrySource = recordTimelinePageSource.match(/private func recordTimelineEntry[\s\S]*?private func recordTimelineAddButton/)?.[0] ?? "";
    expect(tabsSource).toContain(".foregroundStyle(Color.black)");
    expect(tabsSource).toContain(".fill(selected ? Color.black : Color.black.opacity(0.38))");
    expect(entrySource).toContain(".foregroundStyle(Color.black)");
    expect(tabsSource).not.toContain(".foregroundStyle(Color.white)");
    expect(tabsSource).not.toContain(".fill(selected ? Color.white : Color.white.opacity(0.38))");
    expect(entrySource).not.toContain(".foregroundStyle(Color.white)");
  });

  it("uses one enlarged timeline title style without shrinking long titles", () => {
    expect(recordTimelinePageSource).toContain(".font(.system(size: 42 * s, weight: .black))");
    expect(recordTimelinePageSource).toContain(".lineLimit(2)");
    expect(recordTimelinePageSource).not.toContain(".minimumScaleFactor(0.82)");
    expect(recordTimelinePageSource).toContain(".font(.system(size: 34 * s, weight: .medium))");
    expect(recordTimelinePageSource).toContain(".font(.system(size: 30 * s, weight: .bold))");
  });

  it("matches the latest life track visual copy treatment", () => {
    expect(heroTitleSource).toContain(".foregroundStyle(MyWorldLifeTrackUI.ink)");
    expect(heroTitleSource).not.toContain(".foregroundStyle(Color.white)");
    expect(overviewSource).not.toContain("newHeroIsland(scale: s)");
    expect(heroTitleSource).toContain(".position(x: 426.5 * s, y: 232 * s)");
    expect(heroTitleSource).not.toContain(".position(x: 273 * s, y: 176 * s)");
    expect(overviewSource).toContain("newStatsPanel(scale: s)");
    expect(overviewSource).not.toContain("newFloatingActionButton(scale: s)");
    expect(lifeTrackPageSource).toContain("newBottomNav(scale: s)");
    expect(lifeTrackPageSource).not.toContain("Text(time)");
    expect(overviewSource).not.toContain("记录于 2025.05.12");
    expect(overviewSource).not.toContain("记录于 2025.05.10");
  });

  it("moves the life track hero and overview below the device island without covering the poster", () => {
    expect(lifeTrackPageSource).toContain(".position(x: 426.5 * s, y: heroHeight / 2 + heroTopInset)");
    expect(lifeTrackPageSource).toContain(".position(x: 426.5 * s, y: 538 * s)");
    expect(lifeTrackPageSource).toContain(".position(x: 426.5 * s, y: 714 * s)");
    expect(timelineRowSource).toContain(".position(x: 426.5 * s, y: 1186 * s)");
    expect(lifeTrackPageSource).toContain(".zIndex(3)");
    expect(lifeTrackPageSource).not.toContain("Text(\"记录新事件\")");
  });

  it("shows a back button on the life track page that returns to my world overview", () => {
    expect(headerChromeSource).toContain("lifeTrackHeaderHotspot(scale: s, action: onBack)");
    expect(headerChromeSource).toContain(".position(x: 63 * s, y: 202 * s)");
    expect(headerChromeSource).toContain("lifeTrackHeaderHotspot(scale: s, action: { showLifeTrackSearch = true })");
    expect(headerChromeSource).toContain(".position(x: 700 * s, y: 202 * s)");
    expect(headerChromeSource).toContain("lifeTrackHeaderHotspot(scale: s, action: { showLifeTrackRecordSheet = true })");
    expect(headerChromeSource).toContain(".position(x: 790 * s, y: 202 * s)");
    expect(headerChromeSource).not.toContain("newCircleButton(systemName: \"chevron.left\"");
    expect(headerChromeSource).not.toContain("newCircleButton(systemName: \"magnifyingglass\"");
    expect(headerChromeSource).not.toContain("newCircleButton(systemName: \"plus\"");
    expect(lifeTrackPageSource).toContain("newHeaderChrome(scale: s)");
    expect(lifeTrackPageSource).toContain("if showLifeTrackRecordSheet {");
    expect(lifeTrackPageSource).toContain("lifeTrackRecordSheet(scale: s)");
    expect(lifeTrackPageSource).toContain("if showLifeTrackSearch {");
    expect(lifeTrackPageSource).toContain("lifeTrackSearchOverlay(scale: s)");
  });

  it("keeps the life track page off SwiftUI ScrollView to avoid AttributeGraph loops", () => {
    expect(lifeTrackPageSource).toContain("AnyView(lifeTrackBody)");
    expect(lifeTrackPageSource).toContain("private var lifeTrackBody: some View");
    expect(lifeTrackPageSource).not.toContain("ScrollView(.vertical, showsIndicators: false)");
    expect(lifeTrackPageSource).toContain("if w <= 1 || rawH <= 1");
    expect(lifeTrackPageSource).toContain(".frame(width: canvasW, height: canvasH, alignment: .topLeading)");
    expect(lifeTrackPageSource).toContain(".contentShape(Rectangle())");
  });

  it("keeps the bottom navigation visible outside the scroll content", () => {
    expect(lifeTrackPageSource).toContain(".overlay(alignment: .bottom)");
    expect(lifeTrackPageSource).toContain("newBottomNav(scale: s)");
    expect(lifeTrackPageSource).toContain(".padding(.bottom, max(18 * s, geo.safeAreaInsets.bottom + 8 * s))");
    expect(lifeTrackPageSource).toContain("if !showLifeRecordPage && !showLifeArchivePage && !showAIInsightPage {");
    expect(bottomNavSource).not.toContain(".position(x: 426.5 * s, y: 1745 * s)");
  });

  it("removes the marked decorative content and blue button capsule", () => {
    expect(heroIslandSource).not.toContain("building.columns.fill");
    expect(heroIslandSource).not.toContain("Color.green.opacity");
    expect(heroIslandSource).not.toContain("Color.white.opacity(0.96)");
    expect(heroIslandSource).not.toContain(".blur(radius: 38 * s)");
    expect(heroIslandSource).not.toContain(".frame(width: 342 * s, height: 132 * s)");
    expect(expandedNodeSource).not.toContain("Image(\"abd4e\")");
    expect(floatingActionSource).not.toContain("Capsule()");
    expect(floatingActionSource).not.toContain("LinearGradient(colors: [Color(red: 0.38, green: 0.35, blue: 0.98)");
  });

  it("expands tapped timeline nodes into the node detail table", () => {
    expect(timelineRowSource).toContain("if expandedLifeNodeYear == \"2001\"");
    expect(timelineRowSource).toContain("if expandedLifeNodeYear == \"2023-school\"");
    expect(timelineRowSource).toContain("if expandedLifeNodeYear == \"2023\"");
    expect(timelineRowSource).toContain("if expandedLifeNodeYear == \"2024\"");
    expect(timelineRowSource).toContain("if expandedLifeNodeYear == \"2025\"");
    expect(timelineRowSource).toContain("expandedLifeNode(year: \"2023\", phase: \"22岁末\", image: \"e8e\"");
    expect(overviewSource).toContain("title: \"第一次独自旅行\"");
    expect(overviewSource).toContain("subtitle: \"重新认识了自己和世界\"");
    expect(overviewSource).toContain("Text(\"节点详情\")");
    expect(overviewSource).toContain("detailTableRow(label: \"发生了什么\"");
    expect(overviewSource).toContain("detailTableRow(label: \"当时想法\"");
    expect(overviewSource).toContain("detailTableRow(label: \"我的选择\"");
    expect(overviewSource).toContain("detailTableRow(label: \"后来影响\"");
    expect(overviewSource).toContain("detailTableRow(label: \"留下的东西\"");
    expect(overviewSource).toContain("value: \"因长期情绪低落与身心状态问题，选择退学回家休整。\"");
    expect(overviewSource).not.toContain("Text(\"事件详情\")");
    expect(overviewSource).not.toContain("Text(\"影响了 4 件后续事件\")");
    expect(overviewSource).not.toContain("Text(\"心情标签\")");
  });

  it("uses larger readable text for timeline secondary copy and node details", () => {
    expect(lifeTrackPageSource).toContain(".font(.system(size: 22 * s, weight: .medium))");
    expect(lifeTrackPageSource).toContain(".font(.system(size: 20 * s, weight: .bold))");
    expect(lifeTrackPageSource).toContain(".font(.system(size: 20 * s, weight: .black))");
    expect(lifeTrackPageSource).toContain(".minimumScaleFactor(0.82)");
    expect(lifeTrackPageSource).toContain(".fixedSize(horizontal: true, vertical: false)");
    expect(lifeTrackPageSource).toContain(".lineLimit(1)");
    expect(lifeTrackPageSource).toContain(".frame(width: 138 * s, alignment: .trailing)");
    expect(expandedNodeSource).not.toContain(".font(.system(size: 17 * s, weight: .medium))");
    expect(lifeTrackPageSource).not.toContain(".font(.system(size: 17 * s, weight: .bold))");
    expect(lifeTrackPageSource).not.toContain(".minimumScaleFactor(0.72)");
  });

  it("moves expanded timeline content below the overview panel", () => {
    expect(timelineRowSource).toContain("return ZStack(alignment: .topLeading)");
    expect(timelineRowSource).toContain(".position(x: 426.5 * s, y: 1186 * s)");
  });
});
