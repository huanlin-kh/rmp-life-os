import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it, vi } from "vitest";

import Home from "./page";

describe("Home expedition dashboard", () => {
  it("renders the expedition profile and progress summary", () => {
    render(<Home />);

    expect(screen.getByText("早上好，远征者！")).toBeInTheDocument();
    expect(screen.getByText("Lv.23")).toBeInTheDocument();
    expect(screen.getByRole("heading", { name: "RMP Life OS 上架" })).toBeInTheDocument();
    expect(screen.getByText("37%")).toBeInTheDocument();
    expect(screen.getByText("3687")).toBeInTheDocument();
    expect(screen.getByText("28")).toBeInTheDocument();
  });

  it("renders the daily report, map milestones, and primary actions", () => {
    render(<Home />);

    expect(screen.getByRole("heading", { name: "今日计划" })).toBeInTheDocument();
    expect(screen.getByRole("heading", { name: "人生路线" })).toBeInTheDocument();
    expect(screen.getByText("终极目标")).toBeInTheDocument();
    expect(screen.getByText("阶段 1")).toBeInTheDocument();
    expect(screen.getByRole("button", { name: /开始这一局/ })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: /行动卡/ })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: /深渊模式/ })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: /查看我的世界/ })).toBeInTheDocument();
    expect(screen.getByText("我的成长")).toBeInTheDocument();
  });

  it("opens the world overview when tapping view my world", async () => {
    const user = userEvent.setup();
    render(<Home />);

    await user.click(screen.getByRole("button", { name: /查看我的世界/ }));

    expect(screen.getByRole("heading", { name: "我的世界 🌴" })).toBeInTheDocument();
    expect(screen.getByText("这是你正在创造的世界")).toBeInTheDocument();
    expect(screen.getByRole("heading", { name: "今日进度" })).toBeInTheDocument();
    expect(screen.getByRole("heading", { name: "世界探索度" })).toBeInTheDocument();
    expect(screen.getByRole("button", { name: /查看世界地图/ })).toBeInTheDocument();
    expect(screen.queryByRole("button", { name: /查看人生地图/ })).not.toBeInTheDocument();
    expect(screen.getByRole("button", { name: /开始行动/ })).toBeInTheDocument();
  });

  it("extends the world background through the device safe area", async () => {
    const user = userEvent.setup();
    render(<Home />);

    await user.click(screen.getByRole("button", { name: /查看我的世界/ }));

    expect(screen.getByTestId("world-screen")).toHaveClass("overflow-hidden");
    expect(screen.getByTestId("world-artboard")).toHaveClass("min-h-[100dvh]");
    expect(screen.getByTestId("world-background-image")).toHaveClass("object-cover");
  });

  it("opens focus from the avatar and collects a glowing crystal after completion", async () => {
    const user = userEvent.setup();
    const oscillator = {
      connect: vi.fn(),
      frequency: { setValueAtTime: vi.fn(), exponentialRampToValueAtTime: vi.fn() },
      start: vi.fn(),
      stop: vi.fn(),
      type: "sine",
    };
    const gain = {
      connect: vi.fn(),
      gain: { setValueAtTime: vi.fn(), exponentialRampToValueAtTime: vi.fn() },
    };
    const audioContext = {
      currentTime: 1,
      createOscillator: vi.fn(() => oscillator),
      createGain: vi.fn(() => gain),
      destination: {},
    };
    vi.stubGlobal(
      "AudioContext",
      vi.fn(function AudioContextMock() {
        return audioContext;
      }),
    );

    render(<Home />);

    await user.click(screen.getByRole("button", { name: "进入专注页面" }));
    expect(screen.getByRole("heading", { name: "专注这一局" })).toBeInTheDocument();

    await user.click(screen.getByRole("button", { name: "完成任务" }));

    expect(screen.getByTestId("journey-avatar")).toHaveAttribute("data-motion", "walk-to-crystal");
    expect(screen.getByTestId("pickup-crystal")).toHaveAttribute("data-state", "collected");
    expect(screen.getByTestId("flying-crystal")).toHaveAttribute("data-flight", "to-action-crystals");
    expect(screen.getByText("3688")).toBeInTheDocument();
    expect(audioContext.createOscillator).toHaveBeenCalled();

    vi.unstubAllGlobals();
  });
});
