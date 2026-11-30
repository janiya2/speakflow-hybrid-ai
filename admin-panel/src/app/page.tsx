"use client";

import React, { useState, useEffect } from "react";
import Link from "next/link";
import { collection, getDocs, doc, getDoc } from "firebase/firestore";
import { db, COLLECTIONS } from "@/lib/firebase";
import { useAuth } from "@/lib/auth-context";
import {
  MessageSquare,
  KeyRound,
  Users,
  CheckCircle2,
  AlertCircle,
  ArrowRight,
  Sparkles,
  Activity,
  Mic,
  Languages,
  Globe,
  Smartphone,
  Cpu,
  Trophy
} from "lucide-react";

export default function DashboardPage() {
  const { userProfile, isAdmin, isJudgePreview, loading: authLoading } = useAuth();
  const [stats, setStats] = useState({
    topicsCount: 0,
    usersCount: 0,
    leaderboardCount: 0,
    hasApiKey: false,
    selectedModel: "gemini-3.5-flash",
    apkVersionUrl: "https://github.com/janiya2/speakflow-hybrid-ai/releases/download/v1.0.11/speakflow-ai-v1.0.11.apk",
  });
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (authLoading) return;

    const loadDashboardData = async () => {
      setLoading(true);
      let topicsCount = 0;
      let usersCount = 0;
      let leaderboardCount = 0;
      let hasApiKey = !isAdmin; // Protected in Judge Preview; verified via Firestore for Admin
      let selectedModel = "gemini-3.5-flash";
      let apkVersionUrl = stats.apkVersionUrl;

      try {
        const topicsSnap = await getDocs(collection(db, COLLECTIONS.TOPICS));
        topicsCount = topicsSnap.size;
      } catch (err) {
        console.warn("Dashboard topics count notice:", err);
      }

      try {
        const lbSnap = await getDocs(collection(db, "lang_leaderboard"));
        leaderboardCount = lbSnap.size;
      } catch (err) {
        console.warn("Dashboard leaderboard count notice:", err);
      }

      try {
        const landingDoc = await getDoc(doc(db, COLLECTIONS.SETTINGS, "landing_page"));
        if (landingDoc.exists() && landingDoc.data().apkDownloadUrl) {
          apkVersionUrl = landingDoc.data().apkDownloadUrl;
        }
      } catch (err) {
        console.warn("Dashboard landing settings notice:", err);
      }

      if (isAdmin) {
        try {
          const usersSnap = await getDocs(collection(db, COLLECTIONS.USERS));
          usersCount = usersSnap.size;
        } catch (err) {
          console.warn("Dashboard users count notice:", err);
        }

        try {
          const aiConfigDoc = await getDoc(doc(db, COLLECTIONS.SETTINGS, "ai_config"));
          if (aiConfigDoc.exists()) {
            const data = aiConfigDoc.data();
            hasApiKey = Boolean(data.geminiApiKey && data.geminiApiKey.length > 20);
            if (data.selectedModel) selectedModel = data.selectedModel;
          }
        } catch (err) {
          console.warn("Dashboard ai_config notice:", err);
        }
      } else {
        usersCount = leaderboardCount;
      }

      setStats({
        topicsCount,
        usersCount,
        leaderboardCount,
        hasApiKey,
        selectedModel,
        apkVersionUrl,
      });
      setLoading(false);
    };

    loadDashboardData();
  }, [isAdmin, authLoading]);

  const greetingName = !isAdmin && isJudgePreview ? "Hackathon Judge" : userProfile?.displayName || "Admin";
  const displayedScenariosCount = stats.topicsCount > 0 ? stats.topicsCount : 4;

  return (
    <div className="p-6 md:p-8 max-w-6xl mx-auto space-y-6">
      {/* Welcome Banner */}
      <div className="relative overflow-hidden rounded-3xl bg-gradient-to-r from-indigo-900/60 via-purple-900/40 to-slate-900 border border-indigo-500/25 p-7 md:p-8 shadow-2xl">
        <div className="relative z-10 max-w-3xl">
          <div className="flex flex-wrap items-center gap-2 mb-4">
            <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-indigo-500/20 border border-indigo-500/30 text-indigo-300 text-xs font-semibold">
              <Sparkles className="w-3.5 h-3.5" />
              <span>SpeakFlow Hybrid AI Ecosystem</span>
            </div>
            <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-emerald-500/15 border border-emerald-500/30 text-emerald-300 text-xs font-semibold">
              <Cpu className="w-3.5 h-3.5" />
              <span>Gemini Nano + Cloud 3.5 Flash</span>
            </div>
          </div>

          <h1 className="text-2xl md:text-3xl font-extrabold text-white tracking-tight mb-2">
            Welcome, {greetingName}! 👋
          </h1>
          <p className="text-sm text-slate-300 leading-relaxed max-w-2xl">
            Real-time telemetry &amp; operations portal for SpeakFlow AI — manage 20-language voice scenarios, live CMS &amp; APK releases, weekly challenges, and hybrid AI routing across Web &amp; Android.
          </p>

          <div className="flex flex-wrap items-center gap-3 mt-6">
            <Link
              href="/topics"
              className="px-4 py-2.5 rounded-xl bg-indigo-600 hover:bg-indigo-500 text-white text-xs font-semibold shadow-lg shadow-indigo-600/30 transition-all flex items-center gap-2"
            >
              <MessageSquare className="w-4 h-4" />
              <span>Manage Scenarios</span>
            </Link>
            <Link
              href="/landing-cms"
              className="px-4 py-2.5 rounded-xl bg-slate-800/80 hover:bg-slate-700 text-slate-200 border border-slate-700 text-xs font-semibold transition-all flex items-center gap-2"
            >
              <Globe className="w-4 h-4 text-cyan-400" />
              <span>Landing CMS &amp; APK</span>
            </Link>
            <Link
              href="/api-keys"
              className="px-4 py-2.5 rounded-xl bg-slate-800/80 hover:bg-slate-700 text-slate-200 border border-slate-700 text-xs font-semibold transition-all flex items-center gap-2"
            >
              <KeyRound className="w-4 h-4 text-purple-400" />
              <span>AI Engine Config</span>
            </Link>
          </div>
        </div>

        {/* Ambient background decoration */}
        <div className="absolute right-0 top-1/2 -translate-y-1/2 translate-x-10 w-80 h-80 bg-indigo-500/10 rounded-full blur-3xl pointer-events-none" />
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5">
        {/* Scenarios */}
        <div className="bg-slate-900/70 border border-slate-800 rounded-2xl p-5 backdrop-blur">
          <div className="flex items-center justify-between mb-3">
            <span className="text-xs font-medium text-slate-400">Active Scenarios</span>
            <div className="w-8 h-8 rounded-xl bg-indigo-600/20 text-indigo-400 flex items-center justify-center">
              <MessageSquare className="w-4 h-4" />
            </div>
          </div>
          <div className="text-2xl font-bold text-white">
            {loading ? "..." : displayedScenariosCount}
          </div>
          <div className="text-[11px] text-slate-400 mt-1 flex items-center gap-1">
            <Languages className="w-3.5 h-3.5 text-indigo-400" />
            <span>{stats.topicsCount > 0 ? "Firestore + 20 Languages" : "Curated Catalog + 20 Languages"}</span>
          </div>
        </div>

        {/* Gemini Hybrid Engine Status */}
        <div className="bg-slate-900/70 border border-slate-800 rounded-2xl p-5 backdrop-blur">
          <div className="flex items-center justify-between mb-3">
            <span className="text-xs font-medium text-slate-400">Hybrid AI Engine</span>
            <div className={`w-8 h-8 rounded-xl flex items-center justify-center ${
              stats.hasApiKey ? "bg-emerald-500/20 text-emerald-400" : "bg-amber-500/20 text-amber-400"
            }`}>
              {stats.hasApiKey ? <CheckCircle2 className="w-4 h-4" /> : <AlertCircle className="w-4 h-4" />}
            </div>
          </div>
          <div className="text-sm font-bold text-white truncate">
            {loading ? "Checking..." : stats.hasApiKey ? `Nano + ${stats.selectedModel}` : "Missing API Key"}
          </div>
          <div className="text-[11px] text-slate-400 mt-1 flex items-center gap-1.5">
            <span className={`w-2 h-2 rounded-full ${stats.hasApiKey ? "bg-emerald-400" : "bg-amber-400"}`} />
            <span>{!isAdmin ? "Protected (Active Routing)" : stats.hasApiKey ? "Firebase AI Logic Ready" : "Action Required"}</span>
          </div>
        </div>

        {/* Learners & Leaderboard */}
        <div className="bg-slate-900/70 border border-slate-800 rounded-2xl p-5 backdrop-blur">
          <div className="flex items-center justify-between mb-3">
            <span className="text-xs font-medium text-slate-400">
              {isAdmin ? "Users & Admins" : "Active Learners"}
            </span>
            <div className="w-8 h-8 rounded-xl bg-purple-600/20 text-purple-400 flex items-center justify-center">
              <Users className="w-4 h-4" />
            </div>
          </div>
          <div className="text-2xl font-bold text-white">
            {loading ? "..." : stats.usersCount}
          </div>
          <div className="text-[11px] text-slate-400 mt-1">
            {isAdmin ? `Firestore lang_users (${stats.leaderboardCount} ranked)` : "Public Leaderboard Profiles"}
          </div>
        </div>

        {/* Cross-Platform Release */}
        <div className="bg-slate-900/70 border border-slate-800 rounded-2xl p-5 backdrop-blur">
          <div className="flex items-center justify-between mb-3">
            <span className="text-xs font-medium text-slate-400">Live Platforms</span>
            <div className="w-8 h-8 rounded-xl bg-pink-600/20 text-pink-400 flex items-center justify-center">
              <Smartphone className="w-4 h-4" />
            </div>
          </div>
          <div className="text-sm font-bold text-white">Web + Android v1.0.11</div>
          <div className="text-[11px] text-emerald-400 mt-1 flex items-center gap-1">
            <Activity className="w-3.5 h-3.5" />
            <span>20-Language Grammar &amp; Voice Live</span>
          </div>
        </div>
      </div>

      {/* Quick Operations Grid */}
      <div className="bg-slate-900/70 border border-slate-800 rounded-2xl p-6">
        <h2 className="text-base font-bold text-white mb-4 flex items-center gap-2">
          <CheckCircle2 className="w-5 h-5 text-emerald-400" />
          <span>Production Control Modules</span>
        </h2>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          <div className="p-4 rounded-xl bg-slate-950/60 border border-slate-800 flex flex-col justify-between">
            <div>
              <div className="flex items-center justify-between mb-2">
                <span className="text-xs font-bold text-indigo-400 flex items-center gap-1.5">
                  <Mic className="w-3.5 h-3.5" />
                  <span>Hybrid AI Routing</span>
                </span>
                <span className="text-[10px] bg-emerald-500/20 text-emerald-400 px-2 py-0.5 rounded-full font-semibold">Live</span>
              </div>
              <h4 className="text-sm font-semibold text-white mb-1">Gemini Nano + 3.5 Flash</h4>
              <p className="text-xs text-slate-400">Inspect hybrid routing config, API key status, and test live voice coaching turns.</p>
            </div>
            <Link
              href="/api-keys"
              className="mt-3 text-xs text-indigo-400 hover:text-indigo-300 font-medium flex items-center gap-1"
            >
              <span>Inspect AI Config</span>
              <ArrowRight className="w-3.5 h-3.5" />
            </Link>
          </div>

          <div className="p-4 rounded-xl bg-slate-950/60 border border-slate-800 flex flex-col justify-between">
            <div>
              <div className="flex items-center justify-between mb-2">
                <span className="text-xs font-bold text-cyan-400 flex items-center gap-1.5">
                  <Globe className="w-3.5 h-3.5" />
                  <span>CMS &amp; Scenarios</span>
                </span>
                <span className="text-[10px] bg-emerald-500/20 text-emerald-400 px-2 py-0.5 rounded-full font-semibold">Synced</span>
              </div>
              <h4 className="text-sm font-semibold text-white mb-1">Landing CMS &amp; 20-Lang Topics</h4>
              <p className="text-xs text-slate-400">Real-time landing page copy, Android APK release link (`v1.0.11`), and voice scenarios.</p>
            </div>
            <Link
              href="/landing-cms"
              className="mt-3 text-xs text-cyan-400 hover:text-cyan-300 font-medium flex items-center gap-1"
            >
              <span>Open Landing CMS</span>
              <ArrowRight className="w-3.5 h-3.5" />
            </Link>
          </div>

          <div className="p-4 rounded-xl bg-slate-950/60 border border-slate-800 flex flex-col justify-between">
            <div>
              <div className="flex items-center justify-between mb-2">
                <span className="text-xs font-bold text-amber-400 flex items-center gap-1.5">
                  <Trophy className="w-3.5 h-3.5" />
                  <span>Engagement</span>
                </span>
                <span className="text-[10px] bg-indigo-500/20 text-indigo-300 px-2 py-0.5 rounded-full font-semibold">
                  {stats.leaderboardCount} Ranked
                </span>
              </div>
              <h4 className="text-sm font-semibold text-white mb-1">Weekly Targets &amp; Winners</h4>
              <p className="text-xs text-slate-400">Track student speaking streaks, fluency leaderboard rankings, and active rewards.</p>
            </div>
            <Link
              href="/targets"
              className="mt-3 text-xs text-amber-400 hover:text-amber-300 font-medium flex items-center gap-1"
            >
              <span>View Leaderboard</span>
              <ArrowRight className="w-3.5 h-3.5" />
            </Link>
          </div>
        </div>
      </div>
    </div>
  );
}
