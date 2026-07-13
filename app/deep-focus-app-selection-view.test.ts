import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync(
  "mylifeos/mylifeos/DeepFocus/Views/DeepFocusAppSelectionView.swift",
  "utf8",
);

const viewModelSource = readFileSync(
  "mylifeos/mylifeos/DeepFocus/ViewModels/DeepFocusAppSelectionViewModel.swift",
  "utf8",
);

describe("DeepFocusAppSelectionView", () => {
  it("creates the MainActor view model before passing it to StateObject", () => {
    expect(source).toContain("let resolvedViewModel = viewModel ?? DeepFocusAppSelectionViewModel()");
    expect(source).toContain("_viewModel = StateObject(wrappedValue: resolvedViewModel)");
    expect(source).not.toContain("StateObject(wrappedValue: viewModel ?? DeepFocusAppSelectionViewModel())");
  });

  it("creates the selection store inside the MainActor view-model initializer", () => {
    expect(viewModelSource).toContain("init(store: DeepFocusSelectionStore? = nil)");
    expect(viewModelSource).toContain("let resolvedStore = store ?? DeepFocusSelectionStore()");
    expect(viewModelSource).toContain("self.store = resolvedStore");
    expect(viewModelSource).not.toContain("init(store: DeepFocusSelectionStore = DeepFocusSelectionStore())");
  });
});
