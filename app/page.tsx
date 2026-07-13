"use client";

import type { CSSProperties, ReactNode } from "react";
import { useState } from "react";
import Image from "next/image";

/** 设计稿基准宽度（iPhone 15 Pro 逻辑宽） */
const REF_W = 393;

/** 页面素材（与 iOS Assets 同名） */
const ASSETS = {
  bg: "/assets/home/0a34.png",
  avatar: "/assets/home/f4c.png",
  levelBadge: "/assets/home/e89.png",
  goldCrystal: "/assets/home/97e8.png",
  energyCrystal: "/assets/home/3c70.png",
  check: "/assets/home/9f0b.png",
  growthFlag: "/assets/home/3f30.png",
  growthShield: "/assets/home/3805.png",
  growthTarget: "/assets/home/dd01.png",
  growthChart: "/assets/home/0d4b.png",
  worldIsland: "/assets/home/ec4.png",
  actionCard: "/assets/home/ef65.png",
  abyssPortal: "/assets/home/81b8.png",
} as const;

const WORLD_ASSETS = {
  bg: "/assets/world/d0cf.png",
  map: "/assets/world/19ed.png",
} as const;

const planItems = ["完成 AI 测试用例修复", "设计关键页面 UI", "与用户访谈 1 人"];
const crystalRecords = [
  ["今日", "12 枚"],
  ["06.17", "8 枚"],
  ["06.16", "10 枚"],
  ["06.15", "7 枚"],
  ["06.14", "9 枚"],
  ["06.13", "6 枚"],
  ["06.12", "5 枚"],
];

/** 路径晶石（97e8）位置 */
const pathCrystals: Array<{ left: string; top: string; w: number; h: number }> = [
  { left: "44%", top: "68%", w: 22, h: 31 },
  { left: "52%", top: "58%", w: 18, h: 26 },
  { left: "38%", top: "50%", w: 20, h: 28 },
  { left: "58%", top: "42%", w: 16, h: 23 },
  { left: "46%", top: "34%", w: 18, h: 26 },
  { left: "62%", top: "26%", w: 14, h: 20 },
];

