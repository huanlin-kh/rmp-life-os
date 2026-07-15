# Life Experience Stage Review Page Design

Date: 2026-07-15
Status: Approved

## Goal

When the user taps “查看这一阶段” on a year-story detail page, open a dedicated stage review page that matches the supplied iPhone reference while continuing to read and write the same `LifeExperienceRecord` through `LifeExperienceStore`.

The page must work for the seeded 2001, 2005, 2008, 2015, and 2023 experiences. Its year, title, media, thoughts, retrospective content, and actions always follow the selected record.

## Architecture and Navigation

- Add a focused `LifeExperienceStageReviewPage` rather than embedding a second complete layout inside `LifeExperienceDetailPage`.
- Pass the active `recordID` and the existing observed `LifeExperienceStore` into the stage review page.
- `LifeExperienceDetailPage` owns a local stage-review presentation state. Tapping “查看这一阶段” opens the new page; its back button returns to the year-story detail without losing state.
- All mutations continue through `LifeExperienceStore`. The stage page must not introduce a second repository, direct file write, or UI-owned copy of persisted state.
- “时间轴定位” closes the stage page and year detail, then asks the timeline to reveal and briefly highlight the selected record.

## Visual Layout

Use a 405-point reference width and scale proportionally.

1. Respect the top safe area. Show a left back chevron, centered dynamic `年份 · 标题`, and a right ellipsis action.
2. Use a warm off-white page background and a white content surface.
3. “我的回忆” contains a horizontal media row with three square media cards and one dashed add card. User attachments appear first; year-specific existing assets fill missing slots. A play overlay and duration appear only for actual video media.
4. “我的想法＆感受” uses a pale gray-green content card with an edit pencil.
5. “后来回看” uses a pale rose content card, retrospective date, and an edit pencil.
6. “时间会带来新的理解” uses a pale blue information card and a “去补充” button that opens retrospective editing.
7. Fix a white bottom bar above the safe area with four equal actions: “收藏 / 时间轴定位 / 导出分享 / 更多”. Reserve enough scroll inset so it never covers content.

## Data Model and Migration

Extend `LifeExperienceRecord` with:

- `retrospective`: the later-life reflection shown in “后来回看”.
- `retrospectiveDate`: the display date associated with that reflection.

Seed meaningful values for all five default experiences. The custom decoder must use the matching default record when either field is absent. `LifeExperienceRepository.load()` detects legacy JSON missing these fields and atomically rewrites the migrated records. Existing titles, thoughts, supplements, attachments, and favorite state are preserved.

Media policy:

- Decode and display persisted user image attachments first.
- Fill fewer than three media slots with existing year-specific assets.
- Do not fabricate video state. Only genuine video metadata may display a play icon or duration.

## Interactions

- Back: return to the current year-story detail.
- Add memory: present `PhotosPicker`, append selected image data through the store, and refresh immediately.
- Thoughts pencil: edit `record.thoughts` and persist.
- Retrospective pencil / “去补充”: edit `retrospective` and `retrospectiveDate` and persist.
- Favorite: toggle `isFavorite`, persist, and update the icon immediately.
- Timeline location: return to the timeline, scroll the selected record into view, and briefly highlight it.
- Export/share: use the system share sheet with a textual summary containing year, title, thoughts, and retrospective.
- More: expose edit year, add memory, and delete. Deletion requires confirmation and returns to the timeline after success.
- Persistence failure: retain the visible record state supplied by the store and show the existing save error alert.

## Verification

- Contract test proves the new page route, reference labels, real actions, shared store usage, and timeline-location callback.
- Persistence test proves default retrospective data, round-trip edits, and legacy JSON migration without loss of existing user data.
- Existing year-story detail contract remains green.
- Build the iOS Debug simulator target with code signing disabled.
- The known unrelated sediment-board typography assertion remains outside this change.

## Scope

This is a Closed Beta SwiftUI UI and local-persistence change. It does not modify RMP M1–M6 frozen modules, introduce an Engine, or create a second product entry point.
