# Life Track Record Expand Design

## Goal

In the formal life-track page (`MyWorldLifeTrackStablePage`), tapping a timeline record bar expands a detail panel **directly beneath that bar**. The panel matches the reference card (title + six labeled rows). Expand and collapse are independently toggleable per record.

## Out of Scope

- `MyWorldLifeTrackPage` (legacy timeline expand)
- Persist expand state across app launches
- Real user-authored node data / backend
- Changes to overview stats, hero, or bottom nav

## Interaction

- **Multi-open:** Each record expands/collapses on its own. Opening one does **not** close others.
- **Toggle targets:**
  - Tap the whole record bar → toggle that record.
  - When expanded, tap the detail panel header chevron (↑) → collapse that record.
- **Animation:** Use a short height expand/collapse animation (`withAnimation`).

## UI

### Collapsed

Keep the existing `stableLifeNode` row: year · thumbnail · title/subtitle · tag · date.

### Expanded (below the same row)

A speech-bubble style white card:

- Top-left pointer notch toward the parent row
- Header: `detailTitle` (bold) + trailing `chevron.up`
- Inner white list with six rows: icon · label · value, light dividers between rows

**Fixed labels (order):**

1. 事件  
2. 当时想法  
3. 我的选择  
4. 后来理解  
5. 形成的身份  
6. 留下的作品  

Icons: SF Symbols approximating the reference (doc, thought/clock, pencil, lightbulb, person, book).

## Data

Local mock model per timeline node, e.g.:

| Field | Role |
| --- | --- |
| `id` | Stable unique key for expand set |
| `year`, `image`, `title`, `subtitle`, `tag`, `date` | Existing row fields |
| `detailTitle` | Expanded header (may differ from row `title`) |
| Six detail strings | Values for the six labels above |

Provide distinct mock copy for all five current nodes (出生于江西、考上大学、第一次独自旅行、开始工作、开始做自己的产品). Dropout-style sample from the reference may be used for one narrative node if it fits; do not force every node to share the same dropout text.

## State

```swift
@State private var expandedRecordIDs: Set<String> = []
```

`toggle(id)` inserts/removes `id` with animation. Timeline maps nodes and, when `expandedRecordIDs.contains(id)`, inserts the detail panel immediately under that row.

## Approach

Implement inside `MyWorldLifeTrackStablePage` only (inline helpers, no new Store). Prefer a small private model + `stableLifeNode` / `stableLifeNodeDetail` helpers over reusing legacy `expandedLifeNode` / `detailTableRow` from `MyWorldLifeTrackPage` (those use different labels and layout).

## Testing

Extend `app/my-world-life-track-route.test.ts` (or Stable-page section) to assert:

- `expandedRecordIDs` (or equivalent) exists on Stable page
- Timeline inserts detail under the tapped record bar
- Six labels match the list above
- Chevron / bar both call the same toggle
- Multi-open: expand state is a `Set` (or equivalent independent tracking), not a single optional id

## Success Criteria

1. Tap any marked record bar → detail appears under it.  
2. Tap again or tap ↑ → detail hides.  
3. Two records can be open at once.  
4. Visual structure matches the second reference image (fields + header + chevron).  
5. Source-level tests above pass.
