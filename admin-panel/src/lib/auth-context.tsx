"use client";

import React, { createContext, useContext, useEffect, useState } from "react";
import { User, onAuthStateChanged, signInAnonymously, signOut as firebaseSignOut } from "firebase/auth";
import { doc, getDoc, setDoc } from "firebase/firestore";
import { auth, db, COLLECTIONS } from "./firebase";
import { useRouter, usePathname } from "next/navigation";

export interface UserProfile {
  uid: string;
  email: string | null;
  displayName: string | null;
  role: "admin" | "user";
  createdAt: string;
}

interface AuthContextType {
  user: User | null;
  userProfile: UserProfile | null;
  loading: boolean;
  isAdmin: boolean;
  isJudgePreview: boolean;
  enterJudgePreview: () => Promise<void>;
  signOut: () => Promise<void>;
  refreshProfile: () => Promise<void>;
}

const JUDGE_PREVIEW_KEY = "speakflow_admin_judge_preview";

// Authorized administrator email allowlist
export const ADMIN_ALLOWLIST: string[] = [
  "janithad2@gmail.com",
  "admin@speakflow.ai",
  ...(process.env.NEXT_PUBLIC_ADMIN_EMAILS
    ? process.env.NEXT_PUBLIC_ADMIN_EMAILS.split(",").map((e) => e.trim().toLowerCase())
    : []),
];

export function isEmailAuthorizedAdmin(email: string | null | undefined): boolean {
  if (!email) return false;
  return ADMIN_ALLOWLIST.includes(email.toLowerCase().trim());
}

const AuthContext = createContext<AuthContextType>({
  user: null,
  userProfile: null,
  loading: true,
  isAdmin: false,
  isJudgePreview: false,
  enterJudgePreview: async () => {},
  signOut: async () => {},
  refreshProfile: async () => {},
});