function playCrystalRewardSound() {
  if (typeof window === "undefined") return;

  const AudioContextConstructor =
    window.AudioContext || (window as typeof window & { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
  if (!AudioContextConstructor) return;

  const context = new AudioContextConstructor();
  const now = context.currentTime;
  [523.25, 783.99, 1046.5].forEach((frequency, index) => {
    const oscillator = context.createOscillator();
    const gain = context.createGain();
    const startAt = now + index * 0.08;

    oscillator.type = "sine";
    oscillator.frequency.setValueAtTime(frequency, startAt);
    oscillator.frequency.exponentialRampToValueAtTime(frequency * 1.35, startAt + 0.16);
    gain.gain.setValueAtTime(0.0001, startAt);
    gain.gain.exponentialRampToValueAtTime(0.18, startAt + 0.025);
    gain.gain.exponentialRampToValueAtTime(0.0001, startAt + 0.26);
    oscillator.connect(gain);
    gain.connect(context.destination);
    oscillator.start(startAt);
    oscillator.stop(startAt + 0.28);
  });
}

function StatusBar() {
  return (
    <div className="relative z-30 flex h-[47px] items-end justify-between px-[25px] pb-[6px] text-[15px] font-semibold tracking-[-0.2px] text-white">
      <span>9:41</span>
      <div className="flex items-center gap-[6px]">
        <span className="flex h-[12px] items-end gap-[2px]">
          {[4, 7, 10, 12].map((height) => (
            <span key={height} className="w-[3px] rounded-full bg-white" style={{ height }} />
          ))}
        </span>
        <span className="relative h-[12px] w-[16px]">
          <span className="absolute left-[-2px] top-[5px] h-[14px] w-[14px] rounded-full border-[2px] border-white" />
          <span className="absolute left-[6px] top-[7px] h-[4px] w-[4px] rounded-full bg-white" />
        </span>
        <span className="flex h-[12px] w-[22px] items-center rounded-[3px] border-[1.5px] border-white px-[2px]">
          <span className="h-[7px] w-full rounded-[1px] bg-white" />
        </span>
      </div>
    </div>
  );
}

function GlassCard({ children, className = "" }: { children: ReactNode; className?: string }) {
  return (
    <section
      className={`rounded-[15px] border border-white/14 bg-[#082f50]/78 shadow-[inset_0_1px_1px_rgba(255,255,255,0.22),0_12px_24px_rgba(0,11,35,0.28)] backdrop-blur-md ${className}`}
    >
      {children}
    </section>
  );
}

function AssetImg({
  src,
  w,
  h,
  className = "",
  style,
}: {
  src: string;
  w: number;
  h: number;
  className?: string;
  style?: CSSProperties;
}) {
  return (
    <Image
      src={src}
      alt=""
      aria-hidden
      width={w}
      height={h}
      className={`shrink-0 object-contain ${className}`}
      style={style}
    />
  );
}

function ResourcePill({
  icon,
  value,
  label,
}: {
  icon: ReactNode;
  value: string;
  label: string;
}) {
  return (
    <div className="flex h-[45px] min-w-[68px] items-center gap-[6px] rounded-[22px] bg-[#06233d]/82 px-[7px] shadow-[0_8px_20px_rgba(0,12,38,0.3)] backdrop-blur-md">
      {icon}
      <div className="min-w-0">
        <div className="text-[17px] font-black leading-[18px] tracking-[-0.3px]">{value}</div>
        <div className="text-[10px] font-semibold leading-[12px] text-white/75">{label}</div>
      </div>
    </div>
  );
}

function CheckItem({ children }: { children: ReactNode }) {
  return (
    <li className="flex items-start gap-[8px] text-[11px] font-semibold leading-[16px] text-white/92">
      <AssetImg src={ASSETS.check} w={15} h={17} className="mt-[1px]" />
      <span className="min-w-0">{children}</span>
    </li>
  );
}

function RouteLabel({
  className,
  title,
  children,
  active,
}: {
  className: string;
  title: string;
  children: ReactNode;
  active?: boolean;
}) {
  return (
    <div
      className={`absolute z-20 w-[95px] rounded-[10px] bg-[#071f30]/88 px-[9px] py-[8px] text-white shadow-[0_8px_18px_rgba(0,0,0,0.32)] backdrop-blur ${className}`}
    >
      <div className={`flex items-center justify-between text-[13px] font-black ${active ? "text-[#ffd760]" : "text-white"}`}>
        {title}
        {active ? (
          <span className="grid h-[14px] w-[14px] place-items-center rounded-full bg-[#ffd760]">
            <AssetImg src={ASSETS.check} w={10} h={11} />
          </span>
        ) : (
          <svg width="12" height="12" viewBox="0 0 12 12" aria-hidden className="text-white/55">
            <rect x="2.5" y="5" width="7" height="5.5" rx="1" fill="currentColor" />
            <path d="M4 5V3.8a2 2 0 0 1 4 0V5" stroke="currentColor" strokeWidth="1.2" fill="none" />
          </svg>
        )}
      </div>
      <div className="mt-[4px] text-[11px] font-medium leading-[16px] text-white/90">{children}</div>
    </div>
  );
}

function CompassIcon() {
  return (
    <svg width="28" height="28" viewBox="0 0 28 28" aria-hidden className="text-[#744506]">
      <circle cx="14" cy="14" r="12" fill="none" stroke="currentColor" strokeWidth="1.5" />
      <polygon points="14,4 16.5,14 14,24 11.5,14" fill="currentColor" opacity="0.85" />
      <polygon points="14,4 16.5,14 14,14 11.5,14" fill="#fff2c8" />
    </svg>
  );
}

function ToolButton({ label, children, dot }: { label: string; children: ReactNode; dot?: boolean }) {
  return (
    <button
      type="button"
      aria-label={label}
      className="relative flex h-[57px] w-[58px] flex-col items-center justify-center gap-[3px] rounded-[15px] border border-white/13 bg-[#123d5d]/82 text-[11px] font-black text-white shadow-[0_9px_18px_rgba(0,14,38,0.32)] backdrop-blur-md"
    >
      {dot ? <span className="absolute right-[7px] top-[7px] h-[8px] w-[8px] rounded-full bg-[#ff3a2f]" /> : null}
      {children}
      {label}
    </button>
  );
}

function WorldFeatureCard({
  className,
  icon,
  title,
  subtitle,
}: {
  className: string;
  icon: string;
  title: string;
  subtitle: string;
}) {
  return (
    <button
      type="button"
      className={`absolute z-20 rounded-[8px] bg-white/90 px-[10px] py-[8px] text-left text-[#13284e] shadow-[0_8px_22px_rgba(30,96,138,0.16)] backdrop-blur ${className}`}
    >
      <span className="block whitespace-nowrap text-[12px] font-black leading-[18px]">
        <span className="mr-[5px] text-[17px] leading-none">{icon}</span>
        {title}
      </span>
      <span className="mt-[2px] block whitespace-nowrap text-[10px] font-medium leading-[16px] text-[#23385d]">{subtitle}</span>
    </button>
  );
}

function WorldInfoCard({ children, className = "" }: { children: ReactNode; className?: string }) {
  return (
    <section
      className={`rounded-[17px] bg-white/94 px-[15px] py-[14px] text-[#102650] shadow-[0_10px_26px_rgba(79,153,189,0.16)] ${className}`}
    >
      {children}
    </section>
  );
}

function WorldScreen({ onBack }: { onBack: () => void }) {
  return (
    <main data-testid="world-screen" className="min-h-[100dvh] overflow-hidden bg-[#eaf9ff] text-[#102650]">
      <div className="mx-auto min-h-[100dvh] w-full max-w-[393px] bg-[#eaf9ff]">
        <div
          data-testid="world-artboard"
          className="relative mx-auto h-[852px] min-h-[100dvh] w-full max-w-[393px] overflow-hidden bg-[#b9f4ff]"
        >
          <Image
            data-testid="world-background-image"
            src={WORLD_ASSETS.bg}
            alt=""
            aria-hidden
            fill
            priority
            sizes={`${REF_W}px`}
            className="object-cover object-top"
          />
          <div className="pointer-events-none absolute inset-x-0 bottom-0 h-[266px] bg-[linear-gradient(180deg,rgba(234,249,255,0)_0%,rgba(243,251,255,0.92)_42%,#f7fbff_100%)]" />

          <div className="relative z-30 flex h-[47px] items-end justify-between px-[34px] pb-[7px] text-[15px] font-black tracking-[-0.2px] text-black">
            <span>9:41</span>
            <div className="flex items-center gap-[6px]">
              <span className="flex h-[12px] items-end gap-[2px]">
                {[4, 7, 10, 12].map((height) => (
                  <span key={height} className="w-[3px] rounded-full bg-black" style={{ height }} />
                ))}
              </span>
              <span className="relative h-[12px] w-[16px] overflow-hidden">
                <span className="absolute left-[-2px] top-[5px] h-[14px] w-[14px] rounded-full border-[2px] border-black" />
                <span className="absolute left-[6px] top-[7px] h-[4px] w-[4px] rounded-full bg-black" />
              </span>
              <span className="flex h-[12px] w-[22px] items-center rounded-[3px] border-[1.5px] border-black px-[2px]">
                <span className="h-[7px] w-full rounded-[1px] bg-black" />
              </span>
            </div>
          </div>

          <button
            type="button"
            aria-label="返回"
            onClick={onBack}
            className="absolute left-[15px] top-[49px] z-30 grid h-[32px] w-[32px] place-items-center rounded-full bg-white text-[#173260] shadow-[0_8px_18px_rgba(65,151,191,0.22)]"
          >
            <span className="text-[30px] font-bold leading-none">‹</span>
          </button>

          <div className="absolute right-[15px] top-[49px] z-30 flex items-center gap-[7px]">
            <div className="flex h-[32px] items-center gap-[7px] rounded-full bg-white px-[10px] text-[13px] font-black shadow-[0_8px_18px_rgba(65,151,191,0.2)]">
              <span className="grid h-[21px] w-[21px] place-items-center rounded-full bg-[linear-gradient(180deg,#ffd94a,#ff9f16)] text-[13px] shadow-[inset_0_1px_2px_rgba(255,255,255,0.7)]">
                ⭐
              </span>
              1280
            </div>
            <button
              type="button"
              aria-label="设置"
              className="grid h-[32px] w-[32px] place-items-center rounded-full bg-white text-[19px] shadow-[0_8px_18px_rgba(65,151,191,0.2)]"
            >
              <span className="text-[#428cf0]">⚙</span>
            </button>
          </div>

          <header className="absolute inset-x-0 top-[68px] z-20 text-center">
            <h1 className="text-[22px] font-black leading-[30px] tracking-[0px] text-[#112c63]">我的世界 🌴</h1>
            <p className="mt-[2px] text-[12px] font-medium tracking-[0px] text-[#173260]">这是你正在创造的世界</p>
          </header>

          <WorldFeatureCard className="left-[69px] top-[232px] w-[79px]" icon="❤️" title="认知" subtitle="升级你的思维" />
          <WorldFeatureCard className="right-[98px] top-[151px] w-[84px]" icon="🗺️" title="蓝图" subtitle="规划你的未来" />
          <WorldFeatureCard className="right-[18px] top-[274px] w-[85px]" icon="🏆" title="荣耀" subtitle="见证你的成长" />
          <WorldFeatureCard className="left-[150px] top-[338px] w-[93px]" icon="🏠" title="小屋基地" subtitle="打造你的家园" />

          <div className="absolute inset-x-[15px] bottom-[276px] z-30">
            <WorldInfoCard className="flex h-[82px] items-center justify-between">
              <div className="min-w-0 flex-1">
                <h2 aria-label="今日进度" className="text-[15px] font-black leading-[21px]">
                  🚩 今日进度
                </h2>
                <p className="mt-[12px] text-[12px] font-medium">完成 2/6 个关键行动</p>
                <div className="mt-[11px] flex items-center gap-[9px]">
                  <span className="h-[7px] w-[169px] overflow-hidden rounded-full bg-[#eff1f5]">
                    <span className="block h-full w-[51%] rounded-full bg-[linear-gradient(90deg,#448ce9,#61d9ce)]" />
                  </span>
                  <span className="text-[11px] font-black text-[#58b99f]">33%</span>
                </div>
              </div>
              <button
                type="button"
                className="ml-[12px] flex h-[54px] w-[107px] shrink-0 items-center justify-center gap-[8px] rounded-[14px] bg-[#e3f0ff] text-left"
              >
                <span className="text-[27px]">🎁</span>
                <span>
                  <span className="block text-[12px] font-black leading-[16px] text-[#4083cf]">打开宝箱</span>
                  <span className="block text-[10px] font-medium leading-[14px]">还差1次行动</span>
                </span>
              </button>
            </WorldInfoCard>
          </div>

          <div className="absolute inset-x-[15px] bottom-[202px] z-30">
            <WorldInfoCard className="h-[85px]">
              <h2 aria-label="连续行动天数" className="text-[13px] font-black leading-[18px]">
                🔥 连续行动天数
              </h2>
              <div className="mt-[12px] flex items-end justify-between">
                <div>
                  <div>
                    <span className="text-[20px] font-black leading-none">12</span>
                    <span className="ml-[5px] text-[12px] font-medium">天</span>
                  </div>
                  <p className="mt-[7px] text-[10px] font-medium text-[#67738a]">太棒了，继续保持！</p>
                </div>
                <div className="flex items-start gap-[13px] pr-[4px] text-center">
                  {["一", "二", "三", "四", "五", "六"].map((day) => (
                    <span key={day} className="grid gap-[4px] text-[10px] text-[#757d89]">
                      <span className="grid h-[18px] w-[18px] place-items-center rounded-full bg-[#5dcdb0] text-[13px] text-white">✓</span>
                      {day}
                    </span>
                  ))}
                  <span className="grid gap-[4px] text-[10px] text-[#757d89]">
                    <span className="block h-[18px] w-[18px] rounded-full bg-[#eef0f5]" />
                    日
                  </span>
                  <span className="grid gap-[4px] text-[10px] text-[#757d89]">
                    <span className="grid h-[24px] w-[24px] translate-y-[-3px] place-items-center rounded-full bg-[#ff8a8d] text-[16px]">🎁</span>
                  </span>
                </div>
              </div>
            </WorldInfoCard>
          </div>

          <div className="absolute inset-x-[15px] bottom-[128px] z-30">
            <WorldInfoCard className="relative h-[86px] overflow-hidden">
              <h2 aria-label="世界探索度" className="text-[13px] font-black leading-[18px]">
                🌐 世界探索度
              </h2>
              <div className="mt-[12px] flex items-end gap-[9px]">
                <span className="text-[14px] font-black">Lv.3&nbsp; 初级开拓者</span>
              </div>
              <div className="mt-[13px] flex items-center gap-[14px]">
                <span className="h-[7px] w-[104px] overflow-hidden rounded-full bg-[#eff1f5]">
                  <span className="block h-full w-[65%] rounded-full bg-[linear-gradient(90deg,#448ce9,#61d9ce)]" />
                </span>
                <span className="text-[10px] font-medium text-[#6a7280]">320 / 800</span>
              </div>
              <Image
                src={WORLD_ASSETS.map}
                alt=""
                aria-hidden
                width={146}
                height={80}
                className="absolute right-[30px] top-[6px] h-[63px] w-[114px] object-contain"
              />
              <button
                type="button"
                className="absolute bottom-[16px] right-[15px] z-10 rounded-full bg-white px-[14px] py-[8px] text-[12px] font-black text-[#173260] shadow-[0_6px_16px_rgba(88,131,158,0.16)]"
              >
                查看世界地图 ›
              </button>
            </WorldInfoCard>
          </div>

          <nav
            data-testid="world-bottom-nav"
            className="absolute inset-x-0 bottom-0 z-30 grid grid-cols-3 items-end px-[58px] pb-[calc(env(safe-area-inset-bottom,0px)+8px)] text-center text-[12px] font-medium text-[#173260]"
          >
            <button type="button" className="grid justify-items-center gap-[6px]">
              <span className="grid h-[54px] w-[54px] place-items-center rounded-full bg-white/90 text-[26px] shadow-[0_8px_20px_rgba(88,131,158,0.12)]">🎒</span>
              背包
            </button>
            <button type="button" className="grid translate-y-[-2px] justify-items-center gap-[5px]" aria-label="开始行动">
              <span className="grid h-[58px] w-[58px] place-items-center rounded-full border-[5px] border-white bg-[#428cf0] text-[29px] text-white shadow-[0_8px_20px_rgba(66,140,240,0.3)]">✦</span>
              <span className="text-[13px] font-medium">开始行动</span>
            </button>
            <button type="button" className="grid justify-items-center gap-[6px]">
              <span className="grid h-[54px] w-[54px] place-items-center rounded-full bg-white/90 text-[26px] shadow-[0_8px_20px_rgba(88,131,158,0.12)]">🏪</span>
              商城
            </button>
          </nav>

          <div className="absolute bottom-[4px] left-1/2 z-40 h-[4px] w-[122px] -translate-x-1/2 rounded-full bg-black" />
        </div>
      </div>
    </main>
  );
}

function FocusScreen({
  crystalCount,
  rewardCollected,
  onComplete,
  onBack,
}: {
  crystalCount: number;
  rewardCollected: boolean;
  onComplete: () => void;
  onBack: () => void;
}) {
  return (
    <main className="min-h-[100dvh] bg-[#001824] text-white">
      <style>
        {`
          @keyframes focus-avatar-walk {
            0% { transform: translate3d(0, 0, 0) scaleX(1); }
            18% { transform: translate3d(21px, -12px, 0) scaleX(1); }
            36% { transform: translate3d(47px, -29px, 0) scaleX(1); }
            58% { transform: translate3d(74px, -48px, 0) scaleX(1); }
            78% { transform: translate3d(100px, -64px, 0) scaleX(1); }
            100% { transform: translate3d(118px, -78px, 0) scaleX(1); }
          }
          @keyframes focus-avatar-bob {
            0%, 100% { translate: 0 0; }
            50% { translate: 0 -5px; }
          }
          @keyframes focus-crystal-spark {
            0%, 100% { filter: drop-shadow(0 0 8px rgba(255,203,62,0.7)); transform: scale(1); }
            50% { filter: drop-shadow(0 0 22px rgba(255,232,126,1)); transform: scale(1.12); }
          }
          @keyframes focus-crystal-pickup {
            0% { opacity: 1; transform: scale(1) translateY(0); }
            65% { opacity: 1; transform: scale(1.22) translateY(-12px); }
            100% { opacity: 0; transform: scale(0.4) translateY(-36px); }
          }
          @keyframes focus-crystal-flight {
            0% { opacity: 0; transform: translate3d(0, 0, 0) scale(0.7) rotate(0deg); }
            18% { opacity: 1; }
            100% { opacity: 1; transform: translate3d(145px, -534px, 0) scale(0.38) rotate(360deg); }
          }
          @keyframes focus-counter-pulse {
            0%, 100% { transform: scale(1); box-shadow: 0 8px 20px rgba(0,12,38,0.3); }
            50% { transform: scale(1.08); box-shadow: 0 0 28px rgba(255,219,82,0.75); }
          }
        `}
      </style>
      <div className="mx-auto min-h-[100dvh] w-full max-w-[393px] bg-[#001824]">
        <div className="relative mx-auto h-[852px] w-full max-w-[393px] overflow-hidden bg-[#00243b]">
          <Image
            src={ASSETS.bg}
            alt=""
            aria-hidden
            fill
            priority
            sizes={`${REF_W}px`}
            className="object-cover object-center"
          />
          <div className="pointer-events-none absolute inset-0 bg-[linear-gradient(180deg,rgba(0,18,32,0.94)_0%,rgba(0,45,70,0.54)_34%,rgba(0,17,28,0.9)_100%)]" />

          <StatusBar />

          <button
            type="button"
            aria-label="返回首页"
            onClick={onBack}
            className="absolute left-[15px] top-[55px] z-30 grid h-[34px] w-[34px] place-items-center rounded-full bg-white/12 text-[30px] font-bold leading-none text-white shadow-[0_8px_18px_rgba(0,0,0,0.24)] backdrop-blur-md"
          >
            ‹
          </button>

          <div className="absolute right-[12px] top-[55px] z-30">
            <div
              data-testid="focus-action-crystals"
              className={`flex h-[45px] min-w-[76px] items-center gap-[6px] rounded-[22px] bg-[#06233d]/88 px-[8px] shadow-[0_8px_20px_rgba(0,12,38,0.3)] backdrop-blur-md ${rewardCollected ? "[animation:focus-counter-pulse_0.75s_ease-out_1.9s_both]" : ""}`}
            >
              <AssetImg src={ASSETS.goldCrystal} w={27} h={38} className="drop-shadow-[0_0_8px_rgba(255,203,62,0.75)]" />
              <div>
                <div className="text-[17px] font-black leading-[18px] tracking-[-0.3px]">{crystalCount}</div>
                <div className="text-[10px] font-semibold leading-[12px] text-white/75">行动晶石</div>
              </div>
            </div>
          </div>

          <header className="absolute inset-x-[42px] top-[111px] z-20 text-center">
            <h1 className="text-[26px] font-black leading-[32px] tracking-[0px] text-white">专注这一局</h1>
            <p className="mt-[8px] text-[13px] font-semibold leading-[19px] text-white/78">完成当前行动后，远征者会前进到下一枚晶石。</p>
          </header>

          <div className="absolute left-[56px] top-[230px] z-10 h-[410px] w-[260px]">
            <div className="absolute left-[64px] top-[270px] h-[120px] w-[154px] rotate-[-32deg] rounded-full border-t-[7px] border-dashed border-[#ffe481]/70" />
            <span className="absolute left-[188px] top-[196px] h-[78px] w-[78px] rounded-full bg-[radial-gradient(circle,rgba(255,232,126,0.48)_0%,rgba(255,198,45,0.16)_54%,transparent_72%)]" />

            <span
              data-testid="pickup-crystal"
              data-state={rewardCollected ? "collected" : "glowing"}
              className={`absolute left-[203px] top-[218px] z-20 -translate-x-1/2 -translate-y-1/2 ${rewardCollected ? "[animation:focus-crystal-pickup_0.65s_ease-in_1.05s_both]" : "[animation:focus-crystal-spark_1.25s_ease-in-out_infinite]"}`}
            >
              <AssetImg src={ASSETS.goldCrystal} w={34} h={48} className="drop-shadow-[0_0_16px_rgba(255,220,80,0.95)]" />
            </span>

            <span
              data-testid="flying-crystal"
              data-flight={rewardCollected ? "to-action-crystals" : "idle"}
              className={`absolute left-[203px] top-[218px] z-30 -translate-x-1/2 -translate-y-1/2 opacity-0 ${rewardCollected ? "[animation:focus-crystal-flight_0.9s_cubic-bezier(.16,.9,.2,1)_1.55s_both]" : ""}`}
            >
              <AssetImg src={ASSETS.goldCrystal} w={34} h={48} className="drop-shadow-[0_0_18px_rgba(255,235,120,1)]" />
            </span>

            <div
              data-testid="journey-avatar"
              data-motion={rewardCollected ? "walk-to-crystal" : "waiting"}
              className={`absolute left-[76px] top-[298px] z-20 h-[66px] w-[66px] ${rewardCollected ? "[animation:focus-avatar-walk_1.15s_cubic-bezier(.2,.78,.2,1)_both]" : ""}`}
            >
              <span className="absolute inset-0 rounded-full bg-[radial-gradient(circle,rgba(255,220,90,0.84)_0%,rgba(255,180,40,0.27)_55%,transparent_72%)] shadow-[0_0_24px_rgba(255,200,60,0.75)]" />
              <span className={`relative grid h-full w-full place-items-center ${rewardCollected ? "[animation:focus-avatar-bob_0.28s_ease-in-out_4]" : ""}`}>
                <AssetImg src={ASSETS.avatar} w={42} h={39} className="drop-shadow-[0_5px_12px_rgba(0,0,0,0.42)]" />
              </span>
            </div>
          </div>

          <GlassCard className="absolute bottom-[138px] left-[18px] right-[18px] z-30 rounded-[18px] p-[15px]">
            <div className="flex items-start justify-between gap-[12px]">
              <div className="min-w-0">
                <h2 className="text-[17px] font-black leading-[23px]">完成 AI 测试用例修复</h2>
                <p className="mt-[7px] text-[12px] font-semibold leading-[18px] text-white/78">15 分钟专注 · 奖励 1 枚行动晶石</p>
              </div>
              <AssetImg src={ASSETS.goldCrystal} w={35} h={49} className="drop-shadow-[0_0_12px_rgba(255,203,62,0.8)]" />
            </div>
            <button
              type="button"
              aria-label="完成任务"
              onClick={onComplete}
              disabled={rewardCollected}
              className="mt-[15px] flex h-[48px] w-full items-center justify-center rounded-full bg-[linear-gradient(180deg,#fff27f_0%,#ffc43f_68%,#f1a528_100%)] text-[18px] font-black text-[#744506] shadow-[0_4px_0_#b36a10,0_0_21px_rgba(255,203,61,0.65)] disabled:opacity-85"
            >
              {rewardCollected ? "领取行动晶石中" : "完成任务"}
            </button>
          </GlassCard>
        </div>
      </div>
    </main>
  );
}

export default function Home() {
  const [activeScreen, setActiveScreen] = useState<"home" | "world" | "focus">("home");
  const [rewardCollected, setRewardCollected] = useState(false);
  const crystalCount = rewardCollected ? 3688 : 3687;

  function completeFocusTask() {
    if (rewardCollected) return;
    playCrystalRewardSound();
    setRewardCollected(true);
  }

  if (activeScreen === "world") {
    return <WorldScreen onBack={() => setActiveScreen("home")} />;
  }

  if (activeScreen === "focus") {
    return (
      <FocusScreen
        crystalCount={crystalCount}
        rewardCollected={rewardCollected}
        onComplete={completeFocusTask}
        onBack={() => setActiveScreen("home")}
      />
    );
  }

  return (
    <main className="min-h-[100dvh] bg-[#001824] text-white">
      <div className="mx-auto min-h-[100dvh] w-full max-w-[393px] bg-[#001824]">
        <div className="relative mx-auto h-[852px] w-full max-w-[393px] overflow-hidden bg-[#00243b]">
          {/* 0a34 全屏底图 */}
          <Image
            src={ASSETS.bg}
            alt=""
            aria-hidden
            fill
            priority
            sizes={`${REF_W}px`}
            className="object-cover object-center"
          />

          {/* 顶/底渐变压暗，中部保留岛屿路线 */}
          <div className="pointer-events-none absolute inset-0 bg-[linear-gradient(180deg,rgba(0,18,32,0.88)_0%,rgba(0,38,68,0.42)_14%,rgba(0,80,120,0.06)_38%,rgba(0,40,55,0.08)_62%,rgba(0,16,24,0.92)_100%)]" />

          {/* 路径晶石 97e8 */}
          {pathCrystals.map((crystal, index) => (
            <span
              key={`${crystal.left}-${crystal.top}-${index}`}
              className="pointer-events-none absolute z-10 -translate-x-1/2 -translate-y-1/2 drop-shadow-[0_0_10px_rgba(255,203,62,0.75)]"
              style={{ left: crystal.left, top: crystal.top }}
            >
              <AssetImg src={ASSETS.goldCrystal} w={crystal.w} h={crystal.h} />
            </span>
          ))}

          {/* 当前位置角色 f4c */}
          <button
            type="button"
            aria-label="进入专注页面"
            onClick={() => setActiveScreen("focus")}
            className={`absolute z-40 -translate-x-1/2 -translate-y-1/2 ${rewardCollected ? "left-[44%] top-[68%]" : "left-1/2 top-[64%]"}`}
          >
            <div className="relative flex h-[52px] w-[52px] items-center justify-center">
              <span className="absolute inset-0 rounded-full bg-[radial-gradient(circle,rgba(255,220,90,0.95)_0%,rgba(255,180,40,0.35)_55%,transparent_72%)] shadow-[0_0_22px_rgba(255,200,60,0.85)]" />
              <AssetImg src={ASSETS.avatar} w={36} h={33} className="relative drop-shadow-[0_4px_10px_rgba(0,0,0,0.35)]" />
            </div>
          </button>

          <StatusBar />

          <header className="relative z-30 px-[12px] pt-[2px]">
            <div className="flex items-start justify-between gap-[8px]">
              <div className="flex min-w-0 items-center gap-[10px]">
                <AssetImg
                  src={ASSETS.avatar}
                  w={47}
                  h={44}
                  className="h-[47px] w-[47px] rounded-[10px] object-cover shadow-[0_4px_12px_rgba(0,0,0,0.28)]"
                />
                <div className="min-w-0">
                  <div className="truncate text-[16px] font-black leading-[22px] tracking-[-0.2px]">早上好，远征者！</div>
                  <div className="mt-[5px] flex items-center gap-[6px]">
                    <AssetImg src={ASSETS.levelBadge} w={16} h={19} />
                    <span className="text-[12px] font-black text-white/88">Lv.23</span>
                    <span className="h-[7px] w-[55px] overflow-hidden rounded-full bg-[#2e5f82]">
                      <span className="block h-full w-[74%] rounded-full bg-[linear-gradient(90deg,#ffe08a,#ffc15e)]" />
                    </span>
                    <span className="text-[10px] font-semibold text-white/72">2650/3600</span>
                  </div>
                </div>
              </div>

              <div className="flex shrink-0 gap-[5px] pt-[1px]">
                <ResourcePill
                  icon={<AssetImg src={ASSETS.goldCrystal} w={27} h={38} className="drop-shadow-[0_0_8px_rgba(255,203,62,0.75)]" />}
                  value={String(crystalCount)}
                  label="行动晶石"
                />
                <ResourcePill
                  icon={<AssetImg src={ASSETS.energyCrystal} w={28} h={35} className="drop-shadow-[0_0_10px_rgba(85,215,255,0.65)]" />}
                  value="28"
                  label="能量"
                />
              </div>
            </div>
          </header>

          <div className="relative z-30 mt-[10px] grid grid-cols-[1.18fr_0.82fr] gap-[10px] px-[12px]">
            <GlassCard className="relative flex h-[121px] flex-col overflow-hidden p-[12px] pb-[10px]">
              <div className="flex items-center justify-between text-[12px] font-black">
                <span>主线目标</span>
                <button type="button" className="text-[11px] font-semibold text-white/72">
                  编辑
                </button>
              </div>
              <h1 className="mt-[8px] truncate text-[18px] font-black leading-[22px] tracking-[-0.3px]">
                RMP Life OS 上架
              </h1>
              <p className="mt-[3px] text-[11px] font-medium text-white/75">预计：2026.12.31</p>
              <div className="mt-[6px] h-px bg-white/8" />
              <div className="mt-[3px] flex items-end justify-between">
                <div>
                  <div className="text-[10px] font-medium text-white/60">总进度</div>
                  <div className="text-[21px] font-black leading-[23px]">37%</div>
                </div>
                <div className="pb-[2px] text-[11px] font-semibold text-white/82">还需 63 枚晶石</div>
              </div>
              <span className="absolute bottom-0 left-0 right-0 block h-[7px] bg-[#2b6385]">
                <span className="block h-full w-[37%] bg-[linear-gradient(90deg,#ffe08a,#ffc15e)]" />
              </span>
            </GlassCard>

            <GlassCard className="flex h-[121px] flex-col p-[12px]">
              <div className="flex items-center justify-between">
                <h2 className="text-[13px] font-black">今日计划</h2>
                <span className="text-[12px] font-black text-[#9fe5d6]">3 / 3</span>
              </div>
              <ul className="mt-[10px] space-y-[4px]">
                {planItems.map((item) => (
                  <CheckItem key={item}>{item}</CheckItem>
                ))}
              </ul>
              <button
                type="button"
                className="mt-auto flex h-[24px] w-full items-center justify-between rounded-[8px] bg-white/8 px-[9px] text-[11px] font-black"
              >
                查看今日复盘
                <span className="text-[18px] leading-none">›</span>
              </button>
            </GlassCard>
          </div>

          <section className="relative z-20 mt-[18px] px-[14px]">
            <div className="flex items-center gap-[8px]">
              <h2 className="text-[24px] font-black leading-[28px] tracking-[-0.4px]">人生路线</h2>
              <span className="grid h-[20px] w-[20px] place-items-center rounded-full bg-white/18 text-[12px] font-black">
                ?
              </span>
            </div>
            <p className="mt-[8px] max-w-[178px] text-[15px] font-black leading-[23px] text-white/90">
              每完成一局，前进一步，镶下一枚行动晶石。
            </p>
          </section>

          <GlassCard className="absolute left-[14px] top-[333px] z-30 flex h-[66px] w-[91px] items-center gap-[5px] rounded-[27px] px-[7px]">
            <AssetImg src={ASSETS.goldCrystal} w={43} h={60} className="drop-shadow-[0_0_12px_rgba(255,203,62,0.8)]" />
            <div>
              <div className="text-[25px] font-black leading-[26px]">12</div>
              <div className="text-[11px] font-semibold leading-[13px] text-white/88">今日获得</div>
            </div>
          </GlassCard>

          <GlassCard className="absolute left-[14px] top-[408px] z-30 w-[91px] p-[10px]">
            <div className="mb-[12px] flex items-center justify-between text-[12px] font-black">
              晶石记录
              <span className="text-[18px] leading-none">›</span>
            </div>
            <div className="space-y-[8px]">
              {crystalRecords.map(([date, count]) => (
                <div key={date} className="flex items-center justify-between text-[11px] font-medium text-white/88">
                  <span>{date}</span>
                  <span className="flex items-center gap-[4px]">
                    <AssetImg src={ASSETS.goldCrystal} w={12} h={17} />
                    {count}
                  </span>
                </div>
              ))}
            </div>
          </GlassCard>

          <RouteLabel className="right-[61px] top-[245px]" title="终极目标">
            App 成功上架
            <br />
            100 枚晶石
          </RouteLabel>
          <RouteLabel className="right-[74px] top-[355px]" title="阶段 3">
            产品打磨完善
            <br />
            80 枚晶石
          </RouteLabel>
          <RouteLabel className="right-[64px] top-[427px]" title="阶段 2">
            核心功能开发
            <br />
            40 枚晶石
          </RouteLabel>
          <RouteLabel className="right-[17px] top-[506px]" title="阶段 1" active>
            最小产品验证
            <br />
            10 枚晶石
          </RouteLabel>

          <div className="absolute bottom-[225px] left-[14px] right-[14px] z-30 grid grid-cols-[59px_1fr_67px] items-center gap-[11px]">
            <ToolButton label="行动卡" dot>
              <AssetImg src={ASSETS.actionCard} w={28} h={26} />
            </ToolButton>
            <button
              type="button"
              className="flex h-[59px] items-center justify-center gap-[10px] rounded-full bg-[linear-gradient(180deg,#fff27f_0%,#ffc43f_68%,#f1a528_100%)] px-[14px] text-[#744506] shadow-[0_4px_0_#b36a10,0_0_21px_rgba(255,203,61,0.75)]"
            >
              <span className="grid h-[47px] w-[47px] shrink-0 place-items-center rounded-full bg-white/58">
                <CompassIcon />
              </span>
              <span className="min-w-0 text-left">
                <span className="block text-[24px] font-black leading-[26px] tracking-[-0.3px]">开始这一局</span>
                <span className="block text-[12px] font-bold leading-[14px]">专注 15 分钟，前进一步</span>
              </span>
            </button>
            <ToolButton label="深渊模式">
              <AssetImg src={ASSETS.abyssPortal} w={34} h={26} />
            </ToolButton>
          </div>

          <GlassCard className="absolute bottom-[122px] left-[12px] right-[12px] z-30 h-[88px] rounded-[17px] p-[12px]">
            <div className="flex items-center justify-between">
              <h2 className="text-[15px] font-black">我的成长</h2>
              <span className="text-[24px] leading-none">›</span>
            </div>
            <div className="mt-[10px] grid grid-cols-4 divide-x divide-white/12">
              {(
                [
                  [ASSETS.growthFlag, "累计晶石", "128", 22, 26],
                  [ASSETS.growthShield, "累计局数", "68", 22, 25],
                  [ASSETS.growthTarget, "连续行动", "14 天", 22, 20],
                  [ASSETS.growthChart, "成长值", "2650", 22, 24],
                ] as const
              ).map(([src, label, value, w, h]) => (
                <div key={label} className="flex items-center justify-center gap-[6px] px-[2px]">
                  <AssetImg src={src} w={w} h={h} />
                  <span className="min-w-0">
                    <span className="block truncate text-[10px] font-semibold leading-[12px] text-white/85">{label}</span>
                    <span className="block text-[20px] font-black leading-[22px] tracking-[-0.3px]">{value}</span>
                  </span>
                </div>
              ))}
            </div>
          </GlassCard>

          <button
            type="button"
            onClick={() => setActiveScreen("world")}
            className="absolute bottom-[28px] left-[12px] right-[12px] z-30 flex h-[82px] items-center justify-between overflow-hidden rounded-[18px] border border-white/14 bg-[linear-gradient(105deg,#0b8ecd_0%,#006aa2_100%)] px-[16px] text-left shadow-[0_12px_24px_rgba(0,0,0,0.34)]"
          >
            <AssetImg
              src={ASSETS.worldIsland}
              w={106}
              h={82}
              className="h-[58px] w-[92px] rounded-[9px] object-cover"
            />
            <span className="min-w-0 flex-1 pl-[12px]">
              <span className="block text-[24px] font-black leading-[28px] tracking-[-0.3px]">查看我的世界</span>
              <span className="mt-[4px] block text-[14px] font-semibold leading-[18px] text-white/88">
                你的岛屿 · 你的历程 · 你的一切
              </span>
            </span>
            <span className="text-[34px] leading-none">›</span>
          </button>
        </div>
      </div>
    </main>
  );
}
