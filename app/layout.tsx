import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "远征 · 人生路线",
  description: "RMP Life OS 远征首页：主线目标、人生路线与行动晶石",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="zh-CN" className="h-full antialiased">
      <body
        className="min-h-full flex flex-col"
        style={{
          fontFamily:
            "ui-sans-serif, system-ui, 'PingFang SC', 'Hiragino Sans GB', 'Microsoft YaHei', sans-serif",
        }}
      >
        {children}
      </body>
    </html>
  );
}
