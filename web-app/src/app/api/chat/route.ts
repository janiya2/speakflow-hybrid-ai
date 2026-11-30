import { NextRequest, NextResponse } from "next/server";
import { resolveLanguageBundle } from "@/lib/language-pack-20";

const VERIFIED_MODEL_PRIORITY = [
  "gemini-3.5-flash",
  "gemini-3.5-flash-lite",
  "gemini-flash-lite-latest",
  "gemini-3-flash-preview",
  "gemini-2.5-flash",
];

const RETIRED_MODELS = new Set([
  "gemini-1.5-flash",
  "gemini-1.5-pro",
  "gemini-2.0-flash",
  "gemini-2.5-flash-lite",
]);

const RATE_LIMIT_WINDOW_MS = 60_000;
const MAX_REQUESTS_PER_WINDOW = 25;
const MAX_SPOKEN_CHARS = 800;
const MAX_SCENARIO_CHARS = 1500;
const MAX_HISTORY_TURN_CHARS = 400;
const MAX_BODY_BYTES = 16_384;
const ipRequestLog = new Map<string, number[]>();

function getClientIp(req: NextRequest): string {
  const forwarded = req.headers.get("x-forwarded-for") || "";
  const firstIp = forwarded.split(",")[0]?.trim();
  return firstIp || req.headers.get("x-real-ip")?.trim() || "local-client";
}

function checkRateLimit(bucketKey: string): { allowed: boolean; retryAfterSec: number } {
  const now = Date.now();
  const windowStart = now - RATE_LIMIT_WINDOW_MS;
  const recent = (ipRequestLog.get(bucketKey) || []).filter((ts) => ts > windowStart);

  if (recent.length >= MAX_REQUESTS_PER_WINDOW) {
    const oldest = recent[0] || now;
    const retryAfterSec = Math.max(1, Math.ceil((oldest + RATE_LIMIT_WINDOW_MS - now) / 1000));
    ipRequestLog.set(bucketKey, recent);
    return { allowed: false, retryAfterSec };
  }

  recent.push(now);
  ipRequestLog.set(bucketKey, recent);

  if (ipRequestLog.size > 500) {
    ipRequestLog.forEach((timestamps: number[], key: string) => {
      if (timestamps.every((ts: number) => ts <= windowStart)) {
        ipRequestLog.delete(key);
      }
    });
  }
  return { allowed: true, retryAfterSec: 0 };
}

