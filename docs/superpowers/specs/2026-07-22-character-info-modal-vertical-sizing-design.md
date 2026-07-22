# Character Info Modal Vertical Sizing Design

## Goal

Increase the displayed height of the character information modal while preserving its current displayed width and horizontal margins.

## Approved Design

- Keep the existing companion-menu-matched width calculation unchanged.
- Keep the horizontal scale unchanged.
- Apply a vertical display scale equal to `horizontalScale * 1.12`.
- Update the modal's outer layout frame to use the same vertical scale so SwiftUI hit testing and visual bounds remain aligned.
- Preserve all fixed-coordinate artwork, typography, module spacing, and live-data bindings.
- Apply the change only to the character page; the performance page remains unchanged.

## Verification

- A source regression test must prove the horizontal width calculation remains unchanged and the vertical multiplier is present.
- The regression test must fail before the production change and pass afterward.
- An iOS Simulator Debug build must succeed.
- A simulator screenshot must confirm that width is unchanged and height is visibly increased without clipping.

## Out of Scope

- Changing popup width or horizontal margins.
- Reflowing internal modules.
- Changing assets, text sizes, or live progress data.
- Modifying the performance record modal.