export const AuthProvider = ({ children }: { children: React.ReactNode }) => {
  const [user, setUser] = useState<User | null>(null);
  const [userProfile, setUserProfile] = useState<UserProfile | null>(null);
  const [isJudgePreview, setIsJudgePreview] = useState(false);
  const [loading, setLoading] = useState(true);
  const router = useRouter();
  const pathname = usePathname();

  const fetchProfile = async (firebaseUser: User) => {
    try {
      const userDocRef = doc(db, COLLECTIONS.USERS, firebaseUser.uid);
      const snapshot = await getDoc(userDocRef);

      if (snapshot.exists()) {
        const data = snapshot.data() as UserProfile;
        setUserProfile(data);
        return data;
      } else {
        // Enforce Server-Side Allowlist: Only pre-authorized administrator emails get 'admin' role
        const isAuthorized = isEmailAuthorizedAdmin(firebaseUser.email);
        const newProfile: UserProfile = {
          uid: firebaseUser.uid,
          email: firebaseUser.email,
          displayName: firebaseUser.displayName || firebaseUser.email?.split("@")[0] || (firebaseUser.isAnonymous ? "Hackathon Judge" : "User"),
          role: isAuthorized ? "admin" : "user",
          createdAt: new Date().toISOString(),
        };
        await setDoc(userDocRef, newProfile);
        setUserProfile(newProfile);
        return newProfile;
      }
    } catch (err) {
      console.error("Error fetching user profile:", err);
      return null;
    }
  };

  useEffect(() => {
    if (typeof window !== "undefined") {
      try {
        if (sessionStorage.getItem(JUDGE_PREVIEW_KEY) === "1") {
          setIsJudgePreview(true);
        }
      } catch {}
    }
    const unsubscribe = onAuthStateChanged(auth, async (currentUser) => {
      setUser(currentUser);
      if (currentUser && !currentUser.isAnonymous) {
        await fetchProfile(currentUser);
      } else {
        setUserProfile(null);
      }
      setLoading(false);
    });

    return () => unsubscribe();
  }, []);

  const enterJudgePreview = async () => {
    setIsJudgePreview(true);
    if (typeof window !== "undefined") {
      try {
        sessionStorage.setItem(JUDGE_PREVIEW_KEY, "1");
      } catch {}
    }
    try {
      if (!auth.currentUser) {
        await signInAnonymously(auth);
      }
    } catch {
      // Fallback gracefully to local read-only judge preview if anonymous auth is disabled
    }
    router.push("/");
  };

  const refreshProfile = async () => {
    if (user && !user.isAnonymous) {
      await fetchProfile(user);
    }
  };

  const signOut = async () => {
    setIsJudgePreview(false);
    if (typeof window !== "undefined") {
      try {
        sessionStorage.removeItem(JUDGE_PREVIEW_KEY);
      } catch {}
    }
    try {
      await firebaseSignOut(auth);
    } catch {}
    setUser(null);
    setUserProfile(null);
    router.push("/login");
  };

  const isAdmin =
    !!user &&
    !user.isAnonymous &&
    userProfile?.role === "admin" &&
    isEmailAuthorizedAdmin(user.email);

  const hasPortalAccess = isAdmin || isJudgePreview;

  const isAuthPage = pathname === "/login";
  const isStudentApp = pathname.startsWith("/app");
  const isPublicLegalPage = pathname.startsWith("/privacy") || pathname.startsWith("/terms");
  const isPublicRoute = isAuthPage || isStudentApp || isPublicLegalPage;

  // Route protection
  useEffect(() => {
    if (!loading) {
      if (isStudentApp || isPublicLegalPage) return;

      if (!hasPortalAccess && !isAuthPage) {
        if (user && !user.isAnonymous && userProfile && !isAdmin) {
          router.push("/login?error=unauthorized");
        } else {
          router.push("/login");
        }
      }
    }
  }, [user, userProfile, loading, isAuthPage, isStudentApp, isPublicLegalPage, isAdmin, hasPortalAccess, router]);

  // Strict security gate: never render admin views until either real Admin or Judge Read-Only Preview is active
  if (!isPublicRoute && (loading || !hasPortalAccess)) {
    return (
      <AuthContext.Provider value={{ user, userProfile, loading, isAdmin, isJudgePreview, enterJudgePreview, signOut, refreshProfile }}>
        <div className="flex-1 min-h-screen bg-slate-950 text-slate-200 flex items-center justify-center p-6">
          <div className="max-w-sm w-full p-6 rounded-2xl bg-slate-900 border border-slate-800 text-center space-y-3 shadow-2xl">
            <div className="w-10 h-10 mx-auto border-2 border-indigo-500 border-t-transparent rounded-full animate-spin" />
            <h2 className="text-sm font-bold text-white tracking-tight">
              {loading ? "Verifying Administrator Session..." : "Administrator Access Required"}
            </h2>
            <p className="text-xs text-slate-400">
              {loading
                ? "Checking authorized SpeakFlow admin credentials."
                : "Redirecting to the secure SpeakFlow Admin Sign-In portal."}
            </p>
          </div>
        </div>
      </AuthContext.Provider>
    );
  }

  return (
    <AuthContext.Provider value={{ user, userProfile, loading, isAdmin, isJudgePreview, enterJudgePreview, signOut, refreshProfile }}>
      {children}
    </AuthContext.Provider>
  );
};

export function JudgePreviewBanner() {
  const { isAdmin, isJudgePreview, signOut } = useAuth();
  const pathname = usePathname();

  const isAuthPage = pathname === "/login";
  const isStudentApp = pathname.startsWith("/app");
  const isPublicLegalPage = pathname.startsWith("/privacy") || pathname.startsWith("/terms");
  const isPublicRoute = isAuthPage || isStudentApp || isPublicLegalPage;

  if (isPublicRoute || !isJudgePreview || isAdmin) return null;

  return (
    <div className="bg-amber-500/10 border-b border-amber-500/25 px-4 sm:px-6 py-2.5 text-xs text-amber-200 flex flex-wrap items-center justify-between gap-2 backdrop-blur-sm">
      <span>
        🔍 <strong>Judge Read-Only Preview Mode:</strong> Browsing public CMS, scenarios &amp; leaderboard telemetry. Database writes &amp; secret API keys remain protected by Firestore Admin Rules.
      </span>
      <button
        onClick={signOut}
        className="px-3 py-1 rounded-lg bg-amber-500/20 hover:bg-amber-500/30 text-amber-100 font-semibold transition-colors whitespace-nowrap"
      >
        Exit / Admin Sign In
      </button>
    </div>
  );
}

export const useAuth = () => useContext(AuthContext);
