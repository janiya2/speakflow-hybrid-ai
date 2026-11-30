import type { Metadata } from "next";
import "./globals.css";
import { AuthProvider, JudgePreviewBanner } from "@/lib/auth-context";
import Sidebar from "@/components/Sidebar";

export const metadata: Metadata = {
  title: "SpeakFlow AI - Admin Control Panel",
  description: "SpeakFlow Hybrid AI Voice Coach Admin & Telemetry Dashboard",
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en" className="dark">
      <body className="bg-slate-950 text-slate-100 flex min-h-screen">
        <AuthProvider>
          <Sidebar />
          <main className="flex-1 min-w-0 flex flex-col min-h-screen overflow-y-auto">
            <JudgePreviewBanner />
            <div className="flex-1">{children}</div>
          </main>
        </AuthProvider>
      </body>
    </html>
  );
}

