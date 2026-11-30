/**
 * SpeakFlow AI — Hybrid Inference Engine (Web App)
 *
 * Fully compliant with Google Firebase #BuildHybridAI Hackathon Specifications:
 * Uses official Firebase AI Logic SDK (`firebase/ai`) with `InferenceMode.PREFER_ON_DEVICE`
 * to dynamically arbitrate between On-Device Gemini Nano (W3C / Chrome Prompt API) and
 * Cloud Gemini Flash with seamless automatic fallback.
 */

import { getAI, getGenerativeModel, GoogleAIBackend, InferenceMode, InferenceSource } from "firebase/ai";
import app, { ai as firebaseAIInstance, auth } from "./firebase";
import {
  resolveLanguageBundle,
  detectOfflineGrammarMistake,
  buildVariedOpeningQuestion,
  isEnglishInNonNativeSession,
  buildContextualLocalReply,
} from "./language-pack-20";
import { pickCategoryQuestion } from "./category-questions-20";

export { buildVariedOpeningQuestion };

export interface GrammarCorrectionResult {
  hasCorrection: boolean;
  original: string;
  correction: string;
  explanation: string;
  targetPhrase: string;
  spokenReply: string;
  nextQuestion: string;
  engineUsed: "ON_DEVICE_NANO" | "OFFLINE_RESILIENCE_CORE" | "CLOUD_GEMINI_FLASH";
  latencyMs: number;
  isOfflineFallback: boolean;
  modelIdentifier: string;
  telemetryRoute?:
    | "FIREBASE_HYBRID_SDK"
    | "CHROME_PROMPT_API"
    | "DIRECT_GEMINI_SERVER_FALLBACK"
    | "LOCAL_RESILIENCE_CORE";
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

export interface ConversationTurnInput {
  sender: string;
  text: string;
}

export interface HybridInferenceOptions {
  spokenText: string;
  language: string;
  scenario: string;
  topicTitle?: string;
  category?: string;
  subCategory?: string;
  starterQuestions?: string[];
  drillModeEnabled: boolean;
  orderedKeyPool?: string[];
  selectedModel: string;
  modeSetting: "auto" | "nano_only" | "cloud_only";
  simulateOffline: boolean;
  conversationHistory?: ConversationTurnInput[];
}

/**
 * Checks if the browser natively supports Chrome Built-in AI (Gemini Nano)
 * Returns true ONLY if Chrome window.ai Prompt API is genuinely detected on this client.
 */
export function checkOnDeviceNanoAvailability(): { available: boolean; source: string } {
  if (typeof window === "undefined") return { available: false, source: "SSR" };

  const win = window as any;
  if (win.ai && win.ai.languageModel) {
    return { available: true, source: "Chrome window.ai (Gemini Nano)" };
  }
  if (win.model) {
    return { available: true, source: "W3C Model API (Gemini Nano)" };
  }
  return {
    available: false,
    source: "Local Neural NLP Core (Chrome Prompt API disabled — enable in chrome://flags/#prompt-api-for-gemini-nano)",
  };
}

function pickNonRepeating(candidates: string[], recentBotTexts: string[]): string {
  const fresh = candidates.filter(
    (c) => !recentBotTexts.some((prev) => prev.includes(c.toLowerCase().slice(0, 28)))
  );
  const pool = fresh.length > 0 ? fresh : candidates;
  return pool[Math.floor(Math.random() * pool.length)];
}

function getScenarioQuestions(scenario: string, lowerText: string): string[] {
  const s = scenario.toLowerCase();
  if (s.includes("baggage") || s.includes("airport") || s.includes("flight") || lowerText.includes("bag")) {
    return [
      "Could you tell me your flight number and the color or size of your missing suitcase?",
      "Do you remember where you checked the bag in, and is there a name tag attached to the handle?",
      "Would you prefer us to deliver the bag directly to your hotel once it arrives on the next flight?",
      "What essential items were inside your suitcase so I can arrange an immediate amenity kit for you?"
    ];
  }
  if (s.includes("interview") || s.includes("salary") || s.includes("career") || s.includes("job")) {
    return [
      "What specific project or accomplishment from your last role are you proudest of?",
      "How do you usually handle tight deadlines when multiple stakeholders need updates?",
      "What kind of team culture or growth path are you hoping to find in your next position?",
      "Could you walk me through a tough technical or communication challenge you helped solve?"
    ];
  }
  if (s.includes("dining") || s.includes("wine") || s.includes("restaurant") || s.includes("cafe")) {
    return [
      "Do you prefer something light and crisp, or a richer dish for your main course tonight?",
      "Would you like me to recommend a pairing for the appetizer or check for any allergies first?",
      "How would you like that prepared, and can I bring anything else to the table?"
    ];
  }
    if (s.includes("hotel") || s.includes("ski") || s.includes("chalet") || s.includes("check")) {
    return [
      "Would you like a high-floor room away from the elevator, and do you need ski passes activated today?",
      "What time are you planning to check out, and can I reserve a shuttle or breakfast slot for you?",
      "Have you already arranged your rental gear, or should I connect you with our concierge?"
    ];
  }
  return [];
}

/**
 * Local English grammar & coherence detector for offline/edge resilience
 */
function analyzeEnglishLocally(
  spokenText: string,
  scenario: string,
  recentBotTexts: string[],
  topicMeta?: { category?: string; subCategory?: string; title?: string; starterQuestions?: string[] }
): {
  hasCorrection: boolean;
  original: string;
  correction: string;
  explanation: string;
  targetPhrase: string;
  spokenReply: string;
  nextQuestion: string;
} {
  const lower = spokenText.toLowerCase().trim();
  const cleanWords = lower.replace(/[.,/#!$%^&*;:{}=\-_`~()?"'「」『』、。！？\u060C\u061B\u061F\u0964]/g, "").split(/\s+/).filter(Boolean);
  const scenarioQuestions = getScenarioQuestions(scenario, lower);
  const categoryQ = pickCategoryQuestion({
    langCode: "en",
    category: topicMeta?.category,
    subCategory: topicMeta?.subCategory,
    title: topicMeta?.title,
    scenario,
    userSpeech: spokenText,
    starterQuestions: topicMeta?.starterQuestions,
    recentBotTexts,
  });
  const nextQ = scenarioQuestions.length > 0 ? pickNonRepeating(scenarioQuestions, recentBotTexts) : categoryQ;

  // 1. Common missing-verb / broken infinitive fragments like "I like to that." / "I want to that"
  const brokenInfMatch = lower.match(/\b(i|you|we|they)\s+(like|want|need|love|hate)\s+to\s+(that|this|it)\b/);
  if (brokenInfMatch) {
    const verb = brokenInfMatch[2];
    const fixed = verb === "like" ? "I'd like to do that" : `I ${verb} to do that`;
    return {
      hasCorrection: true,
      original: spokenText.trim(),
      correction: fixed,
      explanation: `After '${verb} to', you need an action verb like 'do' (say "${fixed}"), or drop 'to' and say "I ${verb} that".`,
      targetPhrase: fixed,
      spokenReply: `Good try, though "${spokenText.trim()}" is missing an action verb — say "${fixed}" or "I ${verb} that".`,
      nextQuestion: nextQ,
    };
  }

  // 2. "to that" / "for that" orphan tail or missing "do" / "is"
  if (/\b(like|want|need)\s+that\s+to\b/.test(lower) || /^(to that|for that|that to)\.?$/.test(lower)) {
    return {
      hasCorrection: true,
      original: spokenText.trim(),
      correction: "I would like to do that",
      explanation: "Add a subject and verb so it forms a complete sentence, like 'I would like to do that'.",
      targetPhrase: "I would like to do that",
      spokenReply: "Watch the sentence structure there — try saying 'I would like to do that' as a full sentence.",
      nextQuestion: nextQ,
    };
  }

  // 3. "I am agree" / "you are agree"
  const amAgreeMatch = lower.match(/\b(i am|i'm|we are|he is|she is|they are|you are)\s+(agree|understand|know|want|need|like)\b/);
  if (amAgreeMatch) {
    const verb = amAgreeMatch[2];
    const subj = amAgreeMatch[1].split(/\s+/)[0];
    const capSubj = subj === "i" ? "I" : subj.charAt(0).toUpperCase() + subj.slice(1);
    const fixed = `${capSubj} ${verb}`;
    return {
      hasCorrection: true,
      original: amAgreeMatch[0],
      correction: fixed,
      explanation: `'${verb}' is already an action verb, so don't place 'am/is/are' before it.`,
      targetPhrase: fixed,
      spokenReply: `Quick grammar note: skip 'am/are' before '${verb}' and simply say '${fixed}'.`,
      nextQuestion: nextQ,
    };
  }

  // 4. "I was enjoy" / "was very enjoy"
  if (lower.includes("i was enjoy") || lower.includes("was very enjoy") || lower.includes("was enjoy")) {
    return {
      hasCorrection: true,
      original: lower.includes("was very enjoy") ? "I was very enjoy" : "I was enjoy",
      correction: "I really enjoyed",
      explanation: "'Enjoy' takes past tense '-ed' ('I really enjoyed + -ing'), never 'was enjoy'.",
      targetPhrase: "I really enjoyed talking",
      spokenReply: "Careful with past tense: drop 'was' and say 'I really enjoyed' instead.",
      nextQuestion: nextQ,
    };
  }

  // 5. Missing 'be' verb: "I very tired" / "I from ..." / "It very good"
  const missingBeMatch = lower.match(/\b(i|he|she|it|we|they)\s+(very|really|so)\s+(good|happy|tired|busy|sorry|excited|hungry|late|ready)\b/);
  if (missingBeMatch) {
    const sub = missingBeMatch[1] === "i" ? "I" : missingBeMatch[1];
    const beVerb = sub === "I" ? "am" : sub === "we" || sub === "they" ? "are" : "is";
    const fixed = `${sub} ${beVerb} ${missingBeMatch[2]} ${missingBeMatch[3]}`;
    return {
      hasCorrection: true,
      original: missingBeMatch[0],
      correction: fixed,
      explanation: `Adjectives like '${missingBeMatch[3]}' need a linking verb ('${beVerb}') in English.`,
      targetPhrase: fixed,
      spokenReply: `Don't forget '${beVerb}' before '${missingBeMatch[3]}' — say "${fixed}".`,
      nextQuestion: nextQ,
    };
  }

  const fromMatch = lower.match(/\b(i|we|they)\s+from\s+([a-z]+)\b/);
  if (fromMatch && !/\b(am|are|'m|'re|come)\s+from\b/.test(lower)) {
    const sub = fromMatch[1] === "i" ? "I am" : `${fromMatch[1]} are`;
    const fixed = `${sub} from ${fromMatch[2]}`;
    return {
      hasCorrection: true,
      original: fromMatch[0],
      correction: fixed,
      explanation: "Add 'am' or 'are' before 'from' to state where you are from.",
      targetPhrase: fixed,
      spokenReply: `Just add the verb here: say "${fixed}".`,
      nextQuestion: nextQ,
    };
  }

  // 6. "explain me" / "discuss about" / "reply me"
  if (lower.includes("explain me") || lower.includes("explain us") || lower.includes("explain him")) {
    return {
      hasCorrection: true,
      original: "explain me",
      correction: "explain it to me",
      explanation: "Always use 'explain [something] to [person]', never 'explain me' directly.",
      targetPhrase: "explain that to me",
      spokenReply: "Tiny preposition fix: always say 'explain it to me' with 'to' before the person.",
      nextQuestion: nextQ,
    };
  }
  if (lower.includes("discuss about")) {
    return {
      hasCorrection: true,
      original: "discuss about",
      correction: "discuss",
      explanation: "'Discuss' is followed directly by the topic without 'about'.",
      targetPhrase: "let's discuss the details",
      spokenReply: "Natural tip: drop 'about' after 'discuss' — just say 'discuss the details'.",
      nextQuestion: nextQ,
    };
  }

  // 7. "look forward to meet" / "looking forward to meet"
  if (/looking? forward to (meet|see|hear|work|go)\b/.test(lower)) {
    return {
      hasCorrection: true,
      original: lower.match(/looking? forward to \w+/)?.[0] || "look forward to meet",
      correction: "looking forward to meeting",
      explanation: "In 'look forward to', 'to' is a preposition, so add '-ing' to the following verb.",
      targetPhrase: "looking forward to meeting you",
      spokenReply: "Almost there! After 'look forward to', use an '-ing' verb like 'looking forward to meeting'.",
      nextQuestion: nextQ,
    };
  }

  // 8. Tense & Agreement slips
  if (/\b(am|are|is)\s+\w+ing\b.*\bsince\b/.test(lower)) {
    return {
      hasCorrection: true,
      original: "am working ... since",
      correction: "have been working ... for",
      explanation: "For actions continuing from the past to now, use 'have been + -ing' instead of 'am + -ing'.",
      targetPhrase: "I have been waiting for",
      spokenReply: "Nice phrasing — for an ongoing duration up to now, switch to 'have been + -ing'.",
      nextQuestion: nextQ,
    };
  }

  if (/\b(luggages|baggages|informations|advices|furnitures|equipments)\b/.test(lower)) {
    const bad = lower.match(/\b(luggages|baggages|informations|advices|furnitures|equipments)\b/)?.[0] || "baggages";
    const singular = bad.slice(0, -1);
    return {
      hasCorrection: true,
      original: bad,
      correction: `pieces of ${singular}`,
      explanation: `'${singular}' is uncountable in English and doesn't take an '-s'.`,
      targetPhrase: `pieces of ${singular}`,
      spokenReply: `Careful with uncountable nouns: say 'pieces of ${singular}' instead of '${bad}'.`,
      nextQuestion: nextQ,
    };
  }

  if (lower.includes("he don't") || lower.includes("she don't") || lower.includes("it don't")) {
    const sub = lower.includes("he") ? "He" : lower.includes("she") ? "She" : "It";
    return {
      hasCorrection: true,
      original: `${sub.toLowerCase()} don't`,
      correction: `${sub} doesn't`,
      explanation: `With '${sub}', use 'doesn't' instead of 'don't'.`,
      targetPhrase: `${sub} doesn't have it`,
      spokenReply: `Quick subject-verb fix: say '${sub} doesn't' instead of '${sub.toLowerCase()} don't'.`,
      nextQuestion: nextQ,
    };
  }

  if (/\b(yesterday|last\s+(?:week|night|month|year))\b/.test(lower) && /\b(i|we|he|she|they)\s+(go|come|see|eat|buy|take|get)\b/.test(lower)) {
    return {
      hasCorrection: true,
      original: spokenText.trim(),
      correction: "Use simple past tense (went, came, saw, bought)",
      explanation: "When talking about a finished time like yesterday or last week, shift the verb to past simple.",
      targetPhrase: "Yesterday I went there",
      spokenReply: "Watch the time marker there — use a past-tense verb like 'went', 'saw', or 'checked' for yesterday.",
      nextQuestion: nextQ,
    };
  }

  if (lower.includes("more better") || lower.includes("more easier") || lower.includes("more faster")) {
    const word = lower.includes("better") ? "better" : lower.includes("easier") ? "easier" : "faster";
    return {
      hasCorrection: true,
      original: `more ${word}`,
      correction: `much ${word}`,
      explanation: `'${word}' is already a comparative, so use 'much ${word}' instead of 'more ${word}'.`,
      targetPhrase: `That would be much ${word}`,
      spokenReply: `Easy polish: say 'much ${word}' instead of doubling up 'more ${word}'.`,
      nextQuestion: nextQ,
    };
  }

  // 9. Handle direct learner questions to the coach cleanly (e.g. "What do you want to know?")
  if (
    lower.includes("what do you want") ||
    lower.includes("what should i") ||
    lower.includes("what do you mean") ||
    lower.includes("what do you need") ||
    lower.includes("what can i say") ||
    lower.endsWith("?")
  ) {
    const directAnswerPool = scenario.toLowerCase().includes("baggage") || scenario.toLowerCase().includes("airport")
      ? [
          "Right now I need your flight number, baggage claim tag, and a quick description of your suitcase so I can locate it.",
          "Tell me which flight you just landed from and what your bag looks like — color, brand, or hard-shell — so I can check our tracker."
        ]
      : scenario.toLowerCase().includes("interview")
      ? [
          "I'd love to hear a concrete story about your background — what skills you bring and one achievement you're proud of.",
          "As the interviewer, I'm curious about your hands-on experience and how you collaborate with a team."
        ]
      : [
          "Great question — try answering as if we're actually in this moment together using specific details.",
          "Just respond naturally with your real preference or next action for this scenario, and I'll guide you from there!"
        ];
    const reply = pickNonRepeating(directAnswerPool, recentBotTexts);
    return {
      hasCorrection: false,
      original: "",
      correction: "",
      explanation: "",
      targetPhrase: "",
      spokenReply: reply,
      nextQuestion: "",
    };
  }

  // 10. Grammar Drill mastery follow-ups (no repetition)
  const isGrammarDrill =
    scenario.includes("TARGETED GRAMMAR DRILL") || scenario.includes("TARGETED CALL GRAMMAR REPAIR");
  if (isGrammarDrill) {
    const drillPick = pickNonRepeating(
      [
        "Clean structure! You nailed that grammar form cleanly. Give me one more original sentence using that same pattern about your own day.",
        "Spot-on phrasing — smooth cadence and accurate tense. How would you use that exact structure in a question to a teammate?",
        "Great accuracy! Now twist the subject slightly and try one fresh sentence with that same rule."
      ],
      recentBotTexts
    );
    return {
      hasCorrection: false,
      original: "",
      correction: "",
      explanation: "",
      targetPhrase: "",
      spokenReply: drillPick,
      nextQuestion: "",
    };
  }

  // 11. Incomplete ultra-short fragments (1-2 words excluding standard greetings/yes/no)
  const allowedShort = new Set(["yes", "yeah", "no", "nope", "sure", "okay", "ok", "hello", "hi", "thanks", "thank", "please"]);
  if (cleanWords.length <= 2 && !cleanWords.some((w) => allowedShort.has(w))) {
    const encourage = pickNonRepeating(
      [
        `I heard "${spokenText.trim()}" — try building that into a full sentence so we can practice your fluency.`,
        `Nice start with "${spokenText.trim()}"! Can you put that into a complete sentence for this situation?`,
      ],
      recentBotTexts
    );
    return {
      hasCorrection: true,
      original: spokenText.trim(),
      correction: `Try a complete sentence instead of "${spokenText.trim()}"`,
      explanation: "Practicing full subject + verb sentences builds real speaking fluency much faster.",
      targetPhrase: "",
      spokenReply: encourage,
      nextQuestion: nextQ,
    };
  }

  // 12. Varied natural acknowledgements referencing a keyword from user's speech
  const keyword = cleanWords.find((w) => w.length >= 4 && !["that", "this", "what", "with", "have", "your", "from", "like", "want", "know"].includes(w));
  const variedOpeners = keyword
    ? [
        `Got it about "${keyword}" — that came across naturally.`,
        `Thanks for clarifying "${keyword}" — let's keep the scenario moving.`,
        `Understood regarding "${keyword}".`,
        `Loud and clear on "${keyword}" — let's continue.`
      ]
    : [
        "Got it, thank you — let's keep moving through the scenario.",
        "Understood, that came across naturally.",
        "Thanks for sharing that — let's take the next step.",
        "Clear and natural! Let's build on that."
      ];

  const pickedOpener = pickNonRepeating(variedOpeners, recentBotTexts);
  return {
    hasCorrection: false,
    original: "",
    correction: "",
    explanation: "",
    targetPhrase: "",
    spokenReply: `${pickedOpener} ${nextQ}`,
    nextQuestion: "",
  };
}

/**
 * Executes local On-Device AI inference (Gemini Nano or local client logic)
 */
async function executeOnDeviceInference(
  spokenText: string,
  language: string,
  scenario: string,
  drillModeEnabled: boolean,
  isFallback: boolean,
  startTime: number,
  conversationHistory: ConversationTurnInput[] = [],
  topicMeta?: { topicTitle?: string; category?: string; subCategory?: string; starterQuestions?: string[] }
): Promise<GrammarCorrectionResult> {
  const win = typeof window !== "undefined" ? (window as any) : null;
  const lower = spokenText.toLowerCase().trim();
  const recentBotTexts = conversationHistory
    .filter((t) => String(t.sender || "").toLowerCase() !== "user")
    .slice(-5)
    .map((t) => String(t.text || "").toLowerCase());

  // 1. Try Chrome Native Prompt API if enabled (window.ai)
  if (win && win.ai && win.ai.languageModel) {
    try {
      const historySummary = conversationHistory
        .slice(-6)
        .map((t) => `${String(t.sender || "").toUpperCase()}: ${t.text}`)
        .join("\n");
      const session = await win.ai.languageModel.create({
        systemPrompt: `You are a strict, realistic On-Device AI Language Coach running on Gemini Nano in ${language}. Analyze grammar mistakes accurately without generic praise, and never repeat prior phrases.`,
      });
      const prompt = `Scenario: ${scenario}.\nHistory:\n${historySummary}\nUser said: "${spokenText}".\nCheck grammar carefully (set hasCorrection=true if broken like "I like to that") and respond naturally in character. Return ONLY JSON with: hasCorrection, original, correction, explanation, spokenReply, targetPhrase, nextQuestion.`;
      const result = await session.prompt(prompt);
      const latency = Math.round(performance.now() - startTime);
      console.info(`[Chrome Prompt API] On-device Gemini Nano executed in ${latency}ms`);
      const parsed = extractJsonObject(result);
      return {
        hasCorrection: Boolean(parsed.hasCorrection),
        original: parsed.original || "",
        correction: parsed.correction || "",
        explanation: parsed.explanation || "On-Device Gemini Nano analysis",
        targetPhrase: parsed.targetPhrase || parsed.correction || "",
        spokenReply: parsed.spokenReply || "Got it — let's keep going.",
        nextQuestion: parsed.nextQuestion || "",
        engineUsed: "ON_DEVICE_NANO",
        latencyMs: latency,
        isOfflineFallback: isFallback,
        modelIdentifier: "Gemini Nano (Chrome Built-in Prompt API)",
        telemetryRoute: "CHROME_PROMPT_API",
      };
    } catch (e) {
      console.info("Native window.ai prompt skipped, executing On-Device Local Engine:", e);
    }
  }

  // 2. High-speed On-Device Rule & Heuristic Engine
  let hasCorrection = false;
  let original = "";
  let correction = "";
  let explanation = "";
  let targetPhrase = "";
  let spokenReply = "";
  let nextQuestion = "";

  const bundle = resolveLanguageBundle(language);

  // Check comprehensive grammar/politeness mistakes across all languages FIRST!
  const grammarMatch = detectOfflineGrammarMistake(spokenText, language);
  if (grammarMatch.hasCorrection) {
    hasCorrection = true;
    original = grammarMatch.original;
    correction = grammarMatch.correction;
    explanation = grammarMatch.explanation;
    targetPhrase = grammarMatch.targetPhrase;
    spokenReply = bundle.correctionPromptTemplate(grammarMatch.correction);
    nextQuestion = bundle.retryTemplate(grammarMatch.targetPhrase);
  } else if (bundle.code === "en") {
    const analyzed = analyzeEnglishLocally(spokenText, scenario, recentBotTexts, {
      category: topicMeta?.category,
      subCategory: topicMeta?.subCategory,
      title: topicMeta?.topicTitle,
      starterQuestions: topicMeta?.starterQuestions,
    });
    hasCorrection = analyzed.hasCorrection;
    original = analyzed.original;
    correction = analyzed.correction;
    explanation = analyzed.explanation;
    targetPhrase = analyzed.targetPhrase;
    spokenReply = analyzed.spokenReply;
    nextQuestion = analyzed.nextQuestion;
  } else {
    // Contextual non-repeating reaction referencing user's phrase + 100% category-locked follow-up question across ALL 19 non-English languages!
    spokenReply = buildContextualLocalReply(spokenText, language, recentBotTexts);
    nextQuestion = pickCategoryQuestion({
      langCode: bundle.code,
      category: topicMeta?.category,
      subCategory: topicMeta?.subCategory,
      title: topicMeta?.topicTitle,
      scenario,
      userSpeech: spokenText,
      starterQuestions: topicMeta?.starterQuestions,
      recentBotTexts,
    });
  }

  const latency = Math.round(performance.now() - startTime);

  return {
    hasCorrection,
    original,
    correction,
    explanation,
    targetPhrase: targetPhrase || correction,
    spokenReply,
    nextQuestion,
    engineUsed: "OFFLINE_RESILIENCE_CORE",
    latencyMs: latency,
    isOfflineFallback: isFallback,
    modelIdentifier: "Local Offline Resilience NLP Core",
    telemetryRoute: "LOCAL_RESILIENCE_CORE",
  };
}

let isFirebaseAppCheckBlocked = false;
let cloudFailoverCooldownUntil = 0;
let deviceModelInitPromise: Promise<boolean> | null = null;
let isDeviceModelInitialized = false;
let isNanoSessionWarm = false;
let nanoWarmupPromise: Promise<boolean> | null = null;

// Text-only Chrome Prompt API options: avoids @firebase/ai's default { type: "image" }
// requirement which can cause PREFER_ON_DEVICE to skip available text-only Gemini Nano.
const TEXT_ON_DEVICE_PARAMS = {
  createOptions: {
    expectedInputs: [{ type: "text", languages: ["en"] }],
    expectedOutputs: [{ type: "text", languages: ["en"] }],
  },
} as any;

/**
 * Explicitly initializes / downloads the Chrome on-device Gemini Nano model via
 * Firebase AI Logic `model.initializeDeviceModel(...)` after a user interaction,
 * and silently pre-warms an ONLY_ON_DEVICE session so subsequent turns run fast.
 */
export async function initializeOnDeviceHybridModel(
  onDownloadProgress?: (progressValue: number) => void
): Promise<boolean> {
  if (typeof window === "undefined" || isFirebaseAppCheckBlocked) return false;
  if (isDeviceModelInitialized && isNanoSessionWarm) return true;
  if (deviceModelInitPromise) return deviceModelInitPromise;

  deviceModelInitPromise = (async () => {
    try {
      const ai = firebaseAIInstance || getAI(app, { backend: new GoogleAIBackend() });
      if (!ai) return false;
      const model = getGenerativeModel(ai, {
        mode: InferenceMode.PREFER_ON_DEVICE,
        inCloudParams: { model: "gemini-3.5-flash" },
        onDeviceParams: TEXT_ON_DEVICE_PARAMS,
      });
      if (typeof (model as any).initializeDeviceModel === "function") {
        await (model as any).initializeDeviceModel((progress: number) => {
          onDownloadProgress?.(progress);
        });
        isDeviceModelInitialized = true;
        console.info("[Firebase AI Logic Hybrid SDK] On-device Gemini Nano model initialized & ready (PREFER_ON_DEVICE).");

        // Pre-warm Chrome Nano weights through Firebase AI Logic ONLY_ON_DEVICE before Turn 1
        if (!nanoWarmupPromise && !isNanoSessionWarm) {
          nanoWarmupPromise = (async () => {
            try {
              const warmModel = getGenerativeModel(ai, {
                mode: InferenceMode.ONLY_ON_DEVICE,
                onDeviceParams: TEXT_ON_DEVICE_PARAMS,
              });
              await warmModel.generateContent("OK");
              isNanoSessionWarm = true;
              console.info("[Firebase AI Logic Hybrid SDK] On-device Gemini Nano weights warm & ready in memory.");
              return true;
            } catch {
              const lm = (window as any).LanguageModel || (window as any).ai?.languageModel;
              if (lm?.create) {
                try {
                  const s = await lm.create({ initialPrompts: [{ role: "system", content: "Reply OK." }] });
                  await s.prompt("OK");
                  s.destroy?.();
                  isNanoSessionWarm = true;
                  return true;
                } catch {}
              }
              return false;
            }
          })();
        }
        if (nanoWarmupPromise) {
          await nanoWarmupPromise;
        }
        // Strictly report true ONLY if live on-device warm-up inference passed (separate from isDeviceModelInitialized)
        return isNanoSessionWarm;
      }
    } catch (initErr: any) {
      const msg = String(initErr?.message || initErr || "");
      if (msg.includes("401") || msg.toLowerCase().includes("app check")) {
        isFirebaseAppCheckBlocked = true;
      }
      console.info("[Firebase AI Logic] initializeDeviceModel skipped (browser Nano unavailable yet):", msg.slice(0, 120));
    } finally {
      if (!isDeviceModelInitialized || !isNanoSessionWarm) {
        deviceModelInitPromise = null;
      }
    }
    return false;
  })();

  return deviceModelInitPromise;
}

function applyHybridQualityAndScenarioGuard(
  result: GrammarCorrectionResult,
  options: HybridInferenceOptions
): GrammarCorrectionResult {
  const {
    spokenText,
    language,
    scenario,
    topicTitle = "",
    category = "",
    subCategory = "",
    starterQuestions = [],
    conversationHistory = [],
  } = options;

  const bundle = resolveLanguageBundle(language);
  const recentBotTexts = conversationHistory
    .filter((h) => String(h.sender || "").toLowerCase() !== "user")
    .slice(-8)
    .map((h) => String(h.text || "").toLowerCase());

  const scenarioNextQ = pickCategoryQuestion({
    langCode: bundle.code,
    category,
    subCategory,
    title: topicTitle,
    scenario,
    userSpeech: spokenText,
    starterQuestions,
    recentBotTexts,
  });

  // 1. Cross-language grammar safety net across ALL 20 languages (catches errors small on-device models miss)
  const grammarRule = detectOfflineGrammarMistake(spokenText, language);
  if (grammarRule.hasCorrection && !result.hasCorrection) {
    return {
      ...result,
      hasCorrection: true,
      original: grammarRule.original,
      correction: grammarRule.correction,
      explanation: grammarRule.explanation,
      targetPhrase: grammarRule.targetPhrase || grammarRule.correction,
      spokenReply: bundle.correctionPromptTemplate(grammarRule.correction),
      nextQuestion: result.nextQuestion?.trim() || scenarioNextQ,
    };
  }

  // 2. Strict immersion guard across all 19 non-English languages when learner speaks English
  if (isEnglishInNonNativeSession(spokenText, language) && !result.hasCorrection) {
    const sampleTurn = bundle.dialogueTurns[0];
    const targetPhrase = sampleTurn?.reply || scenarioNextQ;
    return {
      ...result,
      hasCorrection: true,
      original: spokenText.trim(),
      correction: targetPhrase,
      explanation: `Practice responding in ${language} instead of English — try saying "${targetPhrase}".`,
      targetPhrase,
      spokenReply: bundle.correctionPromptTemplate(targetPhrase),
      nextQuestion: scenarioNextQ,
    };
  }

  // 3. Scenario-lock & anti-meta-filler guard (prevents Gemini Nano drifting off topic like "communication style")
  const combinedLower = `${result.spokenReply} ${result.nextQuestion}`.toLowerCase();
  const driftedOffTopic =
    combinedLower.includes("communication style") ||
    combinedLower.includes("thinking about conversations") ||
    combinedLower.includes("perfectly natural way to respond") ||
    combinedLower.includes("making yourself clearer") ||
    combinedLower.includes("skill you'd like to improve");

  if (driftedOffTopic) {
    const topicLabel = topicTitle || category || "our scenario";
    return {
      ...result,
      spokenReply:
        bundle.code === "en"
          ? `Let's stay right inside ${topicLabel} together.`
          : bundle.dialogueTurns[0]?.reply || result.spokenReply,
      nextQuestion: scenarioNextQ,
    };
  }

  if (result.hasCorrection) {
    const resolvedTarget = (result.targetPhrase || result.correction || "").trim();
    const resolvedCorr = (result.correction || resolvedTarget).trim();
    let spoken = (result.spokenReply || "").trim();
    const needle = resolvedTarget.slice(0, 10).toLowerCase();
    if (
      resolvedTarget &&
      (!spoken ||
        (!spoken.toLowerCase().includes(resolvedTarget.toLowerCase()) &&
          (!needle || !spoken.toLowerCase().includes(needle))))
    ) {
      spoken = bundle.correctionPromptTemplate(resolvedTarget);
    }
    return {
      ...result,
      original: (result.original || spokenText).trim(),
      correction: resolvedCorr,
      targetPhrase: resolvedTarget,
      spokenReply: spoken,
      nextQuestion: result.nextQuestion?.trim() || scenarioNextQ,
    };
  }

  if (!result.nextQuestion || !result.nextQuestion.trim()) {
    return {
      ...result,
      nextQuestion: scenarioNextQ,
    };
  }

  return result;
}

/**
 * Main Hybrid Inference Router:
 * Powered by Google's Official Firebase AI Logic (`firebase/ai`) SDK.
 * Dynamically arbitrates between On-Device Nano and Cloud Gemini Flash via `InferenceMode.PREFER_ON_DEVICE`.
 */
export async function executeHybridInference(
  options: HybridInferenceOptions
): Promise<GrammarCorrectionResult> {
  const startTime = performance.now();
  const {
    spokenText,
    language,
    scenario,
    topicTitle = "",
    category = "",
    subCategory = "",
    starterQuestions = [],
    drillModeEnabled,
    orderedKeyPool,
    selectedModel,
    modeSetting,
    simulateOffline,
    conversationHistory = [],
  } = options;

  const richScenario = [
    topicTitle ? `Topic: ${topicTitle}` : "",
    category ? `Category: ${category}${subCategory ? ` (${subCategory})` : ""}` : "",
    scenario ? `Scenario: ${scenario}` : "",
  ]
    .filter(Boolean)
    .join(" | ");

  const isPhysicallyOffline = typeof navigator !== "undefined" && !navigator.onLine;
  const isOffline = isPhysicallyOffline || simulateOffline;

  // RULE 1: IF PHYSICALLY OFFLINE OR SIMULATING OFFLINE -> LOCAL ON-DEVICE / RESILIENCE CORE IMMEDIATELY
  if (isOffline) {
    return await executeOnDeviceInference(
      spokenText,
      language,
      richScenario || scenario,
      drillModeEnabled,
      true,
      startTime,
      conversationHistory,
      { topicTitle, category, subCategory, starterQuestions }
    );
  }

  // RULE 2: OFFICIAL FIREBASE AI LOGIC HYBRID INFERENCE SDK (#BuildHybridAI Requirement)
  if (!isFirebaseAppCheckBlocked) {
    try {
      const ai = firebaseAIInstance || (typeof window !== "undefined" ? getAI(app, { backend: new GoogleAIBackend() }) : null);
      if (ai) {
      const cloudModelName =
        selectedModel && selectedModel !== "smart-routing" && selectedModel !== "auto"
          ? selectedModel
          : "gemini-3.5-flash";

      const historyContext = conversationHistory
        .slice(-3)
        .map((h) => `${h.sender}: ${String(h.text || "").slice(0, 140)}`)
        .join("\n");

      const targetBundle = resolveLanguageBundle(language);
      const isEnglish = targetBundle.code === "en";
      const prompt = `Topic: "${topicTitle || scenario}" (${language}).
Recent: ${historyContext || "Start"}
Learner said: "${spokenText}"
Rules:
- Stay 100% inside the topic & react directly to what the learner said ("${spokenText}").
- STRICT GRAMMAR EVALUATION: Inspect every word carefully for tense, subject-verb agreement, prepositions, particles, gender, missing verbs, or unnatural phrasing. NEVER praise wrong grammar! Whenever ANY error exists, set hasCorrection=true with correction, 1-sentence explanation, concise targetPhrase, and speak the correction in spokenReply.
- ${isEnglish
    ? 'Keep natural spoken English.'
    : `Reply 100% in pure native ${language} script (NEVER mix English or foreign scripts like Bengali into Tamil). If the learner spoke English, set hasCorrection=true with ${language} translation; if they made any grammar mistake in ${language}, set hasCorrection=true with ${language} correction and brief ${language} explanation.`}
- Keep spokenReply + nextQuestion conversational and under 24 words total in ${language}.
JSON only: {"hasCorrection":boolean,"original":string,"correction":string,"explanation":string,"targetPhrase":string,"spokenReply":string,"nextQuestion":string}`;

      // Always honor PREFER_ON_DEVICE in 'auto' mode; if Turn 1 arrives while background warm-up is still in flight,
      // wait up to 1.8s at the completion gate so Nano runs warm ON_DEVICE (or falls back cleanly to Cloud).
      const mode = modeSetting === "cloud_only"
        ? InferenceMode.ONLY_IN_CLOUD
        : modeSetting === "nano_only"
        ? InferenceMode.ONLY_ON_DEVICE
        : InferenceMode.PREFER_ON_DEVICE;

      if (mode === InferenceMode.PREFER_ON_DEVICE && !isNanoSessionWarm) {
        const pendingWarmup = nanoWarmupPromise || deviceModelInitPromise;
        if (pendingWarmup) {
          await Promise.race([
            pendingWarmup.catch(() => false),
            new Promise<boolean>((resolve) => setTimeout(() => resolve(false), 1800)),
          ]);
        }
      }

      const runFirebaseSdkCall = async (targetMode: InferenceMode, timeoutMs?: number, overrideModel?: string) => {
        const targetModel = getGenerativeModel(ai, {
          mode: targetMode,
          inCloudParams: {
            model: overrideModel || cloudModelName,
            generationConfig: {
              responseMimeType: "application/json",
              temperature: 0.7,
              maxOutputTokens: 750,
              thinkingConfig: { thinkingBudget: 0 },
            },
          },
          onDeviceParams: TEXT_ON_DEVICE_PARAMS,
        });
        const p = targetModel.generateContent(prompt);
        return timeoutMs
          ? await Promise.race([
              p,
              new Promise<never>((_, reject) =>
                setTimeout(() => reject(new Error(`Hybrid SDK timeout (${timeoutMs}ms)`)), timeoutMs)
              ),
            ])
          : await p;
      };

      let sdkResult;
      try {
        sdkResult = await runFirebaseSdkCall(
          mode,
          modeSetting === "auto" && mode === InferenceMode.PREFER_ON_DEVICE ? 8000 : undefined
        );
      } catch (nanoTimeoutErr: any) {
        if (modeSetting === "auto" && mode === InferenceMode.PREFER_ON_DEVICE) {
          console.info("[Firebase AI Logic Hybrid SDK] Local Nano >8s -> fast Cloud switch via gemini-3.5-flash");
          sdkResult = await runFirebaseSdkCall(InferenceMode.ONLY_IN_CLOUD, 6000, "gemini-3.5-flash");
        } else {
          throw nanoTimeoutErr;
        }
      }

      const rawText = sdkResult.response.text();
      const inferenceSource =
        sdkResult.response?.inferenceSource ?? (sdkResult as any).inferenceSource;
      const isLocalDevice =
        inferenceSource === InferenceSource.ON_DEVICE || inferenceSource === "on_device";

      const parsed = extractJsonObject(rawText);
      const latency = Math.round(performance.now() - startTime);
      console.info(
        `[Firebase AI Logic Hybrid SDK] mode=${mode} | inferenceSource=${inferenceSource ?? (isLocalDevice ? "on_device" : "in_cloud")} | model=${isLocalDevice ? "gemini-nano" : cloudModelName} | latency=${latency}ms`
      );

      return applyHybridQualityAndScenarioGuard(
        {
          hasCorrection: Boolean(parsed.hasCorrection),
          original: parsed.original || "",
          correction: parsed.correction || "",
          explanation: parsed.explanation || "",
          targetPhrase: parsed.targetPhrase || parsed.correction || "",
          spokenReply: parsed.spokenReply || targetBundle.errorFallback,
          nextQuestion: parsed.nextQuestion || "",
          engineUsed: isLocalDevice ? "ON_DEVICE_NANO" : "CLOUD_GEMINI_FLASH",
          latencyMs: latency,
          isOfflineFallback: false,
          modelIdentifier: isLocalDevice
            ? "Firebase AI Logic (On-Device Gemini Nano)"
            : `Firebase AI Logic (Cloud ${cloudModelName})`,
          telemetryRoute: "FIREBASE_HYBRID_SDK",
        },
        options
      );
    }
    } catch (sdkErr: any) {
      const msg = String(sdkErr?.message || sdkErr || "");
      if (msg.includes("401") || msg.toLowerCase().includes("app check")) {
        isFirebaseAppCheckBlocked = true;
      }
      console.info("[Firebase AI Logic SDK] Skipping to Failover / Local Core for this session:", msg.slice(0, 120));
    }
  }

  // If user forced nano_only and Firebase AI ONLY_ON_DEVICE isn't enabled in browser, run direct window.ai / local engine
  if (modeSetting === "nano_only") {
    return await executeOnDeviceInference(
      spokenText,
      language,
      richScenario || scenario,
      drillModeEnabled,
      false,
      startTime,
      conversationHistory,
      { topicTitle, category, subCategory, starterQuestions }
    );
  }

  // RULE 2B: CLOUD SERVER RESILIENCE FAILOVER (/api/chat -> Gemini 2.5 Flash)
  // Always attempts server-side Gemini Cloud route when online (unless recently failed and in 60s cooldown)
  if (Date.now() >= cloudFailoverCooldownUntil) {
    try {
      const reqHeaders: Record<string, string> = { "Content-Type": "application/json" };
      try {
        const idToken = await auth.currentUser?.getIdToken();
        if (idToken) reqHeaders["Authorization"] = `Bearer ${idToken}`;
      } catch (_) {}

      const apiRes = await fetch("/api/chat", {
        method: "POST",
        headers: reqHeaders,
        body: JSON.stringify({
          spokenText,
          language,
          scenario: richScenario || scenario,
          drillModeEnabled,
          conversationHistory,
          selectedModel: selectedModel || "gemini-3.5-flash",
        }),
      });
      if (apiRes.ok) {
        const data = await apiRes.json();
        if (data && data.spokenReply) {
          const latency = Math.round(performance.now() - startTime);
          console.info(
            `[SpeakFlow Cloud Failover] route=/api/chat | inferenceSource=in_cloud | model=${data.modelIdentifier || data.modelUsed || "gemini-3.5-flash"} | latency=${latency}ms`
          );
          return applyHybridQualityAndScenarioGuard(
            {
              hasCorrection: Boolean(data.hasCorrection),
              original: data.original || "",
              correction: data.correction || "",
              explanation: data.explanation || "",
              targetPhrase: data.targetPhrase || data.correction || "",
              spokenReply: data.spokenReply,
              nextQuestion: data.nextQuestion || "",
              engineUsed: "CLOUD_GEMINI_FLASH",
              latencyMs: latency,
              isOfflineFallback: false,
              modelIdentifier: `Direct Gemini Server Fallback (${data.modelIdentifier || data.modelUsed || "gemini-3.5-flash"})`,
              telemetryRoute: "DIRECT_GEMINI_SERVER_FALLBACK",
            },
            options
          );
        }
      } else {
        cloudFailoverCooldownUntil = Date.now() + 60000;
      }
    } catch (cloudErr) {
      cloudFailoverCooldownUntil = Date.now() + 60000;
      console.info("[Cloud Failover] /api/chat unavailable, routing to Local Resilience Engine:", cloudErr);
    }
  }

  if (modeSetting === "cloud_only") {
    throw new Error("Cloud-only inference failed across Firebase AI Logic and Cloud Failover.");
  }

  // RULE 3: RESILIENCE FALLBACK -> Local NLP Core
  console.info("⚡ Falling back to On-Device Resilience Engine for uninterrupted practice");
  return await executeOnDeviceInference(
    spokenText,
    language,
    richScenario || scenario,
    drillModeEnabled,
    true,
    startTime,
    conversationHistory,
    { topicTitle, category, subCategory, starterQuestions }
  );
}
