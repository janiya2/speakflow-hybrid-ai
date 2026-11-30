# 🎙️ SpeakFlow AI — Real-Time Hybrid AI Language & Accent Coach

[![Google Firebase Hackathon](https://img.shields.io/badge/Google%20Firebase-%23BuildHybridAI%202026-FFA000?style=for-the-badge&logo=firebase&logoColor=white)](https://firebase.google.com/)
[![Live Web Demo](https://img.shields.io/badge/Live%20Demo-speakflow--hybrid--ai.vercel.app-00C853?style=for-the-badge&logo=vercel&logoColor=white)](https://speakflow-hybrid-ai.vercel.app)
[![Demo Video](https://img.shields.io/badge/Demo%20Video-YouTube%20(3m18s)-FF0000?style=for-the-badge&logo=youtube&logoColor=white)](https://youtu.be/lAGfEZvfd28)
[![Admin Panel](https://img.shields.io/badge/Admin%20CMS-Read--Only%20Judge%20Preview-6366F1?style=for-the-badge&logo=vercel&logoColor=white)](https://speakflow-hybrid-ai-admin.vercel.app)
[![Firebase AI Logic](https://img.shields.io/badge/Firebase%20AI%20Logic-Official%20Hybrid%20SDK-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com/docs/ai-logic)
[![Gemini Nano On-Device](https://img.shields.io/badge/On--Device-Gemini%20Nano%20%5BAICore%20%7C%20Prompt%20API%5D-34A853?style=for-the-badge&logo=google&logoColor=white)](https://ai.google.dev/)
[![Gemini 2.5 Flash Cloud](https://img.shields.io/badge/Cloud-Gemini%202.5%20Flash-4285F4?style=for-the-badge&logo=google&logoColor=white)](https://aistudio.google.com/)
[![Flutter 3.x](https://img.shields.io/badge/Flutter-3.x%20Android%20%7C%20iOS%20%7C%20Web-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev/)
[![Next.js 14 LTS](https://img.shields.io/badge/Next.js-14.2%20App%20Router-black?style=for-the-badge&logo=next.js&logoColor=white)](https://nextjs.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg?style=for-the-badge)](LICENSE)

> **🎬 Watch Full Demo Video (YouTube):** [https://youtu.be/lAGfEZvfd28](https://youtu.be/lAGfEZvfd28)
>
> **🌐 Live Web App Demo:** [https://speakflow-hybrid-ai.vercel.app](https://speakflow-hybrid-ai.vercel.app) — Click **Judge One-Click Access** on `/login` or the landing CTA for instant evaluation (use a clean Chrome profile / Incognito window with third-party extensions disabled to avoid unrelated extension warnings in DevTools).
>
> **🛡️ Live Admin Control Panel:** [https://speakflow-hybrid-ai-admin.vercel.app](https://speakflow-hybrid-ai-admin.vercel.app) — Click **Judge Read-Only Access** on `/login` to inspect Landing CMS, Scenarios, Hybrid AI Model Config & Leaderboard Telemetry safely.
>
> **📦 Direct Android APK Download (v1.0.11 — Immediate Install):** [speakflow-ai-v1.0.11.apk (124.4 MB)](https://github.com/janiya2/speakflow-hybrid-ai/releases/download/v1.0.11/speakflow-ai-v1.0.11.apk) — Install on Android (`minSdk 26+`); invokes native `com.google.firebase:firebase-ai` `OnDeviceConfig` (`OnDeviceModelOption.PREVIEW`) on AICore devices.
>
> **📱 Google Play Store (Production Track):** [https://play.google.com/store/apps/details?id=com.innoxpert.speakflow](https://play.google.com/store/apps/details?id=com.innoxpert.speakflow) *(Production access granted; store listing update currently in Google Play review — please use the Direct APK link above if Google Play propagation is still pending).*

> **SpeakFlow AI** is a real-time conversational AI language tutor across **20 global languages** built for Google's **#BuildHybridAI 2026** Hackathon. Powered by the **Firebase AI Logic Hybrid Inference SDK** (`firebase/ai` on Web, `firebase_ai` + native Kotlin `com.google.firebase:firebase-ai` `OnDeviceConfig` on Android), it dynamically arbitrates between **On-Device Gemini Nano** (via Chrome Prompt API / Android AICore) and **Cloud Gemini Flash**, backed by an honest zero-network **Local Offline Resilience NLP Core**, 60 FPS interactive video coaches, and dual-tier speech synthesis.

---

## 🧠 True Hybrid AI Architecture (Firebase AI Logic)

SpeakFlow AI implements **Firebase AI Logic Hybrid Inference** (`InferenceMode.PREFER_ON_DEVICE`) with transparent runtime `InferenceSource` reporting across both Web and Native Android:

```mermaid
flowchart TD
    User([👤 User Speaks into Microphone]) --> STT[🎙️ Speech Recognition STT]
    STT --> Shield{🛡️ 5-Layer Acoustic Shield}
    Shield -->|Room Echo / Speaker Bleed| Discard[❌ Discard Bleed]
    Shield -->|Genuine User Utterance| Router{⚡ Firebase AI Logic Hybrid SDK}

    subgraph HYBRID_INFERENCE_ENGINE ["🧠 Official Firebase AI Logic Hybrid Engine"]
        Router -->|"PREFER_ON_DEVICE (InferenceSource.ON_DEVICE)"| Nano["⚡ ON-DEVICE GEMINI NANO (4 Preview / Prompt API)\n• Web: Chrome 139+ Prompt API via firebase/ai\n• Android: com.google.firebase:firebase-ai OnDeviceModelOption.PREVIEW\n• AI prompt stays local when INFERENCE_SOURCE is ON_DEVICE"]
        Router -->|"PREFER_ON_DEVICE Fallback (InferenceSource.IN_CLOUD)"| Cloud["☁️ CLOUD GEMINI 2.5 FLASH\n• Web: firebase/ai (+ /api/chat Direct Gemini Server Fallback if blocked)\n• Android/Flutter: Native Bridge + firebase_ai SDK\n• Deep Situational Roleplay & CEFR Analysis"]
        Cloud -.->|"Offline / Sim Offline / Quota Exhausted"| OfflineCore["🛡️ LOCAL OFFLINE RESILIENCE NLP CORE\n• 20-Language Grammar Rules & Category Engine\n• Honestly Badged Separately from Gemini Nano"]
    end

    Nano --> Feedback[📝 Grammar & Accent Evaluation]
    Cloud --> Feedback
    OfflineCore --> Feedback

    Feedback --> DrillCheck{Repeat Drill Needed?}
    DrillCheck -->|Yes| DrillMode[🔁 Repeat-to-Continue Drill]
    DrillCheck -->|No| FollowUp[💬 Conversational Follow-Up]

    subgraph DUAL_TIER_AUDIO ["🔊 Dual-Tier Hybrid Audio Engine"]
        DrillMode --> AudioRouter{Audio Strategy}
        FollowUp --> AudioRouter
        AudioRouter -->|Online Mode| EdgeTTS[☁️ Microsoft Edge Neural Studio TTS\nPure Node.js msedge-tts Streamer]
        AudioRouter -->|Offline / In-Flight Mode| LocalTTS[📱 Local On-Device TTS Engine\nZero Network Dependency]
    end

    EdgeTTS --> VideoSync[🎬 60 FPS Video Lip-Sync Trigger]
    LocalTTS --> VideoSync

    VideoSync --> UI([📱 Live Call Screen + Honest Telemetry HUD])
    UI -->|Firestore Realtime Sync| Telemetry[(🔥 Firebase Firestore Telemetry)]
```

---

## 🔍 Honest Telemetry HUD Matrix

SpeakFlow AI never mislabels deterministic local rules as Gemini Nano. The Live Call HUD inspects the real execution path / SDK `inferenceSource`:

| Active Execution Path | Badge Displayed in Call HUD | `engineUsed` Telemetry Key |
|---|---|---|
| **Chrome 139+ `window.ai` / Android AICore Nano 4 (`InferenceSource.ON_DEVICE`)** | `⚡ ON-DEVICE: GEMINI NANO` | `ON_DEVICE_NANO` |
| **Firebase AI Logic Cloud / Gemini 2.5 Flash (`InferenceSource.IN_CLOUD`)** | `☁️ CLOUD: GEMINI FLASH [Firebase AI Logic]` | `CLOUD_GEMINI_FLASH` / `CLOUD_GEMINI_2.5_FLASH` |
| **Server Direct REST Failover (only if Firebase AI SDK is blocked)** | `☁️ SERVER FALLBACK: GEMINI FLASH [/api/chat]` | `CLOUD_GEMINI_FLASH` (`DIRECT_GEMINI_SERVER_FALLBACK` / `DIRECT_GEMINI_FALLBACK`) |
| **20-Language Local Grammar & Category Fallback / Sim Offline** | `🛡️ OFFLINE / LOCAL FALLBACK: RESILIENCE NLP CORE` | `OFFLINE_RESILIENCE_CORE` |

---

## 🌟 Key Innovations & SDK Integration

### 1. ⚡ Official Firebase AI Logic Hybrid SDK (Web + Native Android)
* **Web App (`web-app/src/lib/hybrid-ai.ts`)**: Uses official `firebase/ai` (`getAI`, `getGenerativeModel`, `GoogleAIBackend`, `InferenceMode.PREFER_ON_DEVICE`, `InferenceSource`), calls `model.initializeDeviceModel(...)` on user gesture with JSON structured output (`responseMimeType: "application/json"`), and inspects actual `sdkResult.response.inferenceSource`. Only if the client SDK cannot connect (e.g. unconfigured local App Check), failover routes to `/api/chat` (`GEMINI_API_KEY` strictly server-side) and labels telemetry honestly as `Direct Gemini Server Fallback`.
* **Mobile / Android App (`mobile-app/lib/services/gemini_voice_service.dart` + `MainActivity.kt`)**:
  * Upgraded from deprecated `firebase_vertexai` to official `firebase_ai: ^2.3.0`.
  * Native Kotlin bridge (`MethodChannel("com.innoxpert.speakflow/hybrid_ai")`) invokes `com.google.firebase:firebase-ai` (`firebase-bom:35.2.0` + `firebase-ai-ondevice:16.0.0-beta08`) with explicit `OnDeviceConfig(mode = InferenceMode.PREFER_ON_DEVICE, modelOption = OnDeviceModelOption.PREVIEW)` targeting **Gemini Nano 4 Preview**, structured JSON generation config, and genuine `response.inferenceSource.name` (`ON_DEVICE` vs `IN_CLOUD`) reporting back to Flutter!
* **Scoped Privacy & App Check**:
  * **On-Device Scope**: Prompts handled on-device (`InferenceSource.ON_DEVICE`) remain local to the browser/device. Note that cloud fallback turns, browser speech-to-text (where OS/browser-backed), Edge Neural TTS (`/api/tts`), and Firestore progress sync involve network requests.
  * **App Check & Rules**: Web and Admin use `ReCaptchaEnterpriseProvider(process.env.NEXT_PUBLIC_RECAPTCHA_SITE_KEY)` when configured in production (`FIREBASE_APPCHECK_DEBUG_TOKEN` strictly guarded to `NODE_ENV !== "production"`). `firestore.rules` enforces strict owner isolation, safe allowlisted admin bootstrap, and blocks client-side privilege/VIP field escalation (`isVip`, `isVipMonthly`, `subscriptionTier`, `extraMinutes`, `role`).

### 2. 🌍 20-Language × 8-Category Situational Engine
* Covers **20 languages** (`English`, `Spanish`, `French`, `German`, `Italian`, `Portuguese`, `Japanese`, `Korean`, `Chinese`, `Hindi`, `Tamil`, `Sinhala`, `Arabic`, `Russian`, `Turkish`, `Dutch`, `Swedish`, `Indonesian`, `Thai`, `Vietnamese`) × **8 rich scenario categories** (`Daily`, `Travel`, `Business`, `Interview`, `Healthcare`, `Dining`, `Social`, `Academic`) = **160 curated scenario banks**, anti-repetition tracking, and native-script grammar checks.

### 3. 🔊 Dual-Tier Audio, Smart Pause Patience & 5-Layer Acoustic Shield
* **Tier 1 Cloud Studio Voices**: Pure Node.js `msedge-tts` streaming endpoint (`/api/tts`) with a fast `1.8s` race failover so TTS never stalls, verified gender/accent voice matching, and zero Python dependencies.
* **Tier 2 Device TTS + Echo Guard**: `flutter_tts` / Web Speech offline synthesis + 1200ms acoustic bleed window + natural pause patience (`2.0s–3.2s` silence debounce preserving speech fragments across STT restarts) + active mic keep-alive watchdog.

### 4. 🔁 Active Pronunciation Drills, Sample-Backed Scoring & Top 20 Leaderboard
* Repeats corrected phrases until mastered using CEFR phonetic scoring (`evaluateRepetition` via Firebase AI), paired with synchronized idle/speaking video avatars (**Coach Sarah**, **Coach Liam**, **Coach Akiko**), live sample-backed Fluency Radar scoring (`Calibrating` -> dynamic turn-weighted CEFR estimate), and a live Top 20 Global Podium backed by public-safe `lang_leaderboard` records (Full Light & Dark theme parity).
* **Admin-Only CMS Isolation**: Marketing/landing configuration (`/landing-cms`) and API key custody live strictly inside `admin-panel` behind allowlisted admin auth, while `firestore.rules` blocks non-admin writes and protects private user fields (`lang_users`, `lang_sessions`, `ai_config`).

---

## 🛠️ Built During `#BuildHybridAI 2026` vs Pre-Existing Baseline

To maintain complete transparency for hackathon judging:
* **Pre-Existing UI & Product Concept**: Initial SpeakFlow language practice UI shell, video avatar assets, and basic Firestore topic catalog concept.
* **Built & Engineered During `#BuildHybridAI 2026`**:
  1. End-to-end **Firebase AI Logic Hybrid Inference architecture** (`firebase/ai` `InferenceMode.PREFER_ON_DEVICE` on Web + `firebase_ai` + Android Kotlin `com.google.firebase:firebase-ai` `OnDeviceConfig` MethodChannel on Android).
  2. **Honest Telemetry HUD** distinguishing genuine Gemini Nano (`InferenceSource.ON_DEVICE` / `window.ai`) from local rule-based fallback (`OFFLINE_RESILIENCE_CORE`) and Cloud (`CLOUD_GEMINI_FLASH`).
  3. **20-Language × 8-Category Scenario & Anti-Repeat Engine** (`language-pack-20.ts`, `category-questions-20.ts`, `language_pack_20.dart`, `category_questions_20.dart`).
  4. **Pure Node.js Edge Neural TTS Streaming Route** (`/api/tts` using `msedge-tts`) and **5-Layer Web/Mobile Acoustic STT Shield**.
  5. **Production Hardening**: Server-only Gemini key custody (`/api/chat`), hardened `firestore.rules` blocking client VIP escalation, and Guest/Demo-safe Firebase Auth guards.

---

## 🧪 Judge Verification & Testing Guide

### Instant Judge Access
* **One-Click Judge Access**: Click **Judge One-Click Access** on `/login` or the landing CTA. It attempts Firebase Anonymous Auth (`signInAnonymously`) so judges receive a real Firebase UID for Firestore persistence, with automatic fallback to an instant local guest-preview profile if anonymous auth is disabled on the environment.

### 1️⃣ Run Web App (Next.js 14.2.16 — Port 3001)
```powershell
cd web-app
npm install
# Copy .env.example -> .env.local and set GEMINI_API_KEY (+ NEXT_PUBLIC_RECAPTCHA_SITE_KEY in prod)
npm run dev -- -p 3001
```
* **To test genuine On-Device Gemini Nano in Chrome Desktop (v139+)**: Enable `chrome://flags/#prompt-api-for-gemini-nano` and `chrome://flags/#optimization-guide-on-device-model` (`Enabled BypassPerfRequirement`), relaunch Chrome, open DevTools Console (`F12`), and start a call — once `⚡ Nano Available (Idle)` appears, the next spoken turn routes via `InferenceMode.PREFER_ON_DEVICE`, the HUD displays `⚡ ON-DEVICE: GEMINI NANO`, and Console logs `[Firebase AI Logic Hybrid SDK] ... inferenceSource=on_device`.
* **To test Android Gemini Nano 4 Preview**: Install the built APK on a supported AICore device enrolled in Gemini Nano 4 Preview (`OnDeviceModelOption.PREVIEW`).
* **To test zero-network fallback**: Click **`✈️ Flight Mode: OFF`** -> **`ON`** in the Web call bar (or **`Sim Offline`** -> **`Offline: ON`** in Mobile) — inference switches instantaneously to `🛡️ OFFLINE: RESILIENCE NLP CORE`.

### 2️⃣ Run Flutter / Android App (Port 8085 Web or Physical Android)
```powershell
cd mobile-app
flutter pub get

# Native Android (invokes com.google.firebase:firebase-ai OnDeviceConfig + OnDeviceModelOption.PREVIEW)
flutter run -d android

# Flutter Web
flutter run -d web-server --web-port 8085 --web-hostname localhost
```

### 3️⃣ Run Automated Test Suites
```powershell
# Validates 20-language offline grammar/category engine & app smoke boot
# (Live Hybrid AI SDK inference & Nano 4 execution are verified separately on Chrome 139+ / AICore devices)
cd mobile-app
flutter test

# Web TypeScript typecheck & production build
cd ..\web-app
npx tsc --noEmit
npm run build
```

---

## 📂 Repository Structure

```
LANGUAGE PRACTICE/
├── mobile-app/
│   ├── android/app/
│   │   ├── build.gradle.kts        # com.google.firebase:firebase-ai (firebase-bom 35.2.0 + ondevice beta08)
│   │   └── src/main/kotlin/.../MainActivity.kt # Native MethodChannel Hybrid AI bridge (Nano 4 PREVIEW)
│   ├── lib/
│   │   ├── screens/live_call_screen.dart       # Real-time call room + Honest Telemetry HUD
│   │   └── services/gemini_voice_service.dart  # firebase_ai + Android Hybrid bridge router
│   └── pubspec.yaml                # firebase_ai: ^2.3.0, cloud_firestore, firebase_app_check
├── web-app/
│   └── src/
│       ├── app/api/chat/route.ts   # Server-only Gemini failover (reads GEMINI_API_KEY env)
│       ├── app/api/tts/route.ts    # Pure Node.js Edge Neural TTS streamer
│       ├── lib/firebase.ts         # Firebase App Check (prod-safe) & getAI() Hybrid init
│       └── lib/hybrid-ai.ts        # firebase/ai (InferenceMode.PREFER_ON_DEVICE) + Local Core
├── admin-panel/                    # Next.js 14.2 Admin & Telemetry CMS (Port 3000)
├── firestore.rules                 # Strict owner isolation + anti-privilege-escalation rules
└── README.md
```

---

## 🏆 Hackathon Submission Metadata & Licensing
* **Track**: Google Firebase #BuildHybridAI 2026
* **Team**: InnoXpert Technologies / Janitha Dilshan (`@janiya2`)
* **License**: Source code is released under the [MIT License](LICENSE). Branding, custom coach video avatars, and proprietary visual/audio media assets in `public/` and `assets/` remain property of InnoXpert Technologies and are included for hackathon evaluation/demonstration.
