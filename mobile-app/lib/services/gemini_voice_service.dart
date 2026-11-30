import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart';
// ignore: implementation_imports
import 'package:firebase_ai/src/api.dart' show ThinkingConfig;
import '../models/coach_persona.dart';
import 'web_speech_bridge.dart' as web_speech;
import 'language_pack_20.dart';
import 'category_questions_20.dart';

class GrammarCorrection {
  final bool hasCorrection;
  final String original;
  final String correction;
  final String explanation;
  final String spokenReply;
  final String modelUsed;
  final String targetPhrase;
  final String nextQuestion;
  final String engineUsed; // 'ON_DEVICE_NANO', 'OFFLINE_RESILIENCE_CORE', or 'CLOUD_GEMINI_2.5_FLASH'
  final int latencyMs;
  final bool isOfflineFallback;

  GrammarCorrection({
    required this.hasCorrection,
    required this.original,
    required this.correction,
    required this.explanation,
    required this.spokenReply,
    this.modelUsed = 'gemini-3.5-flash',
    this.targetPhrase = '',
    this.nextQuestion = '',
    this.engineUsed = 'CLOUD_GEMINI_2.5_FLASH',
    this.latencyMs = 0,
    this.isOfflineFallback = false,
  });
}

class GeminiVoiceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const MethodChannel _androidHybridChannel =
      MethodChannel('com.innoxpert.speakflow/hybrid_ai');

  // Dynamically populated from Firestore 'lang_settings/ai_config' or environment
  String? _apiKey;
  List<String> _fallbackKeys = [];
  String _keyRotationStrategy = 'free-first-then-paid';
  String _model = 'smart-routing';
  bool _drillModeEnabled = true;
  bool simulateOffline = false;
  String hybridMode = 'auto'; // 'auto', 'nano_only', 'cloud_only'

  // Official Firebase AI Logic SDK (firebase_ai Flutter + com.google.firebase:firebase-ai Android Hybrid Bridge)
  static bool _isFirebaseAiAvailable = true;
  static bool _androidOnDeviceUnsupported = false;

  // In-memory key cooldown registry: maps API key string -> cooldown expiry time.
  // When a key encounters HTTP 429 (Rate Limit) or Quota Exceeded, it is placed on a
  // 60-second cooldown so subsequent user turns skip it instantaneously with ZERO delay!
  static final Map<String, DateTime> _keyCooldowns = {};
  final List<String> _recentOfflineReplies = [];
  static String _lastOpeningUsed = '';

  bool get drillModeEnabled => _drillModeEnabled;

  Future<void> initConfig() async {
    try {
      final doc = await _firestore.collection('lang_settings').doc('ai_config').get();
      if (doc.exists) {
        final data = doc.data()!;
        _apiKey = data['geminiApiKey'] as String?;
        if (data['fallbackKeys'] != null && data['fallbackKeys'] is List) {
          _fallbackKeys = (data['fallbackKeys'] as List)
              .map((e) => e.toString().trim())
              .where((e) => e.length > 10)
              .toList();
        }
        _keyRotationStrategy = data['keyRotationStrategy'] ?? 'free-first-then-paid';
        _model = data['selectedModel'] ?? 'smart-routing';
        if (data['drillModeEnabled'] != null) {
          _drillModeEnabled = data['drillModeEnabled'] as bool;
        }
      }
    } catch (e) {
      // Ignored
    }
  }

  GrammarCorrection _buildCorrectionFromJson({
    required Map<String, dynamic> parsed,
    required String fallbackReply,
    required String fallbackQuestion,
    required String modelUsed,
    required String engineUsed,
    required int latencyMs,
    required bool isOfflineFallback,
  }) {
    final bool hasCorr = parsed['hasCorrection'] == true;
    final String corr = (parsed['correction'] ?? '').toString().trim();
    final String rawTarget = (parsed['targetPhrase'] ?? '').toString().trim();
    final String effectiveTarget = rawTarget.isNotEmpty ? rawTarget : corr;
    final String rawReply = (parsed['spokenReply'] ?? '').toString().trim();
    final String rawNextQ = (parsed['nextQuestion'] ?? '').toString().trim();

    return GrammarCorrection(
      hasCorrection: hasCorr,
      original: (parsed['original'] ?? '').toString().trim(),
      correction: corr,
      explanation: (parsed['explanation'] ?? '').toString().trim(),
      spokenReply: rawReply.isNotEmpty ? rawReply : fallbackReply,
      targetPhrase: effectiveTarget,
      nextQuestion: rawNextQ.isNotEmpty ? rawNextQ : fallbackQuestion,
      modelUsed: modelUsed,
      engineUsed: engineUsed,
      latencyMs: latencyMs,
      isOfflineFallback: isOfflineFallback,
    );
  }

  GrammarCorrection _applyHybridQualityAndScenarioGuard({
    required GrammarCorrection result,
    required String userSpeech,
    required String targetLanguage,
    required String scenarioContext,
    String topicTitle = '',
    String category = '',
    String subCategory = '',
    List<String> starterQuestions = const [],
    List<String> conversationHistory = const [],
  }) {
    final bundle = LanguagePack20.resolve(targetLanguage);
    final recentBotHistory = [..._recentOfflineReplies, ...conversationHistory];
    final scenarioNextQ = CategoryQuestions20.pickQuestion(
      langCode: bundle.code,
      category: category,
      subCategory: subCategory,
      title: topicTitle,
      scenario: scenarioContext,
      userSpeech: userSpeech,
      starterQuestions: starterQuestions,
      recentBotTexts: recentBotHistory,
    );

    final match = LanguagePack20.detectGrammarMistake(userSpeech, targetLanguage);
    if (match.hasCorrection && !result.hasCorrection) {
      final phrase = match.targetPhrase.isNotEmpty ? match.targetPhrase : match.correction;
      return GrammarCorrection(
        hasCorrection: true,
        original: match.original,
        correction: match.correction,
        explanation: match.explanation,
        spokenReply: bundle.correctionPromptTemplate(phrase),
        targetPhrase: phrase,
        nextQuestion: result.nextQuestion.isNotEmpty ? result.nextQuestion : scenarioNextQ,
        modelUsed: result.modelUsed,
        engineUsed: result.engineUsed,
        latencyMs: result.latencyMs,
        isOfflineFallback: result.isOfflineFallback,
      );
    }

    if (LanguagePack20.isEnglishInNonNativeSession(userSpeech, targetLanguage) && !result.hasCorrection) {
      final targetPhrase = bundle.dialogueTurns.isNotEmpty ? bundle.dialogueTurns.first.reply : scenarioNextQ;
      return GrammarCorrection(
        hasCorrection: true,
        original: userSpeech.trim(),
        correction: targetPhrase,
        explanation: 'Practice responding in $targetLanguage — try saying "$targetPhrase".',
        spokenReply: bundle.correctionPromptTemplate(targetPhrase),
        targetPhrase: targetPhrase,
        nextQuestion: scenarioNextQ,
        modelUsed: result.modelUsed,
        engineUsed: result.engineUsed,
        latencyMs: result.latencyMs,
        isOfflineFallback: result.isOfflineFallback,
      );
    }

    // Ensure when model flags an error, it ALWAYS populates targetPhrase & speaks the correction aloud
    if (result.hasCorrection) {
      final resolvedTarget = result.targetPhrase.trim().isNotEmpty
          ? result.targetPhrase.trim()
          : result.correction.trim();
      final resolvedCorr = result.correction.trim().isNotEmpty
          ? result.correction.trim()
          : resolvedTarget;
      String spoken = result.spokenReply.trim();
      final checkNeedle = resolvedTarget.length > 10
          ? resolvedTarget.substring(0, 10).toLowerCase()
          : resolvedTarget.toLowerCase();
      if (resolvedTarget.isNotEmpty &&
          (spoken.isEmpty ||
              (!spoken.toLowerCase().contains(resolvedTarget.toLowerCase()) &&
                  (checkNeedle.isEmpty || !spoken.toLowerCase().contains(checkNeedle))))) {
        spoken = bundle.correctionPromptTemplate(resolvedTarget);
      }
      return GrammarCorrection(
        hasCorrection: true,
        original: result.original.trim().isNotEmpty ? result.original.trim() : userSpeech.trim(),
        correction: resolvedCorr,
        explanation: result.explanation,
        spokenReply: spoken,
        targetPhrase: resolvedTarget,
        nextQuestion: result.nextQuestion.trim().isNotEmpty ? result.nextQuestion.trim() : scenarioNextQ,
        modelUsed: result.modelUsed,
        engineUsed: result.engineUsed,
        latencyMs: result.latencyMs,
        isOfflineFallback: result.isOfflineFallback,
      );
    }

    return result;
  }

  /// Evaluates whether the user's spoken repetition matches the target phrase
  /// using genuine AI Phonetic & CEFR Assessment with a 0ms high-confidence local fast-path.
  Future<bool> evaluateRepetition({
    required String userSpeech,
    required String targetPhrase,
    required String targetLanguage,
  }) async {
    // Strip common punctuation marks while preserving ALL Unicode scripts (Japanese, Korean, Arabic, Tamil, etc.)
    final punctuationRegex = RegExp(r'''[.,\/#!$%\^&\*;:{}=\-_`~()?"'「」『』、。！？\u060C\u061B\u061F\u0964]''');
    final cleanUser = userSpeech.toLowerCase().replaceAll(punctuationRegex, '').replaceAll(RegExp(r'\s+'), ' ').trim();
    final cleanTarget = targetPhrase.toLowerCase().replaceAll(punctuationRegex, '').replaceAll(RegExp(r'\s+'), ' ').trim();

    if (cleanUser.isEmpty) return false;

    // 1. High-Confidence 0ms Fast-Path: Exact match or direct substring
    if (cleanUser == cleanTarget || cleanUser.contains(cleanTarget) || cleanTarget.contains(cleanUser)) {
      return true;
    }

    // 2. Token overlap check (> 70% match is an instant pass)
    final userTokens = cleanUser.split(' ').where((t) => t.isNotEmpty).toSet();
    final targetTokens = cleanTarget.split(' ').where((t) => t.isNotEmpty).toSet();
    if (targetTokens.isNotEmpty) {
      final overlap = userTokens.intersection(targetTokens);
      final ratio = overlap.length / targetTokens.length;
      if (ratio >= 0.70) {
        return true;
      }
    }

    // 3. Genuine AI Phonetic & Pronunciation Assessment (Official Firebase AI Logic SDK)
    // Evaluates spoken transcript against pronunciation variations, phonetic homophones, and accents
    if (_isFirebaseAiAvailable) {
      try {
        final prompt = '''You are an expert CEFR language pronunciation judge.
Target Language: $targetLanguage
Target Phrase to Repeat: "$targetPhrase"
User Spoken Transcript: "$userSpeech"

Evaluate whether the user's spoken repetition reasonably matches the target phrase phonetically or semantically.
Reply strictly with a JSON object in this format:
{"isMatch": true, "phoneticScore": 85, "cefrLevel": "B1"}
Do not include any explanation or markdown formatting, just the raw JSON.''';

        final model = FirebaseAI.googleAI().generativeModel(
          model: 'gemini-3.5-flash',
          generationConfig: GenerationConfig(
            responseMimeType: 'application/json',
            temperature: 0.2,
            maxOutputTokens: 80,
          ),
        );

        final response = await model.generateContent([Content.text(prompt)])
            .timeout(const Duration(milliseconds: 2200));
        final text = response.text?.trim() ?? '';
        if (text.isNotEmpty) {
          final jsonStr = text.replaceAll('```json', '').replaceAll('```', '').trim();
          final Map<String, dynamic> parsed = jsonDecode(jsonStr);
          final bool isMatch = parsed['isMatch'] == true;
          final num score = parsed['phoneticScore'] ?? 0;
          if (isMatch || score >= 65) {
            debugPrint('AI Pronunciation Assessment Passed: score=$score, CEFR=${parsed['cefrLevel']}');
            return true;
          }
        }
      } catch (e) {
        final errStr = e.toString().toLowerCase();
        if (errStr.contains('403') || errStr.contains('disabled') || errStr.contains('not been used')) {
          _isFirebaseAiAvailable = false;
        }
        debugPrint('AI Pronunciation Assessment fallback to token overlap: $e');
      }
    }

    // 4. Soft fallback for non-Latin scripts / noisy microphone environments (>= 50% overlap)
    if (targetTokens.isNotEmpty) {
      final overlap = userTokens.intersection(targetTokens);
      if ((overlap.length / targetTokens.length) >= 0.5) {
        return true;
      }
    }

    return false;
  }

  /// Selects the best model dynamically based on scenario and complexity
  String _determineBestModel({
    required String userSpeech,
    required String scenarioContext,
  }) {
    if (_model != 'smart-routing' && _model != 'auto') {
      return _model;
    }

    final words = userSpeech.trim().split(RegExp(r'\s+')).length;
    final isComplexScenario = scenarioContext.toLowerCase().contains('interview') ||
        scenarioContext.toLowerCase().contains('business') ||
        words > 20;

    if (isComplexScenario) {
      return 'gemini-3.5-flash';
    }
    return 'gemini-3.5-flash-lite';
  }

  Map<String, dynamic> _extractJsonObject(String rawText) {
    final cleaned = rawText
        .replaceAll(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s*```$'), '')
        .trim();
    try {
      return jsonDecode(cleaned) as Map<String, dynamic>;
    } catch (_) {
      final start = cleaned.indexOf('{');
      final end = cleaned.lastIndexOf('}');
      if (start != -1 && end > start) {
        return jsonDecode(cleaned.substring(start, end + 1)) as Map<String, dynamic>;
      }
      rethrow;
    }
  }

  /// Invokes Native Android Firebase AI Logic Hybrid SDK (`com.google.firebase:firebase-ai`)
  /// using `OnDeviceConfig(InferenceMode.PREFER_ON_DEVICE, OnDeviceModelOption.PREVIEW)` for Gemini Nano 4
  /// and returns real `inferenceSource`.
  Future<Map<String, String>?> _invokeAndroidNativeHybrid({
    required String prompt,
    String modelName = 'gemini-3.5-flash',
    String mode = 'PREFER_ON_DEVICE',
    String modelOption = 'PREVIEW',
    bool expectJson = true,
    Duration timeout = const Duration(milliseconds: 10000),
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }
    final String effectiveMode = (_androidOnDeviceUnsupported && mode == 'PREFER_ON_DEVICE')
        ? 'ONLY_IN_CLOUD'
        : mode;
    try {
      final res = await _androidHybridChannel
          .invokeMapMethod<String, dynamic>('generateHybridContent', {
            'prompt': prompt,
            'modelName': modelName,
            'mode': effectiveMode,
            'modelOption': modelOption,
            'expectJson': expectJson,
          })
          .timeout(timeout);
      if (res == null) return null;
      final text = res['text']?.toString().trim() ?? '';
      if (text.isEmpty) return null;
      return {
        'text': text,
        'inferenceSource': res['inferenceSource']?.toString() ?? 'IN_CLOUD',
        'modelName': res['modelName']?.toString() ?? modelName,
        'modelOption': res['modelOption']?.toString() ?? modelOption,
      };
    } catch (e) {
      final errStr = e.toString().toLowerCase();
      if (errStr.contains('aicore') || errStr.contains('unsupported') || errStr.contains('not available')) {
        _androidOnDeviceUnsupported = true;
      }
      debugPrint('Android Native Firebase AI Hybrid bridge fallback: $e');
      return null;
    }
  }

  /// Builds the prioritized pool of keys:
  /// Free tier keys are attempted first.
  /// Keys currently in cooldown (429/quota error) are filtered out so they are skipped instantly.
  /// Paid primary key is queued as the failover guarantee.
  List<String> _buildOrderedKeyPool() {
    final now = DateTime.now();
    final List<String> ordered = [];

    if (_keyRotationStrategy == 'paid-only') {
      if (_apiKey != null && _apiKey!.length > 15) {
        ordered.add(_apiKey!);
      }
      return ordered;
    }

    // 1. Healthy free keys (not in cooldown)
    for (final key in _fallbackKeys) {
      final cooldown = _keyCooldowns[key];
      if (cooldown == null || now.isAfter(cooldown)) {
        ordered.add(key);
      }
    }

    // 2. Primary paid key (if healthy)
    if (_apiKey != null && _apiKey!.length > 15) {
      final paidCooldown = _keyCooldowns[_apiKey!];
      if (paidCooldown == null || now.isAfter(paidCooldown)) {
        ordered.add(_apiKey!);
      }
    }

    // 3. Resilience fallback: if all keys are in cooldown, include all configured keys
    if (ordered.isEmpty) {
      ordered.addAll(_fallbackKeys);
      if (_apiKey != null && _apiKey!.length > 15) {
        ordered.add(_apiKey!);
      }
    }

    return ordered;
  }

  Future<String> generateDynamicOpening({
    required String topicTitle,
    required String scenarioContext,
    required String targetLanguage,
    required CoachPersona coach,
    required String defaultPrompt,
    List<String> alternateQuestions = const [],
    String category = '',
    String subCategory = '',
  }) async {
    // 1. Prepare diverse, non-repeating 20-language category-locked opening question
    final localFallback = LanguagePack20.buildVariedOpeningQuestion(
      language: targetLanguage,
      defaultPrompt: defaultPrompt,
      alternateQuestions: alternateQuestions,
      lastUsedOpening: _lastOpeningUsed,
      category: category,
      subCategory: subCategory,
      title: topicTitle,
      scenario: scenarioContext,
    );
    _lastOpeningUsed = localFallback;

    if (simulateOffline || hybridMode == 'nano_only') {
      return localFallback;
    }

    final prompt = '''
${coach.promptPersonality}
You are starting a live interactive voice practice call in $targetLanguage with a language student.
Topic: $topicTitle
Category: ${category.isNotEmpty ? category : 'General'} ${subCategory.isNotEmpty ? '($subCategory)' : ''}
Scenario: $scenarioContext

TASK:
- Greet the user naturally as Coach ${coach.name}.
- Ask ONE fresh, engaging, situational opening question strictly grounded in BOTH Topic and Category above.
- VARY YOUR QUESTION: Be creative, imagine a realistic angle within "$category" ($topicTitle), and NEVER reuse repetitive cliché openers.
- Length: strictly 15 to 25 words.
- CRITICAL RULE: Speak 100% purely in $targetLanguage native script. DO NOT include any English translations, pronunciations, or brackets. Reply ONLY with the exact words to speak.
''';

    // 1A. NATIVE ANDROID HYBRID BRIDGE (`PREFER_ON_DEVICE` + `OnDeviceModelOption.PREVIEW` for Gemini Nano 4)
    final nativeOpening = await _invokeAndroidNativeHybrid(
      prompt: prompt,
      modelName: 'gemini-3.5-flash',
      mode: hybridMode == 'cloud_only' ? 'ONLY_IN_CLOUD' : 'PREFER_ON_DEVICE',
      modelOption: 'PREVIEW',
      expectJson: false,
      timeout: const Duration(milliseconds: 2200),
    );
    if (nativeOpening != null && nativeOpening['text']!.isNotEmpty) {
      debugPrint(
        'Dynamic Opening Generated via Android Firebase AI Hybrid (${nativeOpening['inferenceSource']}): ${nativeOpening['text']}',
      );
      return nativeOpening['text']!.replaceAll('"', '').trim();
    }

    // 1B. OFFICIAL FIREBASE AI LOGIC DART SDK (Cross-Platform Flutter Web / Mobile)
    if (_isFirebaseAiAvailable) {
      try {
        final aiModel = FirebaseAI.googleAI().generativeModel(
          model: 'gemini-3.5-flash',
          generationConfig: GenerationConfig(
            temperature: 0.85,
            maxOutputTokens: 260,
            thinkingConfig: ThinkingConfig(thinkingBudget: 0),
          ),
        );
        final aiResponse = await aiModel.generateContent([Content.text(prompt)])
            .timeout(const Duration(milliseconds: 2800));
        final text = aiResponse.text?.trim();
        if (text != null && text.isNotEmpty) {
          debugPrint('Dynamic Opening Generated via Firebase AI Logic: $text');
          return text.replaceAll('"', '').trim();
        }
      } catch (e) {
        final errStr = e.toString().toLowerCase();
        if (errStr.contains('403') || errStr.contains('disabled') || errStr.contains('not been used')) {
          _isFirebaseAiAvailable = false;
        }
        debugPrint('Firebase AI Logic opening statement failover: $e');
      }
    }

    if (_apiKey == null || _fallbackKeys.isEmpty) {
      await initConfig();
    }
    final keyPool = _buildOrderedKeyPool();
    for (final activeKey in keyPool) {
      try {
        final url = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent?key=$activeKey',
        );

        final response = await http
            .post(
              url,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'contents': [
                  {
                    'role': 'user',
                    'parts': [
                      {'text': prompt}
                    ]
                  }
                ],
                'generationConfig': {
                  'thinkingConfig': {
                    'thinkingBudget': 0,
                  },
                  'temperature': 0.85,
                  'maxOutputTokens': 260,
                }
              }),
            )
            .timeout(const Duration(milliseconds: 3800));

        if (response.statusCode == 200) {
          final body = jsonDecode(response.body);
          final text = (body['candidates'][0]['content']['parts'][0]['text'] as String?)?.trim();
          if (text != null && text.isNotEmpty) {
            debugPrint('Dynamic Opening Generated: $text');
            return text.replaceAll('"', '').trim();
          }
        }
      } catch (e) {
        debugPrint('Dynamic opening fallback error: $e');
        continue;
      }
    }

    return localFallback;
  }

  Future<GrammarCorrection> analyzeAndRespond({
    required String userSpeech,
    required String targetLanguage,
    required String scenarioContext,
    CoachPersona? coach,
    String topicTitle = '',
    String category = '',
    String subCategory = '',
    List<String> starterQuestions = const [],
    List<String> conversationHistory = const [],
  }) async {
    final stopwatch = Stopwatch()..start();

    final activeCoach = coach ?? CoachPersona.defaultCoach;
    final nativeBundle = LanguagePack20.resolve(targetLanguage);
    final String correctionTemplate =
        nativeBundle.correctionPromptTemplate('[exact targetPhrase]');
    final String fallbackNativeReply = nativeBundle.errorFallback;
    final String historySection = conversationHistory.isNotEmpty
        ? '\nRECENT CONVERSATION HISTORY (do NOT repeat any prior question or phrase):\n${conversationHistory.join("\n")}\n'
        : '';

    final prompt = '''
${activeCoach.promptPersonality}
Conducting a live interactive telephone language practice call in $targetLanguage.
Topic: ${topicTitle.isNotEmpty ? topicTitle : 'Conversation Practice'}
Category: ${category.isNotEmpty ? category : 'General'}${subCategory.isNotEmpty ? ' ($subCategory)' : ''}
Scenario: $scenarioContext
$historySection
Learner said: "$userSpeech"
Drill Mode: $_drillModeEnabled

Evaluate learner's speech VERY CAREFULLY like a strict, encouraging native teacher.
IMPORTANT LOGIC RULES:
1. STRICT GRAMMAR, PHRASING & IMMERSION INSPECTION ($targetLanguage):
   - Inspect EVERY word in "$userSpeech" for grammar mistakes, wrong verb tense, subject-verb disagreement, missing verbs/articles/prepositions/particles, wrong gender/plural, broken word order, nonsensical/off-grammar phrasing, OR speaking English when $targetLanguage is not English.
   - NEVER ignore errors or falsely praise an ungrammatical sentence! Whenever ANY mistake exists (even a small tense/word error), you MUST set "hasCorrection": true.
   - Stay 100% locked to "$category" / "$topicTitle" and NEVER repeat a question already shown in RECENT CONVERSATION HISTORY.
2. IF LEARNER MADE ANY ERROR OR SPOKE WRONG LANGUAGE (hasCorrection == true):
   - Set "hasCorrection": true
   - Set "original": the learner's flawed phrase
   - Set "correction": the natural correct sentence/phrase in pure $targetLanguage
   - Set "explanation": concise 1-sentence reason explaining WHY it was wrong and how to fix it
   - Set "targetPhrase": concise natural corrected phrase in pure $targetLanguage for the learner to repeat
   - Set "spokenReply": "$correctionTemplate" (Replace [exact targetPhrase] with your actual targetPhrase)
   - CRITICAL: spokenReply MUST BE 100% in pure $targetLanguage native script (never mix Bengali/foreign letters into Tamil or gibberish into Sinhala)!
   - DO NOT ASK A NEW SCENARIO QUESTION in spokenReply! The learner must hear and repeat the correction first!
   - Set "nextQuestion": The next scenario question in $targetLanguage to ask AFTER the learner repeats correctly.
3. IF LEARNER SPOKE ACCURATELY AND NATURALLY (hasCorrection == false):
   - Set "hasCorrection": false
   - Set "spokenReply": 1 warm sentence in pure $targetLanguage reacting specifically to the meaning of "$userSpeech", followed IMMEDIATELY by 1 engaging scenario question in $targetLanguage (total max 24 words). Speak 100% in pure $targetLanguage native script (zero foreign characters, English translations, or romanizations).
   - Set "nextQuestion": The exact question asked at the end of spokenReply.

Reply ONLY with valid JSON:
{
  "hasCorrection": boolean,
  "original": "error phrase if any",
  "correction": "natural corrected phrase",
  "explanation": "concise 1-sentence tip",
  "targetPhrase": "exact corrected phrase to repeat",
  "spokenReply": "spoken response strictly following the logic rules above",
  "nextQuestion": "next scenario question"
}
''';

    // RULE 1: IF OFFLINE SIMULATION OR NANO-ONLY MODE IS FORCED
    if (simulateOffline || hybridMode == 'nano_only') {
      if (!simulateOffline && !kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final nativeNano = await _invokeAndroidNativeHybrid(
          prompt: prompt,
          modelName: 'gemini-3.5-flash',
          mode: 'ONLY_ON_DEVICE',
          modelOption: 'PREVIEW',
          expectJson: true,
          timeout: const Duration(milliseconds: 8000),
        );
        if (nativeNano != null) {
          try {
            final parsed = _extractJsonObject(nativeNano['text']!);
            return _applyHybridQualityAndScenarioGuard(
              result: _buildCorrectionFromJson(
                parsed: parsed,
                fallbackReply: fallbackNativeReply,
                fallbackQuestion: nativeBundle.defaultFollowUpQuestion,
                modelUsed: 'Firebase AI Hybrid (On-Device Gemini Nano 4 Preview)',
                engineUsed: 'ON_DEVICE_NANO',
                latencyMs: stopwatch.elapsedMilliseconds,
                isOfflineFallback: false,
              ),
              userSpeech: userSpeech,
              targetLanguage: targetLanguage,
              scenarioContext: scenarioContext,
              topicTitle: topicTitle,
              category: category,
              subCategory: subCategory,
              starterQuestions: starterQuestions,
              conversationHistory: conversationHistory,
            );
          } catch (_) {}
        }
      }

      return await _executeOnDeviceNanoInference(
        userSpeech: userSpeech,
        targetLanguage: targetLanguage,
        scenarioContext: scenarioContext,
        topicTitle: topicTitle,
        category: category,
        subCategory: subCategory,
        starterQuestions: starterQuestions,
        conversationHistory: conversationHistory,
        stopwatch: stopwatch,
        isFallback: simulateOffline,
      );
    }

    // RULE 2A: NATIVE ANDROID FIREBASE AI LOGIC HYBRID SDK (InferenceMode.PREFER_ON_DEVICE + Nano 4 PREVIEW)
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final nativeRes = await _invokeAndroidNativeHybrid(
        prompt: prompt,
        modelName: 'gemini-3.5-flash',
        mode: hybridMode == 'cloud_only' ? 'ONLY_IN_CLOUD' : 'PREFER_ON_DEVICE',
        modelOption: 'PREVIEW',
        expectJson: true,
        timeout: const Duration(milliseconds: 5800),
      );
      if (nativeRes != null) {
        try {
          final parsed = _extractJsonObject(nativeRes['text']!);
          final bool isLocal = nativeRes['inferenceSource'] == 'ON_DEVICE';
          debugPrint(
            'Android Firebase AI Hybrid completed (${nativeRes['inferenceSource']} | ${nativeRes['modelOption']}) in ${stopwatch.elapsedMilliseconds}ms',
          );
          return _applyHybridQualityAndScenarioGuard(
            result: _buildCorrectionFromJson(
              parsed: parsed,
              fallbackReply: fallbackNativeReply,
              fallbackQuestion: nativeBundle.defaultFollowUpQuestion,
              modelUsed: isLocal
                  ? 'Firebase AI Hybrid (On-Device Gemini Nano 4 Preview)'
                  : 'Firebase AI Hybrid (Cloud Gemini 3.5 Flash)',
              engineUsed: isLocal ? 'ON_DEVICE_NANO' : 'CLOUD_GEMINI_2.5_FLASH',
              latencyMs: stopwatch.elapsedMilliseconds,
              isOfflineFallback: false,
            ),
            userSpeech: userSpeech,
            targetLanguage: targetLanguage,
            scenarioContext: scenarioContext,
            topicTitle: topicTitle,
            category: category,
            subCategory: subCategory,
            starterQuestions: starterQuestions,
            conversationHistory: conversationHistory,
          );
        } catch (parseErr) {
          debugPrint('Android Firebase AI Hybrid JSON parse fallback: $parseErr');
        }
      }
    }

    // RULE 2B: OFFICIAL FIREBASE AI LOGIC DART SDK (Cross-Platform Flutter Web / Mobile)
    if (_isFirebaseAiAvailable) {
      try {
        final aiModel = FirebaseAI.googleAI().generativeModel(
          model: 'gemini-3.5-flash',
          generationConfig: GenerationConfig(
            responseMimeType: 'application/json',
            temperature: 0.7,
            maxOutputTokens: 700,
            thinkingConfig: ThinkingConfig(thinkingBudget: 0),
          ),
        );
        final aiResponse = await aiModel.generateContent([Content.text(prompt)])
            .timeout(const Duration(milliseconds: 5800));
        final text = aiResponse.text?.trim();
        if (text != null && text.isNotEmpty) {
          final parsed = _extractJsonObject(text);
          debugPrint('Firebase AI Logic inference completed in ${stopwatch.elapsedMilliseconds}ms');
          return _applyHybridQualityAndScenarioGuard(
            result: _buildCorrectionFromJson(
              parsed: parsed,
              fallbackReply: fallbackNativeReply,
              fallbackQuestion: nativeBundle.defaultFollowUpQuestion,
              modelUsed: 'Firebase AI Logic (Gemini 3.5 Flash)',
              engineUsed: 'CLOUD_GEMINI_2.5_FLASH',
              latencyMs: stopwatch.elapsedMilliseconds,
              isOfflineFallback: false,
            ),
            userSpeech: userSpeech,
            targetLanguage: targetLanguage,
            scenarioContext: scenarioContext,
            topicTitle: topicTitle,
            category: category,
            subCategory: subCategory,
            starterQuestions: starterQuestions,
            conversationHistory: conversationHistory,
          );
        }
      } catch (aiError) {
        final errStr = aiError.toString().toLowerCase();
        if (errStr.contains('403') || errStr.contains('disabled') || errStr.contains('not been used')) {
          _isFirebaseAiAvailable = false;
        }
        debugPrint('Firebase AI Logic SDK failover: $aiError');
      }
    }

    // RULE 2C: RESILIENCE FAILOVER (Firestore-configured backup pool if SDK unavailable)
    if (_apiKey == null || _fallbackKeys.isEmpty) {
      await initConfig();
    }
    final keyPool = _buildOrderedKeyPool();
    if (keyPool.isNotEmpty) {
      final candidateModels = [
        'gemini-3.5-flash',
        'gemini-3.5-flash-lite',
      ];
      for (final activeKey in keyPool) {
        for (final modelName in candidateModels) {
          try {
            final url = Uri.parse(
              'https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent?key=$activeKey',
            );

            final response = await http
                .post(
                  url,
                  headers: {'Content-Type': 'application/json'},
                  body: jsonEncode({
                    'contents': [
                      {
                        'role': 'user',
                        'parts': [
                          {'text': prompt}
                        ]
                      }
                    ],
                    'generationConfig': {
                      'responseMimeType': 'application/json',
                      'thinkingConfig': {
                        'thinkingBudget': 0,
                      },
                      'temperature': 0.7,
                      'maxOutputTokens': 700,
                    }
                  }),
                )
                .timeout(const Duration(milliseconds: 5800));

            debugPrint('Gemini [$modelName] Status: ${response.statusCode}');

            // Successful response: return immediately
            if (response.statusCode == 200) {
              final body = jsonDecode(response.body);
              final text = body['candidates'][0]['content']['parts'][0]['text'];
              debugPrint('Gemini Text: $text');
              final parsed = _extractJsonObject(text);

              return _applyHybridQualityAndScenarioGuard(
                result: _buildCorrectionFromJson(
                  parsed: parsed,
                  fallbackReply: fallbackNativeReply,
                  fallbackQuestion: nativeBundle.defaultFollowUpQuestion,
                  modelUsed: 'Direct Gemini Fallback ($modelName)',
                  engineUsed: 'DIRECT_GEMINI_FALLBACK',
                  latencyMs: stopwatch.elapsedMilliseconds,
                  isOfflineFallback: false,
                ),
                userSpeech: userSpeech,
                targetLanguage: targetLanguage,
                scenarioContext: scenarioContext,
                topicTitle: topicTitle,
                category: category,
                subCategory: subCategory,
                starterQuestions: starterQuestions,
                conversationHistory: conversationHistory,
              );
            }

            // HTTP 429 (Rate Limit) or 403 (Quota Exceeded): put on 60s cooldown & IMMEDIATELY failover to next key!
            if (response.statusCode == 429 || response.statusCode == 403) {
              debugPrint('Gemini key limited (${response.statusCode}), cooling down: ${activeKey.substring(0, 8)}...');
              _keyCooldowns[activeKey] = DateTime.now().add(const Duration(seconds: 60));
              break; // break model loop to switch key immediately
            }
          } catch (e) {
            debugPrint('Gemini request exception for $modelName: $e');
            // If request timed out or network error on this model/key, continue failover immediately
            continue;
          }
        }
      }
    }

    // STRICT CLOUD CHECK: If user selected 'cloud_only' mode and cloud was unreachable, do NOT silently fallback to local
    if (hybridMode == 'cloud_only') {
      debugPrint('Cloud-only mode was active and cloud inference failed.');
      throw Exception('Cloud-only inference failed: Cloud servers unreachable.');
    }

    // ⚡ Resilience Auto-Fallback to Local Offline Resilience Core (or Chrome window.ai Nano if available)
    debugPrint('⚡ Network timeout or quota reached -> Auto-fallback to Local Resilience Engine!');
    return await _executeOnDeviceNanoInference(
      userSpeech: userSpeech,
      targetLanguage: targetLanguage,
      scenarioContext: scenarioContext,
      topicTitle: topicTitle,
      category: category,
      subCategory: subCategory,
      starterQuestions: starterQuestions,
      conversationHistory: conversationHistory,
      stopwatch: stopwatch,
      isFallback: true,
    );
  }

  Future<GrammarCorrection> _executeOnDeviceNanoInference({
    required String userSpeech,
    required String targetLanguage,
    required Stopwatch stopwatch,
    required bool isFallback,
    String scenarioContext = '',
    String topicTitle = '',
    String category = '',
    String subCategory = '',
    List<String> starterQuestions = const [],
    List<String> conversationHistory = const [],
  }) async {
    // 1. CHROME PROMPT API / NATIVE GEMINI NANO CHECK (Web Platform)
    if (kIsWeb) {
      try {
        final prompt = 'Evaluate grammar for learner speaking $targetLanguage: "$userSpeech". Return JSON.';
        final nanoJson = await web_speech.promptGeminiNano(prompt, targetLanguage);
        if (nanoJson != null && nanoJson.isNotEmpty) {
          final clean = nanoJson.replaceAll(RegExp(r'^```json\s*|\s*```$', multiLine: true), '').trim();
          final data = jsonDecode(clean);
          debugPrint('Local Gemini Nano inference (Chrome window.ai) executed in ${stopwatch.elapsedMilliseconds}ms');
          return GrammarCorrection(
            hasCorrection: data['hasCorrection'] ?? false,
            original: data['original'] ?? '',
            correction: data['correction'] ?? '',
            explanation: data['explanation'] ?? 'On-Device Gemini Nano Evaluation',
            spokenReply: data['spokenReply'] ?? '',
            targetPhrase: data['targetPhrase'] ?? (data['correction'] ?? ''),
            nextQuestion: data['nextQuestion'] ?? 'What would you like to share next?',
            modelUsed: 'Gemini Nano (Chrome Built-in Prompt API)',
            engineUsed: 'ON_DEVICE_NANO',
            latencyMs: stopwatch.elapsedMilliseconds,
            isOfflineFallback: isFallback,
          );
        }
      } catch (e) {
        debugPrint('Chrome window.ai Prompt API fallback to local Neural Rule Core: $e');
      }
    }

    // 2. COMPREHENSIVE ON-DEVICE NEURAL GRAMMAR & CONVERSATIONAL NLP CORE
    // Evaluates dozens of structural grammatical patterns across English, Japanese, and Korean
    final lower = userSpeech.toLowerCase().trim();
    bool hasCorrection = false;
    String original = '';
    String correction = '';
    String explanation = '';
    String targetPhrase = '';
    String spokenReply = '';
    String nextQuestion = '';

    final bundle = LanguagePack20.resolve(targetLanguage);

    // A. Comprehensive 20-Language Grammar & Immersion Detection
    final match = LanguagePack20.detectGrammarMistake(userSpeech, targetLanguage);
    if (match.hasCorrection) {
      hasCorrection = true;
      original = match.original;
      correction = match.correction;
      explanation = match.explanation;
      targetPhrase = match.targetPhrase;
    } else if (LanguagePack20.isEnglishInNonNativeSession(userSpeech, targetLanguage)) {
      hasCorrection = true;
      original = userSpeech.trim();
      final nativeTarget = bundle.dialogueTurns.isNotEmpty ? bundle.dialogueTurns.first.reply : bundle.defaultFollowUpQuestion;
      correction = nativeTarget;
      explanation = 'Practice responding in $targetLanguage instead of English — try saying "$nativeTarget".';
      targetPhrase = nativeTarget;
    } else if (targetLanguage == 'Japanese') {
      if (lower.contains('綺麗かった') || lower.contains('静かかった')) {
        hasCorrection = true;
        original = 'な形容詞 + かった';
        correction = '綺麗でした';
        explanation = 'な形容詞の過去形は「〜かった」ではなく「〜でした」を使います。';
        targetPhrase = '綺麗でした';
      }
    } else if (targetLanguage == 'Korean') {
      if (lower.contains('가았어요') || lower.contains('먹었요')) {
        hasCorrection = true;
        original = '불규칙 축약 오류';
        correction = '갔어요 / 먹었어요';
        explanation = '모음 조화에 따라 올바른 과거 시제 어미(-았/었어요)를 결합해야 합니다.';
        targetPhrase = '갔어요';
      }
    }

    if (hasCorrection) {
      targetPhrase = targetPhrase.isNotEmpty ? targetPhrase : correction;
      spokenReply = bundle.correctionPromptTemplate(correction);
      nextQuestion = bundle.drillPromptTemplate(targetPhrase);
    } else {
      // B. Contextual & Anti-Repeat Conversational Dialogue Generator (All 20 Languages)
      String? contextualReply;
      String? contextualQuestion;

      if (bundle.code == 'fr' &&
          (lower.contains('café') || lower.contains('crème') || lower.contains('croissant') || lower.contains('pain') || lower.contains('carte') || lower.contains('boire') || lower.contains('manger') || lower.contains('voudrais'))) {
        contextualReply = "Très bien ! Désirez-vous également une viennoiserie fraîche ou un verre d'eau avec cela ?";
        contextualQuestion = "Désirez-vous une viennoiserie fraîche avec cela ?";
      } else if (bundle.code == 'es' &&
          (lower.contains('café') || lower.contains('tapa') || lower.contains('comida') || lower.contains('agua') || lower.contains('carta') || lower.contains('quisiera'))) {
        contextualReply = "¡Excelente elección! ¿Te gustaría acompañarlo con un postre o algo dulce?";
        contextualQuestion = "¿Te gustaría acompañarlo con un postre?";
      } else if (bundle.code == 'de' &&
          (lower.contains('kaffee') || lower.contains('bitte') || lower.contains('essen') || lower.contains('wasser'))) {
        contextualReply = "Ausgezeichnete Wahl! Möchten Sie vielleicht noch ein Gebäck oder Kuchen dazu?";
        contextualQuestion = "Möchten Sie noch etwas dazu?";
      } else if (bundle.code == 'en') {
        if (lower.contains('cricket') || lower.contains('match') || lower.contains('t20') || lower.contains('sport') || lower.contains('player')) {
          contextualReply = "Cricket is such an exhilarating game! Which format do you enjoy most, T20 or One Day matches?";
          contextualQuestion = "Which format do you enjoy most, T20 or One Day matches?";
        } else if (lower.contains('travel') || lower.contains('trip') || lower.contains('visit') || lower.contains('country') || lower.contains('city') || lower.contains('flight')) {
          contextualReply = "Traveling opens up so many great perspectives! What was the most memorable place you have visited so far?";
          contextualQuestion = "What was the most memorable place you have visited so far?";
        } else if (lower.contains('coffee') || lower.contains('tea') || lower.contains('food') || lower.contains('restaurant') || lower.contains('dinner') || lower.contains('cook')) {
          contextualReply = "That sounds lovely! Do you prefer cooking at home or exploring new cafes and restaurants?";
          contextualQuestion = "Do you prefer cooking at home or exploring new cafes?";
        } else if (lower.contains('job') || lower.contains('work') || lower.contains('interview') || lower.contains('career') || lower.contains('office') || lower.contains('company')) {
          contextualReply = "Professional growth is so rewarding. What would you say is your greatest strength in a professional team?";
          contextualQuestion = "What would you say is your greatest strength in a professional team?";
        }
      }

      if (contextualReply != null && !_recentOfflineReplies.contains(contextualReply)) {
        spokenReply = contextualReply;
        nextQuestion = contextualQuestion!;
      } else {
        // Contextual non-repeating reaction referencing user's phrase + 100% category-locked follow-up question across ALL 20 languages!
        final recentBotHistory = [
          ..._recentOfflineReplies,
          ...conversationHistory,
        ];
        final chosenReply = LanguagePack20.buildContextualLocalReply(
          spokenText: userSpeech,
          targetLanguage: targetLanguage,
          recentBotTexts: recentBotHistory,
        );
        final categoryQ = CategoryQuestions20.pickQuestion(
          langCode: bundle.code,
          category: category,
          subCategory: subCategory,
          title: topicTitle,
          scenario: scenarioContext,
          userSpeech: userSpeech,
          starterQuestions: starterQuestions,
          recentBotTexts: recentBotHistory,
        );

        spokenReply = '$chosenReply $categoryQ';
        nextQuestion = categoryQ;
      }

      _recentOfflineReplies.add(spokenReply);
      _recentOfflineReplies.add(nextQuestion);
      if (_recentOfflineReplies.length > 24) {
        _recentOfflineReplies.removeRange(0, _recentOfflineReplies.length - 24);
      }
    }

    return GrammarCorrection(
      hasCorrection: hasCorrection,
      original: original,
      correction: correction,
      explanation: explanation,
      spokenReply: spokenReply,
      targetPhrase: targetPhrase,
      nextQuestion: nextQuestion,
      modelUsed: 'Local Offline Resilience NLP Core',
      engineUsed: 'OFFLINE_RESILIENCE_CORE',
      latencyMs: stopwatch.elapsedMilliseconds,
      isOfflineFallback: isFallback,
    );
  }
}