async function verifyFirebaseIdToken(idToken: string): Promise<string | null> {
  const firebaseWebKey =
    process.env.NEXT_PUBLIC_FIREBASE_API_KEY?.trim() || "AIzaSyAXlKI0I8yNMtHIFxKk3lC_hixfuZkj5_Y";
  try {
    const res = await fetch(
      `https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=${firebaseWebKey}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        signal: AbortSignal.timeout(3000),
        body: JSON.stringify({ idToken }),
      }
    );
    if (!res.ok) return null;
    const data = await res.json();
    return data?.users?.[0]?.localId || null;
  } catch {
    return null;
  }
}

function isAllowedOrigin(origin: string | null): boolean {
  if (!origin) return true;
  try {
    const { protocol, hostname } = new URL(origin);
    if (protocol !== "http:" && protocol !== "https:") return false;
    if (hostname === "localhost" || hostname === "127.0.0.1") return true;
    const configured = (process.env.ALLOWED_ORIGINS || "")
      .split(",")
      .map((s) => s.trim())
      .filter(Boolean);
    if (configured.includes(origin)) return true;
    return (
      hostname === "speakflow.innoxtools.com" ||
      hostname === "speakflow-hybrid-ai.vercel.app" ||
      (hostname.startsWith("speakflow-") && hostname.endsWith(".vercel.app"))
    );
  } catch {
    return false;
  }
}

function extractJsonObject(rawText: string): any {
  const cleaned = rawText
    .replace(/^\s*```(?:json)?/i, "")
    .replace(/```\s*$/i, "")
    .trim();
  try {
    return JSON.parse(cleaned);
  } catch {
    const start = cleaned.indexOf("{");
    const end = cleaned.lastIndexOf("}");
    if (start !== -1 && end > start) {
      return JSON.parse(cleaned.slice(start, end + 1));
    }
    throw new Error("Invalid JSON returned by model");
  }
}

export async function OPTIONS(req: NextRequest) {
  const origin = req.headers.get("origin");
  const allowOrigin = origin && isAllowedOrigin(origin) ? origin : "http://localhost:3001";
  return new NextResponse(null, {
    status: 204,
    headers: {
      "Access-Control-Allow-Origin": allowOrigin,
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type, Authorization, X-Firebase-AppCheck",
    },
  });
}

export async function POST(req: NextRequest) {
  try {
    // 1. Origin & Cross-Site Protection + Optional Firebase ID Token Verification
    const origin = req.headers.get("origin");
    const secFetchSite = req.headers.get("sec-fetch-site");
    const authHeader = req.headers.get("authorization") || "";
    const bearerToken = authHeader.startsWith("Bearer ") ? authHeader.slice(7).trim() : "";

    let verifiedUid: string | null = null;
    if (bearerToken) {
      verifiedUid = await verifyFirebaseIdToken(bearerToken);
      if (!verifiedUid) {
        return NextResponse.json({ error: "Invalid Firebase authentication token" }, { status: 401 });
      }
    }

    if ((secFetchSite === "cross-site" || (origin && !isAllowedOrigin(origin))) && !verifiedUid) {
      return NextResponse.json(
        { error: "Forbidden: Cross-site request requires valid Firebase authentication." },
        { status: 403 }
      );
    }

    // 2. Per-User / Per-IP Sliding-Window Rate Limiting
    const clientIp = getClientIp(req);
    const rateBucket = verifiedUid ? `uid:${verifiedUid}` : `ip:${clientIp}`;
    const rateCheck = checkRateLimit(rateBucket);
    if (!rateCheck.allowed) {
      return NextResponse.json(
        { error: "Rate limit exceeded. Please wait before sending more messages." },
        {
          status: 429,
          headers: { "Retry-After": String(rateCheck.retryAfterSec) },
        }
      );
    }

    // Explicit Request Payload Size Limit Guard (max 16 KB)
    const contentLengthHeader = Number(req.headers.get("content-length") || "0");
    if (Number.isFinite(contentLengthHeader) && contentLengthHeader > MAX_BODY_BYTES) {
      return NextResponse.json(
        { error: `Payload too large (max ${MAX_BODY_BYTES} bytes).` },
        { status: 413 }
      );
    }

    const rawBodyText = await req.text();
    if (Buffer.byteLength(rawBodyText, "utf8") > MAX_BODY_BYTES) {
      return NextResponse.json(
        { error: `Payload too large (max ${MAX_BODY_BYTES} bytes).` },
        { status: 413 }
      );
    }

    const bodyJson = JSON.parse(rawBodyText);
    const rawSpokenText = bodyJson?.spokenText;
    const rawLanguage = bodyJson?.language ?? "English";
    const rawScenario = bodyJson?.scenario ?? "";
    const drillModeEnabled = Boolean(bodyJson?.drillModeEnabled ?? true);
    const conversationHistory = bodyJson?.conversationHistory ?? [];
    const selectedModel = typeof bodyJson?.selectedModel === "string" ? bodyJson.selectedModel.trim() : "";

    if (!rawSpokenText || typeof rawSpokenText !== "string" || !rawSpokenText.trim()) {
      return NextResponse.json({ error: "Spoken text is required" }, { status: 400 });
    }
    if (rawSpokenText.trim().length > MAX_SPOKEN_CHARS) {
      return NextResponse.json(
        { error: `Spoken text exceeds maximum allowed length (${MAX_SPOKEN_CHARS} characters).` },
        { status: 400 }
      );
    }

    const spokenText = rawSpokenText.trim();
    const language = String(rawLanguage || "English").trim().slice(0, 40) || "English";
    const scenario = String(rawScenario || "").trim().slice(0, MAX_SCENARIO_CHARS);

    // Build deduplicated server-only key pool (never trust or log client-submitted secrets)
    const keySet = new Set<string>();
    const envPrimary = process.env.GEMINI_API_KEY?.trim();
    if (envPrimary && envPrimary.length > 10) keySet.add(envPrimary);
    const candidateKeys = Array.from(keySet);
    if (candidateKeys.length === 0) {
      return NextResponse.json(
        { error: "Server-side GEMINI_API_KEY environment variable not configured" },
        { status: 500 }
      );
    }

    const historyLines = Array.isArray(conversationHistory)
      ? conversationHistory
          .slice(-8)
          .map((turn: any) => {
            const roleLabel =
              String(turn?.sender || "").toLowerCase() === "user" ? "LEARNER" : "COACH";
            return `${roleLabel}: ${String(turn?.text || "").trim().slice(0, MAX_HISTORY_TURN_CHARS)}`;
          })
          .filter(Boolean)
      : [];

    const historyBlock =
      historyLines.length > 0
        ? `\nRECENT CONVERSATION HISTORY (do NOT repeat your previous questions or phrases):\n${historyLines.join("\n")}\n`
        : "";

    const isTargetedGrammarCall =
      scenario.includes("TARGETED GRAMMAR DRILL") ||
      scenario.includes("TARGETED CALL GRAMMAR REPAIR");

    const grammarFocusGuidance = isTargetedGrammarCall
      ? `
TARGETED GRAMMAR DRILL PEDAGOGY (CRITICAL):
- This is a focused Grammar Mastery Call, NOT generic small talk.
- Validate meaning briefly, explicitly check whether they used the target grammar structure accurately, and ask an engaging real-life follow-up question that naturally elicits the SAME target grammar rule in their next turn.`
      : "";

    const prompt = `You are a sharp, warm, realistic AI Language Coach conducting a live roleplay phone call in ${language}.
Scenario context: "${scenario || "Everyday Fluency & Conversation"}"
${historyBlock}
Learner just said: "${spokenText}"
Drill Mode active: ${drillModeEnabled}
${grammarFocusGuidance}

STRICT EVALUATION & CONVERSATION RULES:
1. STRICT TARGET LANGUAGE IMMERSION (${language}):
   - The user is practicing ${language}.
   - IF ${language} is NOT English and the learner spoke in English (or mixed language, e.g. "hey what you want to know", "can you help me", etc.):
     * DO NOT TEACH ENGLISH GRAMMAR! This is a ${language} practice session, NOT an English lesson!
     * Set "hasCorrection": true.
     * In "original": put what the user said in English.
     * In "correction": translate their thought into natural, everyday ${language}!
     * In "explanation": explain briefly in ${language} that we are practicing ${language} and how to say their thought in ${language}.
     * In "targetPhrase": put the short 2-5 word practice phrase in ${language}.
     * In "spokenReply": respond warmly in ${language}, saying how to express that thought in ${language} and asking them to repeat it.
     * In "nextQuestion": ask a follow-up question in ${language}.
   - IF the learner spoke in ${language}:
     * Inspect EVERY word for ${language} grammar, tense, particles, conjugations, prepositions, missing words, and phrasing errors.
     * NEVER overlook an error or falsely praise broken grammar! Whenever there is ANY error in ${language}, set "hasCorrection": true, give the natural fix in "correction", a clear 1-sentence reason in "explanation", a short practice chunk in "targetPhrase", and explicitly state the correction in "spokenReply".
     * Only set "hasCorrection": false when their ${language} sentence was accurate and natural, then advance the roleplay conversation naturally.
2. ZERO REPETITIVE STOCK PHRASES:
   - NEVER use generic cliché openers like "That sounds very clear and well phrased!", "Interesting point!", "Sounds exciting!", or "That's great!".
   - React specifically to the exact words/intent in "${spokenText}" and stay 100% consistent with RECENT CONVERSATION HISTORY.
   - NEVER repeat a question or wording already shown in RECENT CONVERSATION HISTORY.
3. KEEP IT CONCISE & SPOKEN IN PURE TARGET SCRIPT (${language}):
   - The roleplay language is strictly ${language}. Both "spokenReply" and "nextQuestion" MUST be written 100% in natural everyday ${language} using ONLY the native ${language} script (e.g. pure Sinhala script for Sinhala without weird/garbled words, pure Tamil script without mixing Bengali/Hindi letters, Arabic script for Arabic, Thai script for Thai, Cyrillic for Russian, Devanagari for Hindi). NEVER reply in English if ${language} is not English!
   - "spokenReply": 1–2 natural conversational sentences reacting directly to the meaning of what the learner actually said ("${spokenText}") in ${language} (plus a warm tip if corrected).
   - "nextQuestion": 1 concrete, scenario-grounded follow-up question advancing the roleplay in ${language} (do NOT duplicate inside spokenReply unless seamless).

Reply ONLY with valid JSON:
{
  "hasCorrection": boolean,
  "original": string,
  "correction": string,
  "explanation": string,
  "targetPhrase": string,
  "spokenReply": string,
  "nextQuestion": string
}`;

    // Build deduplicated candidate model chain honoring selectedModel properly
    const candidateModels: string[] = [...VERIFIED_MODEL_PRIORITY];
    if (
      selectedModel &&
      typeof selectedModel === "string" &&
      !RETIRED_MODELS.has(selectedModel)
    ) {
      const existingIdx = candidateModels.indexOf(selectedModel);
      if (existingIdx !== -1) candidateModels.splice(existingIdx, 1);
      candidateModels.unshift(selectedModel);
    }

    const nativeFallbackReply = resolveLanguageBundle(language).errorFallback;
    let lastError: any = null;

    for (const model of candidateModels) {
      const isGemma = model.startsWith("gemma");
      for (const apiKey of candidateKeys) {
        try {
          const response = await fetch(
            `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${apiKey}`,
            {
              method: "POST",
              signal: AbortSignal.timeout(6500),
              headers: { "Content-Type": "application/json" },
              body: JSON.stringify({
                contents: [{ role: "user", parts: [{ text: prompt }] }],
                generationConfig: {
                  temperature: 0.7,
                  maxOutputTokens: 750,
                  ...(isGemma
                    ? {}
                    : {
                        responseMimeType: "application/json",
                        thinkingConfig: { thinkingBudget: 0 },
                      }),
                },
              }),
            }
          );

          if (response.ok) {
            const data = await response.json();
            const rawText = data?.candidates?.[0]?.content?.parts?.[0]?.text?.trim() || "";
            if (!rawText) {
              lastError = `${model} returned empty candidate`;
              continue;
            }
            const parsed = extractJsonObject(rawText);
            return NextResponse.json({
              hasCorrection: Boolean(parsed.hasCorrection),
              original: typeof parsed.original === "string" ? parsed.original : "",
              correction: typeof parsed.correction === "string" ? parsed.correction : "",
              explanation: typeof parsed.explanation === "string" ? parsed.explanation : "",
              targetPhrase:
                typeof parsed.targetPhrase === "string"
                  ? parsed.targetPhrase
                  : parsed.correction || "",
              spokenReply:
                typeof parsed.spokenReply === "string" && parsed.spokenReply.trim()
                  ? parsed.spokenReply.trim()
                  : nativeFallbackReply,
              nextQuestion:
                typeof parsed.nextQuestion === "string" ? parsed.nextQuestion.trim() : "",
              modelIdentifier: model,
            });
          } else {
            const errTxt = await response.text();
            lastError = `${model} HTTP ${response.status}: ${errTxt.slice(0, 220)}`;
            // If 404 (unsupported/retired model), skip remaining keys for this dead model
            if (response.status === 404) break;
          }
        } catch (err: any) {
          lastError = err?.message || String(err);
        }
      }
    }

    return NextResponse.json(
      { error: "Cloud inference failed across candidate models", details: lastError },
      { status: 502 }
    );
  } catch (error: any) {
    console.error("API /api/chat error:", error);
    return NextResponse.json({ error: error?.message || "Internal server error" }, { status: 500 });
  }
}
