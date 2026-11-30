import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/topic.dart';
import '../models/coach_persona.dart';
import '../models/target.dart';
import '../models/package.dart';
import 'live_call_screen.dart';
import 'login_screen.dart';
import 'welcome_screen.dart';
import 'paywall_screen.dart';
import 'notifications_screen.dart';
import '../services/notification_service.dart';
import '../services/subscription_service.dart';
import '../services/auth_session_service.dart';
import 'package:flutter_tts/flutter_tts.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isDarkMode = true;

  // Adaptive theme color tokens
  Color get _bgScaffold => _isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
  Color get _bgCard => _isDarkMode ? const Color(0xFF1E293B) : Colors.white;
  Color get _bgCardElevated => _isDarkMode ? const Color(0xFF1E293B) : Colors.white;
  Color get _bgSurface => _isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
  List<BoxShadow> get _cardShadow => _isDarkMode
      ? [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 3))]
      : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 3))];

  String _callHistoryLangFilter = 'All';
  FlutterTts? _grammarReviewTts;

  Future<void> _playGrammarAudio(String phrase, String language) async {
    try {
      _grammarReviewTts ??= FlutterTts();
      final l = language.toLowerCase();
      final langCode = l.contains('ger') ? 'de-DE' : (l.contains('span') ? 'es-ES' : (l.contains('fren') ? 'fr-FR' : (l.contains('ital') ? 'it-IT' : (l.contains('jap') ? 'ja-JP' : (l.contains('kor') ? 'ko-KR' : 'en-US')))));
      await _grammarReviewTts!.setLanguage(langCode);
      await _grammarReviewTts!.setSpeechRate(0.48);
      await _grammarReviewTts!.speak(phrase);
    } catch (e) {
      debugPrint('[GrammarReview] TTS error: $e');
    }
  }
  Color get _bgInput => _isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
  Color get _borderSubtle => _isDarkMode ? Colors.white.withOpacity(0.08) : const Color(0xFFE2E8F0);
  Color get _textPrimary => _isDarkMode ? Colors.white : const Color(0xFF0F172A);
  Color get _textSecondary => _isDarkMode ? Colors.white.withOpacity(0.7) : const Color(0xFF475569);
  Color get _textMuted => _isDarkMode ? Colors.white.withOpacity(0.45) : const Color(0xFF94A3B8);

  int _currentTabIndex = 0;
  String _selectedLanguage = 'All';
  String _selectedCategory = 'All';
  String _selectedLevel = 'All';
  String _searchQuery = '';
  int _selectedPlanFilterIndex = 0; // 0: All Plans, 1: Top-Up Packs, 2: Monthly Passes

  String? _userTargetLanguage = 'English';
  String _selectedCoachId = 'sarah';
  CoachPersona get _selectedCoach => CoachPersona.findById(_selectedCoachId);
  bool _isLoadingUserData = true;

  final TextEditingController _customTopicController = TextEditingController();
  String _customTopicLanguage = 'English';
  String _customTopicLevel = 'Intermediate';

  // Gamification & 20 Achievements
  int _userTotalXp = 2450;
  final List<Map<String, dynamic>> _mobileAchievements = [
    {
      'id': 'welcome_explorer',
      'title': 'Welcome Explorer',
      'category': 'Onboarding',
      'desc': 'Joined SpeakFlow AI to revolutionize your language fluency!',
      'xp': 100,
      'icon': Icons.auto_awesome_rounded,
      'colors': [const Color(0xFF06B6D4), const Color(0xFF2563EB)],
      'current': 1,
      'target': 1,
      'unit': 'signup',
      'isUnlocked': true,
      'isClaimed': false,
    },
    {
      'id': 'pro_champion',
      'title': 'VIP Crown Elite',
      'category': 'Onboarding',
      'desc': 'Unlocked SpeakFlow Pro for unlimited AI voice calls and offline Nano inference.',
      'xp': 500,
      'icon': Icons.workspace_premium_rounded,
      'colors': [const Color(0xFFF59E0B), const Color(0xFFEC4899)],
      'current': 1,
      'target': 1,
      'unit': 'pro',
      'isUnlocked': true,
      'isClaimed': false,
    },
    {
      'id': 'first_words',
      'title': 'Hello World Call',
      'category': 'Speaking Time',
      'desc': 'Completed your first live interactive phone call with an AI voice coach.',
      'xp': 150,
      'icon': Icons.mic_rounded,
      'colors': [const Color(0xFFA855F7), const Color(0xFF6366F1)],
      'current': 1,
      'target': 1,
      'unit': 'call',
      'isUnlocked': true,
      'isClaimed': true,
    },
    {
      'id': 'nano_pioneer',
      'title': 'Gemini Nano Pioneer',
      'category': 'Accuracy & Mastery',
      'desc': 'Practiced with on-device Gemini Nano hybrid AI with zero cloud latency.',
      'xp': 250,
      'icon': Icons.bolt_rounded,
      'colors': [const Color(0xFF10B981), const Color(0xFF14B8A6)],
      'current': 1,
      'target': 1,
      'unit': 'session',
      'isUnlocked': true,
      'isClaimed': true,
    },
    {
      'id': 'streak_spark',
      'title': 'Streak Spark',
      'category': 'Streaks',
      'desc': 'Ignited a consistent daily habit with 3 consecutive days of practice.',
      'xp': 150,
      'icon': Icons.local_fire_department_rounded,
      'colors': [const Color(0xFFF97316), const Color(0xFFF59E0B)],
      'current': 12,
      'target': 3,
      'unit': 'days',
      'isUnlocked': true,
      'isClaimed': true,
    },
    {
      'id': 'streak_blaze',
      'title': 'Streak Blaze',
      'category': 'Streaks',
      'desc': 'Kept the fire burning strong for an entire 7-day week!',
      'xp': 300,
      'icon': Icons.whatshot_rounded,
      'colors': [const Color(0xFFEF4444), const Color(0xFFF59E0B)],
      'current': 12,
      'target': 7,
      'unit': 'days',
      'isUnlocked': true,
      'isClaimed': true,
    },
    {
      'id': 'streak_inferno',
      'title': 'Streak Inferno',
      'category': 'Streaks',
      'desc': 'Two entire weeks of non-stop spoken English fluency momentum.',
      'xp': 600,
      'icon': Icons.whatshot_rounded,
      'colors': [const Color(0xFFF43F5E), const Color(0xFF9333EA)],
      'current': 12,
      'target': 14,
      'unit': 'days',
      'isUnlocked': false,
      'isClaimed': false,
    },
    {
      'id': 'streak_titan',
      'title': 'Streak Titan',
      'category': 'Streaks',
      'desc': 'A legendary 30-day streak! Speaking English is now second nature.',
      'xp': 1200,
      'icon': Icons.military_tech_rounded,
      'colors': [const Color(0xFFC026D3), const Color(0xFF4F46E5)],
      'current': 12,
      'target': 30,
      'unit': 'days',
      'isUnlocked': false,
      'isClaimed': false,
    },
    {
      'id': 'time_conversationalist',
      'title': '15-Min Conversationalist',
      'category': 'Speaking Time',
      'desc': 'Crossed 15 minutes of live spoken dialogue practice.',
      'xp': 150,
      'icon': Icons.timer_rounded,
      'colors': [const Color(0xFF3B82F6), const Color(0xFF06B6D4)],
      'current': 150,
      'target': 15,
      'unit': 'mins',
      'isUnlocked': true,
      'isClaimed': true,
    },
    {
      'id': 'time_fluent_hour',
      'title': '1-Hour Fluency Master',
      'category': 'Speaking Time',
      'desc': 'Invested 60 full minutes training your tongue and ears with AI.',
      'xp': 350,
      'icon': Icons.hourglass_top_rounded,
      'colors': [const Color(0xFF6366F1), const Color(0xFFA855F7)],
      'current': 150,
      'target': 60,
      'unit': 'mins',
      'isUnlocked': true,
      'isClaimed': true,
    },
    {
      'id': 'time_prodigy',
      'title': '2.5-Hour Prodigy',
      'category': 'Speaking Time',
      'desc': 'Logged 150 minutes of deep conversational practice with AI coaches!',
      'xp': 500,
      'icon': Icons.track_changes_rounded,
      'colors': [const Color(0xFF9333EA), const Color(0xFFEC4899)],
      'current': 150,
      'target': 150,
      'unit': 'mins',
      'isUnlocked': true,
      'isClaimed': false,
    },
    {
      'id': 'time_marathon',
      'title': '5-Hour Marathoner',
      'category': 'Speaking Time',
      'desc': 'Achieve 300 minutes of active voice calls across any language.',
      'xp': 1000,
      'icon': Icons.directions_run_rounded,
      'colors': [const Color(0xFFF59E0B), const Color(0xFFEAB308)],
      'current': 150,
      'target': 300,
      'unit': 'mins',
      'isUnlocked': false,
      'isClaimed': false,
    },
    {
      'id': 'sprint_champion',
      'title': 'Sprint Champion',
      'category': 'Targets & Podium',
      'desc': 'Smashed the 60-minute Weekly Fluency Sprint target (115/60 mins clocked)!',
      'xp': 500,
      'icon': Icons.emoji_events_rounded,
      'colors': [const Color(0xFF10B981), const Color(0xFF16A34A)],
      'current': 115,
      'target': 60,
      'unit': 'mins',
      'isUnlocked': true,
      'isClaimed': false,
    },
    {
      'id': 'podium_king',
      'title': 'Podium Conqueror',
      'category': 'Targets & Podium',
      'desc': 'Secured #1 First Place on the Weekly Global Championship Podium!',
      'xp': 750,
      'icon': Icons.military_tech_rounded,
      'colors': [const Color(0xFFFBBF24), const Color(0xFFEA580C)],
      'current': 1,
      'target': 1,
      'unit': 'rank',
      'isUnlocked': true,
      'isClaimed': false,
    },
    {
      'id': 'target_crusher',
      'title': '7-Day Target Crusher',
      'category': 'Targets & Podium',
      'desc': 'Complete daily practice targets every single day from Mon through Sun.',
      'xp': 400,
      'icon': Icons.flag_rounded,
      'colors': [const Color(0xFFF43F5E), const Color(0xFFDB2777)],
      'current': 5,
      'target': 7,
      'unit': 'days',
      'isUnlocked': false,
      'isClaimed': false,
    },
    {
      'id': 'weekend_warrior',
      'title': 'Weekend Warrior',
      'category': 'Streaks',
      'desc': 'Kept practicing through the weekend when everyone else took a break.',
      'xp': 250,
      'icon': Icons.shield_rounded,
      'colors': [const Color(0xFF14B8A6), const Color(0xFF0284C7)],
      'current': 1,
      'target': 2,
      'unit': 'days',
      'isUnlocked': false,
      'isClaimed': false,
    },
    {
      'id': 'phonetic_perfection',
      'title': 'Phonetic Perfectionist',
      'category': 'Accuracy & Mastery',
      'desc': 'Achieved an astounding 95%+ pronunciation accuracy in a lesson.',
      'xp': 300,
      'icon': Icons.diamond_rounded,
      'colors': [const Color(0xFF38BDF8), const Color(0xFF0284C7)],
      'current': 96,
      'target': 95,
      'unit': '%',
      'isUnlocked': true,
      'isClaimed': true,
    },
    {
      'id': 'drill_champion',
      'title': 'Drill Loop Ace',
      'category': 'Accuracy & Mastery',
      'desc': 'Mastered 10 repeat-until-accurate on-device pronunciation drills.',
      'xp': 300,
      'icon': Icons.psychology_rounded,
      'colors': [const Color(0xFFD946EF), const Color(0xFFEC4899)],
      'current': 8,
      'target': 10,
      'unit': 'drills',
      'isUnlocked': false,
      'isClaimed': false,
    },
    {
      'id': 'world_polyglot',
      'title': 'World Polyglot',
      'category': 'Accuracy & Mastery',
      'desc': 'Practiced conversations across 3 or more distinct languages.',
      'xp': 450,
      'icon': Icons.language_rounded,
      'colors': [const Color(0xFF2563EB), const Color(0xFF4F46E5)],
      'current': 2,
      'target': 3,
      'unit': 'languages',
      'isUnlocked': false,
      'isClaimed': false,
    },
    {
      'id': 'fluency_diamond',
      'title': 'Diamond Master C2',
      'category': 'Accuracy & Mastery',
      'desc': 'Achieved the pinnacle 98%+ overall fluency score with native conversational flow.',
      'xp': 1500,
      'icon': Icons.star_rounded,
      'colors': [const Color(0xFF9333EA), const Color(0xFFEC4899)],
      'current': 95,
      'target': 98,
      'unit': '%',
      'isUnlocked': false,
      'isClaimed': false,
    },
  ];

  static const List<Map<String, String>> supportedLanguagesList = [
    {
      'name': 'English',
      'flag': '🇺🇸',
      'flagAsset': 'assets/images/flag_us.png',
      'native': 'English',
      'desc': 'Global Business & Conversational Fluency',
    },
    {
      'name': 'Spanish',
      'flag': '🇪🇸',
      'flagAsset': 'assets/images/flag_es.png',
      'native': 'Español',
      'desc': 'Spain & Latin America Conversations',
    },
    {
      'name': 'French',
      'flag': '🇫🇷',
      'flagAsset': 'assets/images/flag_fr.png',
      'native': 'Français',
      'desc': 'Parisian Life, Culture & Gastronomy',
    },
    {
      'name': 'German',
      'flag': '🇩🇪',
      'flagAsset': 'assets/images/flag_de.png',
      'native': 'Deutsch',
      'desc': 'Business, Engineering & Daily Life',
    },
    {
      'name': 'Italian',
      'flag': '🇮🇹',
      'flagAsset': 'assets/images/flag_it.png',
      'native': 'Italiano',
      'desc': 'Art, Dining & Everyday Italian',
    },
    {
      'name': 'Portuguese',
      'flag': '🇧🇷',
      'flagAsset': 'assets/images/flag_br.png',
      'native': 'Português',
      'desc': 'Brazil & Portugal Conversations',
    },
    {
      'name': 'Japanese',
      'flag': '🇯🇵',
      'flagAsset': 'assets/images/flag_jp.png',
      'native': '日本語',
      'desc': 'JLPT & Daily Tokyo Life Conversations',
    },
    {
      'name': 'Korean',
      'flag': '🇰🇷',
      'flagAsset': 'assets/images/flag_kr.png',
      'native': '한국어',
      'desc': 'K-Culture, K-Drama & Daily Life',
    },
    {
      'name': 'Chinese',
      'flag': '🇨🇳',
      'flagAsset': 'assets/images/flag_cn.png',
      'native': '中文',
      'desc': 'HSK & Mandarin Business Conversations',
    },
    {
      'name': 'Arabic',
      'flag': '🇸🇦',
      'flagAsset': 'assets/images/flag_sa.png',
      'native': 'العربية',
      'desc': 'Modern Standard & Spoken Arabic',
    },
    {
      'name': 'Hindi',
      'flag': '🇮🇳',
      'flagAsset': 'assets/images/flag_in.png',
      'native': 'हिन्दी',
      'desc': 'Everyday Hindustani & Social Speech',
    },
    {
      'name': 'Russian',
      'flag': '🇷🇺',
      'flagAsset': 'assets/images/flag_ru.png',
      'native': 'Русский',
      'desc': 'Grammar & Everyday Russian Life',
    },
    {
      'name': 'Tamil',
      'flag': '🇱🇰',
      'flagAsset': 'assets/images/flag_lk.png',
      'native': 'தமிழ்',
      'desc': 'Daily Conversations & Regional Fluency',
    },
    {
      'name': 'Sinhala',
      'flag': '🇱🇰',
      'flagAsset': 'assets/images/flag_lk.png',
      'native': 'සිංහල',
      'desc': 'Colloquial & Native Sinhala Conversational Mastery',
    },
    {
      'name': 'Dutch',
      'flag': '🇳🇱',
      'flagAsset': 'assets/images/flag_nl.png',
      'native': 'Nederlands',
      'desc': 'Randstad Dutch for Travel & Daily Life',
    },
    {
      'name': 'Turkish',
      'flag': '🇹🇷',
      'flagAsset': 'assets/images/flag_tr.png',
      'native': 'Türkçe',
      'desc': 'Istanbul Conversational & Bazaar Fluency',
    },
    {
      'name': 'Vietnamese',
      'flag': '🇻🇳',
      'flagAsset': 'assets/images/flag_vi.png',
      'native': 'Tiếng Việt',
      'desc': 'Street Food & Modern Vietnamese Fluency',
    },
    {
      'name': 'Indonesian',
      'flag': '🇮🇩',
      'flagAsset': 'assets/images/flag_id.png',
      'native': 'Bahasa Indonesia',
      'desc': 'Jakarta Everyday & Travel Communication',
    },
    {
      'name': 'Thai',
      'flag': '🇹🇭',
      'flagAsset': 'assets/images/flag_th.png',
      'native': 'ไทย',
      'desc': 'Bangkok Culture & Everyday Conversational Thai',
    },
    {
      'name': 'Swedish',
      'flag': '🇸🇪',
      'flagAsset': 'assets/images/flag_se.png',
      'native': 'Svenska',
      'desc': 'Nordic Daily Life & Stockholm Professional Swedish',
    },
  ];

  Timer? _notificationCheckTimer;
  bool _isNotificationPromptShowing = false;

  @override
  void initState() {
    super.initState();
    _loadUserLanguagePreference();

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      NotificationService.instance.saveTokenForUser(user.uid);
    }

    _setupNotificationTimer();
  }

  void _setupNotificationTimer() {
    if (kIsWeb) return;
    // 1. Initial check after 2 seconds
    Future.delayed(const Duration(seconds: 2), () async {
      if (!mounted) return;
      final isGranted = await NotificationService.instance.checkPermissionGranted();
      if (!isGranted) {
        // Trigger system dialog
        final granted = await NotificationService.instance.requestNotificationPermission();
        if (granted) return; // If user granted, stop!
      }
    });

    // 2. Periodic check every 5 minutes (ONLY if not granted!)
    _notificationCheckTimer = Timer.periodic(const Duration(minutes: 5), (timer) async {
      if (!mounted) return;
      final isGranted = await NotificationService.instance.checkPermissionGranted();
      if (isGranted) {
        // PERMISSION IS GRANTED: STOP checking forever!
        timer.cancel();
        return;
      }

      // If NOT granted, politely remind user
      if (!_isNotificationPromptShowing && mounted) {
        _showNotificationReminderDialog();
      }
    });
  }

  void _showNotificationReminderDialog() {
    _isNotificationPromptShowing = true;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF1E293B),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.notifications_active_rounded, color: Color(0xFF818CF8), size: 36),
              ),
              const SizedBox(height: 14),
              const Text(
                'Keep Your Speaking Streak Alive! 🔥',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Enable push notifications so Elena can remind you when it\'s practice time, send speaking fluency tips, and alert you on special Pro offers.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12.5, height: 1.4),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final granted = await NotificationService.instance.requestNotificationPermission();
                    if (granted) {
                      _notificationCheckTimer?.cancel();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Allow Notifications', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Maybe Later', style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 12)),
              ),
            ],
          ),
        );
      },
    ).then((_) {
      _isNotificationPromptShowing = false;
    });
  }

  @override
  void dispose() {
    _notificationCheckTimer?.cancel();
    _customTopicController.dispose();
    super.dispose();
  }

  bool _hasCheckedPaywallPrompt = false;

  void _checkAndPromptPaywall(Map<String, dynamic>? data) {
    if (_hasCheckedPaywallPrompt) return;
    _hasCheckedPaywallPrompt = true;
    final localTier = (AuthSessionService.savedActiveTier ?? '').trim().toLowerCase();
    final tier = (data?['subscriptionTier'] ?? localTier).toString().trim().toLowerCase();
    final isVip = data?['isVipMonthly'] == true ||
        data?['isVip'] == true ||
        (tier.isNotEmpty && tier != 'free');
    if (!isVip) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 900), () {
          if (mounted) {
            PaywallScreen.show(context, isDismissible: true);
          }
        });
      });
    }
  }

  Future<void> _loadUserLanguagePreference() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('lang_users').doc(user.uid).get();
        if (doc.exists) {
          final data = doc.data()!;
          final savedLang = data['targetLanguage'] as String?;
          final savedCoach = data['preferredCoach'] as String?;
          if (mounted) {
            setState(() {
              if (savedLang != null && savedLang.isNotEmpty) {
                _userTargetLanguage = savedLang;
                _selectedLanguage = savedLang;
                _customTopicLanguage = savedLang;
              }
              if (savedCoach != null && savedCoach.isNotEmpty) {
                _selectedCoachId = savedCoach;
              }
              _isLoadingUserData = false;
            });
            _checkAndPromptPaywall(data);
          }
          return;
        }
      } catch (e) {
        debugPrint('Error loading user language: $e');
      }
    }

    if (mounted) {
      setState(() => _isLoadingUserData = false);
    }
  }

  Future<void> _savePreferredCoach(String coachId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await FirebaseFirestore.instance.collection('lang_users').doc(user.uid).set(
          {'preferredCoach': coachId},
          SetOptions(merge: true),
        );
      } catch (e) {
        debugPrint('Error saving preferred coach: $e');
      }
    }
  }

  String _getLanguageFlag(String lang) {
    for (final l in supportedLanguagesList) {
      if (l['name']?.toLowerCase() == lang.toLowerCase()) {
        return l['flag']!;
      }
    }
    return '🌐';
  }

  String _getLanguageFlagAsset(String lang) {
    for (final l in supportedLanguagesList) {
      if (l['name']?.toLowerCase() == lang.toLowerCase()) {
        return l['flagAsset'] ?? 'assets/images/flag_us.png';
      }
    }
    return 'assets/images/flag_us.png';
  }

  Widget _buildFlagBadge(String lang, {double width = 36, double height = 24, double radius = 6}) {
    final asset = _getLanguageFlagAsset(lang);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 4,
            offset: const Offset(0, 1.5),
          ),
        ],
        border: Border.all(color: Colors.white.withOpacity(0.2), width: 0.8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius > 1 ? radius - 0.8 : radius),
        child: Image.asset(
          asset,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (ctx, err, stack) => Center(
            child: Text(
              _getLanguageFlag(lang),
              style: TextStyle(fontSize: height * 0.7),
            ),
          ),
        ),
      ),
    );
  }

  // Language Setup & Selection Modal
  void _showLanguageSetupModal(BuildContext context, {bool isMandatory = false}) {
    showModalBottomSheet(
      context: context,
      isDismissible: !isMandatory,
      enableDrag: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: BoxDecoration(
                color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 12, bottom: 8),
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _isDarkMode ? Colors.white24 : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 16, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Choose Practice Language',
                                style: TextStyle(
                                  color: _textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Select your target language for speaking practice:',
                                style: TextStyle(
                                  color: _textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isMandatory)
                          IconButton(
                            onPressed: () => Navigator.pop(modalCtx),
                            icon: Icon(Icons.close_rounded, color: _textMuted),
                          ),
                      ],
                    ),
                  ),
                  Divider(height: 1, thickness: 1, color: _borderSubtle),
                  Expanded(
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                      itemCount: supportedLanguagesList.length,
                      itemBuilder: (context, index) {
                        final lang = supportedLanguagesList[index];
                        final isSelected = _userTargetLanguage == lang['name'];

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            onTap: () {
                              final chosenLang = lang['name']!;

                              // 1. First pop the modal cleanly before state mutation
                              if (Navigator.of(modalCtx).canPop()) {
                                Navigator.of(modalCtx).pop();
                              }

                              // 2. Safely defer state updates & snackbar
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted) return;
                                setState(() {
                                  _userTargetLanguage = chosenLang;
                                  _selectedLanguage = chosenLang;
                                  _customTopicLanguage = chosenLang;
                                });

                                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Target practice language set to $chosenLang!'),
                                    backgroundColor: const Color(0xFF10B981),
                                    behavior: SnackBarBehavior.floating,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              });

                              // 3. Save to Firestore lang_users in background
                              final user = FirebaseAuth.instance.currentUser;
                              if (user != null) {
                                FirebaseFirestore.instance
                                    .collection('lang_users')
                                    .doc(user.uid)
                                    .set({'targetLanguage': chosenLang}, SetOptions(merge: true))
                                    .catchError((e) => debugPrint('Error saving language: $e'));
                              }
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF6366F1).withOpacity(_isDarkMode ? 0.2 : 0.1)
                                    : (_isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC)),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected ? const Color(0xFF6366F1) : _borderSubtle,
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  _buildFlagBadge(lang['name']!, width: 44, height: 30, radius: 7),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              lang['name']!,
                                              style: TextStyle(
                                                color: _textPrimary,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                            if (lang['native'] != null) ...[
                                              const SizedBox(width: 8),
                                              Text(
                                                '(${lang['native']})',
                                                style: const TextStyle(
                                                  color: Color(0xFF818CF8),
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          lang['desc']!,
                                          style: TextStyle(
                                            color: _textMuted,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF10B981),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Center(
                                        child: Icon(Icons.check, color: Colors.white, size: 15),
                                      ),
                                    )
                                  else
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: _textMuted,
                                      size: 20,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // Duration Picker Modal before entering live call
  void _promptCallDuration(BuildContext context, TopicModel topic) async {
    // Ensure active user session seamlessly (Judge Demo / Authenticated)
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      try {
        user = await AuthSessionService.restoreOrEnsureSession();
      } catch (_) {}
    }

    // If language is not configured yet, prevent call and prompt language selection
    if (_userTargetLanguage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please choose your practice language first!'),
          backgroundColor: Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _showLanguageSetupModal(context, isMandatory: true);
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        int selectedDuration = 5;
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Center(
                          child: Text(topic.icon, style: const TextStyle(fontSize: 24)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              topic.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_getLanguageFlag(topic.language)} ${topic.language} • ${topic.level} • ${topic.category}',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.6),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // 1. Choose Coach Section (Male & Female List with Pictures & Names - Zero overflow)
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: Color(0xFFF59E0B), size: 15),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'Choose Your AI Voice Coach:',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: _selectedCoach.primaryAccent.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _selectedCoach.primaryAccent.withOpacity(0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              color: _selectedCoach.primaryAccent,
                              size: 11,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Coach ${_selectedCoach.name}',
                              style: TextStyle(
                                color: _selectedCoach.primaryAccent,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 6 Balanced, Spacious AI Coach Cards (Female & Male) with Horizontal Scrolling
                  SizedBox(
                    height: 182,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: CoachPersona.presetCoaches.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final coach = CoachPersona.presetCoaches[index];
                        final isSel = coach.id == _selectedCoachId;

                        return Container(
                          width: 112,
                          child: InkWell(
                            onTap: () {
                              setModalState(() => _selectedCoachId = coach.id);
                              setState(() => _selectedCoachId = coach.id);
                              _savePreferredCoach(coach.id);
                            },
                            borderRadius: BorderRadius.circular(18),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                              decoration: BoxDecoration(
                                gradient: isSel
                                    ? LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          coach.primaryAccent.withOpacity(0.24),
                                          const Color(0xFF0F172A),
                                        ],
                                      )
                                    : null,
                                color: isSel ? null : const Color(0xFF0F172A),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isSel ? coach.primaryAccent : Colors.white12,
                                  width: isSel ? 2 : 1,
                                ),
                                boxShadow: isSel
                                    ? [
                                        BoxShadow(
                                          color: coach.primaryAccent.withOpacity(0.35),
                                          blurRadius: 12,
                                          spreadRadius: 0,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Top active badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isSel ? coach.primaryAccent : Colors.white.withOpacity(0.06),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: isSel
                                        ? const Text(
                                            '✓ ACTIVE',
                                            style: TextStyle(
                                              color: Colors.black,
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.3,
                                            ),
                                          )
                                        : Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              ClipRRect(
                                                borderRadius: BorderRadius.circular(2),
                                                child: Image.asset(
                                                  coach.flagAsset,
                                                  width: 12,
                                                  height: 8,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) => Text(coach.flag, style: const TextStyle(fontSize: 8)),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                coach.name,
                                                style: const TextStyle(
                                                  color: Colors.white60,
                                                  fontSize: 8.5,
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: 0.3,
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                  const SizedBox(height: 8),

                                  // Avatar with glowing ring & multi-tier bulletproof image loader
                                  Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(2.5),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: isSel ? coach.primaryAccent : Colors.white24,
                                            width: isSel ? 2 : 1,
                                          ),
                                        ),
                                        child: coach.buildAvatar(radius: 25),
                                      ),
                                      Positioned(
                                        bottom: 0,
                                        right: 0,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF059669),
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(color: Colors.black, width: 1),
                                          ),
                                          child: const Text(
                                            'LIVE',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 7.5,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 7),

                                  // Coach Name + Gender Icon
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        coach.name,
                                        style: TextStyle(
                                          color: isSel ? Colors.white : Colors.white70,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        coach.isFemale ? '👩' : '👨',
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),

                                  // Accent Badge
                                  Text(
                                    coach.shortAccent,
                                    style: TextStyle(
                                      color: isSel ? coach.primaryAccent : Colors.white54,
                                      fontSize: 9.5,
                                      fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),

                                  // Tone Tag
                                  Text(
                                    coach.shortTone,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.4),
                                      fontSize: 8.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Dynamic Coach Spotlight Banner below the 3 cards
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: _selectedCoach.primaryAccent.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _selectedCoach.primaryAccent.withOpacity(0.28),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: _selectedCoach.primaryAccent.withOpacity(0.18),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.videocam_rounded,
                            color: _selectedCoach.primaryAccent,
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Coach ${_selectedCoach.name}',
                                    style: TextStyle(
                                      color: _selectedCoach.primaryAccent,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      '• ${_selectedCoach.accent}',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.65),
                                        fontSize: 10,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _selectedCoach.tagline,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.85),
                                  fontSize: 10.5,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withOpacity(0.18),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF10B981).withOpacity(0.4)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.fiber_manual_record, color: Color(0xFF10B981), size: 7),
                              SizedBox(width: 3),
                              Text(
                                '60 FPS HD',
                                style: TextStyle(
                                  color: Color(0xFF34D399),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 2. Select Duration Section
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, color: Color(0xFF818CF8), size: 15),
                      const SizedBox(width: 6),
                      const Text(
                        'Select Practice Session Duration:',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildDurationOption(
                          mins: 3,
                          title: "3 Min",
                          sub: "Quick Drill",
                          isSelected: selectedDuration == 3,
                          icon: '⚡',
                          onSelect: () => setModalState(() => selectedDuration = 3),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildDurationOption(
                          mins: 5,
                          title: "5 Min",
                          sub: "Balanced",
                          isSelected: selectedDuration == 5,
                          isPopular: true,
                          icon: '⭐',
                          onSelect: () => setModalState(() => selectedDuration = 5),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildDurationOption(
                          mins: 15,
                          title: "15 Min",
                          sub: "Deep Fluency",
                          isSelected: selectedDuration == 15,
                          icon: '🎯',
                          onSelect: () => setModalState(() => selectedDuration = 15),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildDurationOption(
                          mins: 30,
                          title: "30 Min",
                          sub: "Max Session",
                          isSelected: selectedDuration == 30,
                          icon: '🛡️',
                          onSelect: () => setModalState(() => selectedDuration = 30),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Dedicated Big Start Practice Call Action Button
                  Container(
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF10B981), Color(0xFF059669)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF10B981).withOpacity(0.4),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: () {
                        User? user = FirebaseAuth.instance.currentUser;
                        if (user == null) {
                          AuthSessionService.restoreOrEnsureSession();
                        }

                        if (Navigator.of(ctx).canPop()) {
                          Navigator.of(ctx).pop();
                        }
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (!mounted) return;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => LiveCallScreen(
                                topic: topic,
                                durationMinutes: selectedDuration,
                                coach: _selectedCoach,
                                isDarkMode: _isDarkMode,
                              ),
                            ),
                          );
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.phone_in_talk_rounded, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Start Call with Coach ${_selectedCoach.name} ($selectedDuration Min)',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.arrow_forward_rounded, color: Colors.white70, size: 18),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDurationOption({
    required int mins,
    required String title,
    required String sub,
    required bool isSelected,
    bool isPopular = false,
    String icon = '⏱️',
    required VoidCallback onSelect,
  }) {
    return InkWell(
      onTap: onSelect,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF6366F1).withOpacity(0.35),
                    const Color(0xFF0F172A),
                  ],
                )
              : (isPopular
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF6366F1).withOpacity(0.2),
                        const Color(0xFF0F172A),
                      ],
                    )
                  : null),
          color: (isSelected || isPopular) ? null : const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF818CF8)
                : (isPopular ? const Color(0xFF6366F1).withOpacity(0.5) : const Color(0xFF334155)),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withOpacity(0.35),
                    blurRadius: 10,
                    spreadRadius: 0,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected)
              Container(
                margin: const EdgeInsets.only(bottom: 3),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '✓ SELECTED',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 7.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.3,
                  ),
                ),
              )
            else if (isPopular)
              Container(
                margin: const EdgeInsets.only(bottom: 3),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '★ BEST',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 7.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.3,
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(icon, style: const TextStyle(fontSize: 11)),
              ),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white.withOpacity(0.9),
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isSelected ? const Color(0xFFA5B4FC) : Colors.white.withOpacity(0.45),
                fontSize: 8.5,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Launch a custom topic entered by the user
  void _startCustomTopicCall() {
    if (_userTargetLanguage == null) {
      _showLanguageSetupModal(context, isMandatory: true);
      return;
    }

    final topicText = _customTopicController.text.trim();
    if (topicText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a topic to talk about! (e.g. Cricket, My Favorite Movie)'),
          backgroundColor: Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final customTopic = TopicModel(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      title: topicText,
      language: _customTopicLanguage,
      level: _customTopicLevel,
      category: 'Custom Topic',
      subCategory: topicText,
      icon: '✨',
      scenario: 'You are having a spontaneous, natural spoken conversation about: "$topicText" in $_customTopicLanguage.',
      starterPrompt: 'Hello! I am excited to talk with you about "$topicText". To get us started, what are your thoughts on this?',
      starterQuestions: [
        'What made you interested in "$topicText"?',
        'Can you share an interesting experience related to this?',
      ],
      isActive: true,
    );

    _promptCallDuration(context, customTopic);
  }

  List<TopicModel> _getAllCombinedTopics(List<TopicModel> firestoreTopics) {
    final Map<String, TopicModel> map = {};
    for (final t in presetTopicCatalog) {
      map[t.id] = t;
    }
    for (final t in firestoreTopics) {
      map[t.id] = t;
    }
    return map.values.toList();
  }

  List<TopicModel> _filterTopics(List<TopicModel> all) {
    final activeLanguage = _userTargetLanguage ?? 'English';
    return all.where((t) {
      if (activeLanguage.isNotEmpty && t.language.toLowerCase() != activeLanguage.toLowerCase()) {
        return false;
      }
      if (_selectedCategory != 'All' && t.category.toLowerCase() != _selectedCategory.toLowerCase()) {
        return false;
      }
      if (_selectedLevel != 'All' && t.level.toLowerCase() != _selectedLevel.toLowerCase()) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final match = t.title.toLowerCase().contains(q) ||
            t.scenario.toLowerCase().contains(q) ||
            t.category.toLowerCase().contains(q) ||
            t.subCategory.toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    // Wrap in PopScope so browser back or hardware back doesn't pop HomeScreen or log out!
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentTabIndex != 0) {
          setState(() => _currentTabIndex = 0);
        }
      },
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('lang_topics').snapshots(),
        builder: (context, snapshot) {
          List<TopicModel> firestoreTopics = [];
          if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
            firestoreTopics = snapshot.data!.docs
                .map((d) => TopicModel.fromFirestore(d.data() as Map<String, dynamic>, d.id))
                .toList();
          }

          final allTopics = _getAllCombinedTopics(firestoreTopics);
          final filteredTopics = _filterTopics(allTopics);

          return Scaffold(
            backgroundColor: _bgScaffold,
            body: SafeArea(
              child: _buildActiveTabContent(allTopics, filteredTopics),
            ),
            bottomNavigationBar: _buildBottomNavigationBar(),
          );
        },
      ),
    );
  }

  Widget _buildActiveTabContent(List<TopicModel> allTopics, List<TopicModel> filteredTopics) {
    switch (_currentTabIndex) {
      case 0:
        return _buildHomeTab(allTopics);
      case 1:
        return _buildConversationsTab(filteredTopics);
      case 2:
        return _buildTargetsAndWinnersTab();
      case 3:
        return _buildPackagesAndStoreTab();
      case 4:
        return _buildProfileTab();
      default:
        return _buildHomeTab(allTopics);
    }
  }

  // -------------------------------------------------------------
  // BOTTOM NAVIGATION BAR (5 DEDICATED MODERN TABS)
  // -------------------------------------------------------------
  Widget _buildBottomNavigationBar() {
    final List<Map<String, dynamic>> navItems = [
      {'title': 'Home', 'icon': Icons.grid_view_rounded, 'inactiveIcon': Icons.grid_view_outlined},
      {'title': 'Calls', 'icon': Icons.headset_mic_rounded, 'inactiveIcon': Icons.headset_mic_outlined},
      {'title': 'Targets', 'icon': Icons.emoji_events_rounded, 'inactiveIcon': Icons.emoji_events_outlined},
      {'title': 'Plans', 'icon': Icons.workspace_premium_rounded, 'inactiveIcon': Icons.workspace_premium_outlined},
      {'title': 'Profile', 'icon': Icons.account_circle_rounded, 'inactiveIcon': Icons.account_circle_outlined},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        border: Border(top: BorderSide(color: _borderSubtle, width: 1.2)),
        boxShadow: [
          BoxShadow(
            color: _isDarkMode ? Colors.black.withOpacity(0.45) : Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(navItems.length, (index) {
            final isSelected = _currentTabIndex == index;
            final item = navItems[index];
            return InkWell(
              onTap: () => setState(() => _currentTabIndex = index),
              borderRadius: BorderRadius.circular(16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF6366F1).withOpacity(_isDarkMode ? 0.22 : 0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  border: isSelected
                      ? Border.all(
                          color: const Color(0xFF6366F1).withOpacity(_isDarkMode ? 0.5 : 0.35),
                          width: 1,
                        )
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSelected ? (item['icon'] as IconData) : (item['inactiveIcon'] as IconData),
                      color: isSelected
                          ? const Color(0xFF6366F1)
                          : (_isDarkMode ? Colors.white.withOpacity(0.45) : const Color(0xFF94A3B8)),
                      size: isSelected ? 22 : 21,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item['title'] as String,
                      style: TextStyle(
                        color: isSelected
                            ? const Color(0xFF6366F1)
                            : (_isDarkMode ? Colors.white.withOpacity(0.5) : const Color(0xFF64748B)),
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                        fontSize: 10.5,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 0: HOME TAB (AI COACH DASHBOARD)
  // -------------------------------------------------------------
  // -------------------------------------------------------------
  // STICKY TOP HEADER (FIXED ON SCROLL WITH THEME TOGGLE)
  // -------------------------------------------------------------
  Widget _buildStickyHomeHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: _isDarkMode ? const Color(0xFF0F172A).withOpacity(0.96) : Colors.white.withOpacity(0.96),
        border: Border(bottom: BorderSide(color: _borderSubtle)),
        boxShadow: [
          BoxShadow(
            color: _isDarkMode ? Colors.black.withOpacity(0.35) : Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // App Logo + SpeakFlow AI Brand
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6366F1).withOpacity(0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Image.asset(
                    'assets/images/app_logo.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: 'SpeakFlow',
                          style: TextStyle(
                            color: _textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const TextSpan(
                          text: ' AI',
                          style: TextStyle(
                            color: Color(0xFF38BDF8),
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFF10B981),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Voice Coach Online',
                        style: TextStyle(color: _textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),

          Row(
            children: [
              // Active Language Switcher Chip
              InkWell(
                onTap: () => _showLanguageSetupModal(context, isMandatory: false),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withOpacity(_isDarkMode ? 0.18 : 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      _buildFlagBadge(_userTargetLanguage ?? 'English', width: 20, height: 14, radius: 3),
                      const SizedBox(width: 6),
                      Text(
                        _userTargetLanguage ?? 'Set Lang',
                        style: TextStyle(
                          color: _isDarkMode ? const Color(0xFF818CF8) : const Color(0xFF4361EE),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Text('▼', style: TextStyle(color: _isDarkMode ? const Color(0xFF818CF8) : const Color(0xFF4361EE), fontSize: 9)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Light / Dark Theme Switcher
              InkWell(
                onTap: () {
                  setState(() {
                    _isDarkMode = !_isDarkMode;
                  });
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: _isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                    shape: BoxShape.circle,
                    border: Border.all(color: _borderSubtle),
                  ),
                  child: Icon(
                    _isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                    color: _isDarkMode ? const Color(0xFFFBBF24) : const Color(0xFF4361EE),
                    size: 19,
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Notification Bell Icon with Badge
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('lang_notifications').limit(10).snapshots(),
                builder: (context, notifSnap) {
                  final count = notifSnap.data?.docs.length ?? 0;
                  return InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                      );
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: _isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                        border: Border.all(color: _borderSubtle),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(Icons.notifications_outlined, color: _textPrimary, size: 19),
                          if (count > 0)
                            Positioned(
                              top: -2,
                              right: -2,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEF4444),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 0: HOME TAB (AI COACH DASHBOARD WITH STICKY HEADER)
  // -------------------------------------------------------------
  Widget _buildHomeTab(List<TopicModel> allTopics) {
    // Pick topics matching the user's active language
    final langTopics = allTopics.where((t) {
      if (_userTargetLanguage == null || _userTargetLanguage!.isEmpty) return true;
      return t.language.toLowerCase() == _userTargetLanguage!.toLowerCase();
    }).toList();

    // Show 20 diverse, engaging scenarios for scrolling!
    final List<TopicModel> displayTopics = List.from(langTopics);
    for (final t in allTopics) {
      if (displayTopics.length >= 20) break;
      if (!displayTopics.any((dt) => dt.id == t.id)) {
        displayTopics.add(t);
      }
    }

    return Column(
      children: [
        // FIXED STICKY TOP HEADER
        _buildStickyHomeHeader(),

        // SCROLLABLE CONTENT BODY
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Mandatory Language Setup Banner (if not yet configured)
                if (_userTargetLanguage == null)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFDC2626), Color(0xFF991B1B)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Text('⚠️', style: TextStyle(fontSize: 22)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Language Setup Required',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              Text(
                                'Select your practice language before starting interactive voice calls.',
                                style: TextStyle(color: Colors.white70, fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => _showLanguageSetupModal(context, isMandatory: true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFFDC2626),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                          ),
                          child: const Text('Setup'),
                        ),
                      ],
                    ),
                  ),

                // Daily Free Practice Time & Quota Status Pill
                _buildDailyQuotaBanner(),

                // Glowing Quick Call Action Hero Box with 3D AI Voice Coach Mascot
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isDarkMode
                          ? const [Color(0xFF312E81), Color(0xFF4C1D95), Color(0xFF1E1B4B)]
                          : const [Color(0xFF4361EE), Color(0xFF3B82F6), Color(0xFF1D4ED8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withOpacity(_isDarkMode ? 0.35 : 0.25),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                    border: Border.all(color: Colors.white.withOpacity(0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '⚡ Spoken AI Call (${_userTargetLanguage ?? "Select Lang"})',
                                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    _buildMiniSoundWave(),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Practice Speaking Naturally',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 19,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'AI talks proactively, analyzes your accent & grammar live, and gives instant pronunciation drills.',
                                  style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 11.5, height: 1.35),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          // 3D AI Voice Coach Mascot Avatar
                          Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF38BDF8).withOpacity(0.4),
                                  blurRadius: 16,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/hero_ai_coach.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                if (_userTargetLanguage == null) {
                                  _showLanguageSetupModal(context, isMandatory: true);
                                  return;
                                }
                                // Trigger Quick Call in user's target language
                                final pool = allTopics.where((t) => t.language.toLowerCase() == _userTargetLanguage!.toLowerCase()).toList();
                                final randomTopic = pool.isNotEmpty ? (pool..shuffle()).first : allTopics.first;
                                _promptCallDuration(context, randomTopic);
                              },
                              icon: const Icon(Icons.call, size: 18),
                              label: Text('Quick Call (${_userTargetLanguage ?? "Select"})'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                elevation: 4,
                                textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          InkWell(
                            onTap: () => setState(() => _currentTabIndex = 1),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white24),
                              ),
                              child: const Icon(Icons.format_list_bulleted, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
          // User Stats Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: _buildStatCard('Target Lang', _userTargetLanguage ?? 'None', Icons.translate, const Color(0xFF60A5FA))),
                const SizedBox(width: 8),
                Expanded(child: _buildStatCard('Avg Fluency', '89%', Icons.trending_up, const Color(0xFF34D399))),
                const SizedBox(width: 8),
                Expanded(child: _buildStatCard('Scenarios', '${allTopics.length}+', Icons.menu_book, const Color(0xFFA78BFA))),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Gamified Weekly Targets & Sprint Card on Home
          _buildHomeWeeklyTargetCard(),

          const SizedBox(height: 18),

          // Quick Topic Launcher / Custom Input
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _isDarkMode
                      ? const [Color(0xFF1E293B), Color(0xFF0F172A)]
                      : const [Colors.white, Color(0xFFF8FAFC)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF818CF8).withOpacity(_isDarkMode ? 0.35 : 0.28),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withOpacity(_isDarkMode ? 0.12 : 0.08),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6366F1).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.edit_note_rounded, color: Color(0xFF818CF8), size: 18),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Speak About Any Custom Topic (${_userTargetLanguage ?? "Select Lang"})',
                        style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Type any custom scenario or topic (Cricket, Travel, Tech) for live practice:',
                    style: TextStyle(color: _textSecondary, fontSize: 11),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _customTopicController,
                          style: TextStyle(color: _textPrimary, fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'e.g. Cricket World Cup, Traveling in Spain...',
                            hintStyle: TextStyle(color: _textMuted, fontSize: 12),
                            filled: true,
                            fillColor: _isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: _isDarkMode ? Colors.white12 : const Color(0xFFE2E8F0),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: _isDarkMode ? Colors.white12 : const Color(0xFFE2E8F0),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFF6366F1), width: 1.5),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _startCustomTopicCall,
                        icon: const Icon(Icons.call, size: 16),
                        label: const Text('Call', style: TextStyle(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6366F1),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 2,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 22),

          // Categories Horizontal Quick Access
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Explore by Interests',
                  style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 15),
                ),
                TextButton(
                  onPressed: () => setState(() => _currentTabIndex = 2),
                  child: const Text('View All', style: TextStyle(color: Color(0xFF818CF8), fontSize: 12)),
                ),
              ],
            ),
          ),



          SizedBox(
            height: 72,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _buildCategoryPill('🏏', 'Sports', 'Cricket, Football...', badge: '🔥 20', themeColor: const Color(0xFF10B981)),
                _buildCategoryPill('✈️', 'Travel', 'Hotel, Airport...', badge: '⭐ Hot', themeColor: const Color(0xFF38BDF8)),
                _buildCategoryPill('🍕', 'Food', 'Cafe, Dining...', badge: '🍕 Yummy', themeColor: const Color(0xFFF59E0B)),
                _buildCategoryPill('💼', 'Career', 'Interviews, Pitch...', badge: '💼 Pro', themeColor: const Color(0xFFA855F7)),
                _buildCategoryPill('🎮', 'Entertainment', 'Games, Movies...', badge: '🎮 Fun', themeColor: const Color(0xFFF43F5E)),
                _buildCategoryPill('🤖', 'Tech', 'AI, Future, Devices...', badge: '⚡ AI', themeColor: const Color(0xFF14B8A6)),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Featured & Trending Scenarios (20 Topics Scrollable)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.local_fire_department_rounded, color: Color(0xFFF59E0B), size: 20),
                    const SizedBox(width: 6),
                    Text(
                      'Featured & Trending Scenarios (${displayTopics.length})',
                      style: TextStyle(
                        color: _textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() => _currentTabIndex = 1); // Open Calls Page!
                  },
                  icon: const Icon(Icons.arrow_forward_ios, size: 12, color: Color(0xFF818CF8)),
                  label: const Text(
                    'View All',
                    style: TextStyle(
                      color: Color(0xFF818CF8),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),


          const SizedBox(height: 4),

          // 20 Scenario Cards List
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: displayTopics.map((topic) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildScenarioCard(topic),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 12),

          // More / Explore All Calls Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF312E81), Color(0xFF1E1B4B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.4)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withOpacity(0.2),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    setState(() => _currentTabIndex = 1); // Switch to Calls Page!
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6366F1).withOpacity(0.35),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.phone_in_talk_rounded, color: Color(0xFFA5B4FC), size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Explore All 80+ Practice Calls',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Browse all languages, search topics & filters',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.65),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_rounded, color: Color(0xFF818CF8), size: 22),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    ),
  ),
],
);
}

  Widget _buildMiniSoundWave() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _waveBar(8, const Color(0xFF34D399)),
        const SizedBox(width: 2.5),
        _waveBar(16, const Color(0xFF10B981)),
        const SizedBox(width: 2.5),
        _waveBar(22, const Color(0xFF34D399)),
        const SizedBox(width: 2.5),
        _waveBar(14, const Color(0xFF6EE7B7)),
        const SizedBox(width: 2.5),
        _waveBar(9, const Color(0xFF34D399)),
      ],
    );
  }

  Widget _waveBar(double height, Color color) {
    return Container(
      width: 3.5,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    // Dynamic soft-pastel tints for Light Mode, and sleek titanium slate for Dark Mode
    final List<Color> cardGradient = _isDarkMode
        ? const [Color(0xFF1E293B), Color(0xFF0F172A)]
        : label == 'Target Lang'
            ? const [Color(0xFFEFF6FF), Color(0xFFDBEAFE)]
            : label == 'Avg Fluency'
                ? const [Color(0xFFECFDF5), Color(0xFFD1FAE5)]
                : const [Color(0xFFF5F3FF), Color(0xFFEDE9FE)];

    final Color borderColor = _isDarkMode
        ? _borderSubtle
        : color.withOpacity(0.35);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: cardGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: _isDarkMode
            ? [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : [
                BoxShadow(
                  color: color.withOpacity(0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Column(
        children: [
          if (label == 'Target Lang' && value != 'None')
            _buildFlagBadge(value, width: 28, height: 18, radius: 4)
          else
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: _isDarkMode ? color.withOpacity(0.15) : Colors.white.withOpacity(0.85),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 18),
            ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: _isDarkMode ? _textSecondary : const Color(0xFF475569),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPill(String emoji, String category, String sub, {String? badge, Color? themeColor}) {
    final Color accent = themeColor ?? const Color(0xFF6366F1);

    return InkWell(
      onTap: () {
        setState(() {
          _selectedCategory = category;
          _currentTabIndex = 1; // switch to conversations tab
        });
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 156,
        margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              accent.withOpacity(_isDarkMode ? 0.22 : 0.12),
              _isDarkMode ? const Color(0xFF1E293B).withOpacity(0.9) : Colors.white,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withOpacity(_isDarkMode ? 0.4 : 0.25), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: _isDarkMode ? accent.withOpacity(0.12) : const Color(0xFF64748B).withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    accent.withOpacity(_isDarkMode ? 0.35 : 0.2),
                    accent.withOpacity(_isDarkMode ? 0.15 : 0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withOpacity(_isDarkMode ? 0.5 : 0.3), width: 1),
                boxShadow: [
                  BoxShadow(
                    color: accent.withOpacity(_isDarkMode ? 0.25 : 0.15),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
                          decoration: BoxDecoration(
                            color: accent.withOpacity(0.25),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            badge,
                            style: TextStyle(
                              color: accent,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _textSecondary,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // -------------------------------------------------------------
  // TAB 1: CONVERSATIONS / CALLS TAB (DEDICATED CALLING PAGE)
  // -------------------------------------------------------------
  Widget _buildConversationsTab(List<TopicModel> topics) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // -----------------------------------------------------------
        // UNIFIED LUXURY VOICE STUDIO HEADER HUB
        // -----------------------------------------------------------
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF1E1B4B), // deep royal indigo
                Color(0xFF171F38), // twilight navy
                Color(0xFF0F172A), // solid dark slate
              ],
            ),
            border: Border(
              bottom: BorderSide(
                color: const Color(0xFF6366F1).withOpacity(0.35),
                width: 1.2,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.4),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Studio Title, Online Pulse, Language Selector & Reset
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6366F1).withOpacity(0.45),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/images/app_logo.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Speaking Scenarios',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Row(
                          children: const [
                            Icon(Icons.circle, color: Color(0xFF34D399), size: 6),
                            SizedBox(width: 4),
                            Text(
                              'AI Voice Coach Online',
                              style: TextStyle(color: Color(0xFF34D399), fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Language Dropdown Pill (Tappable to change language!)
                  InkWell(
                    onTap: () => _showLanguageSetupModal(context),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF312E81), Color(0xFF1E1B4B)],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF818CF8).withOpacity(0.5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildFlagBadge(_userTargetLanguage ?? 'English', width: 16, height: 11, radius: 2),
                          const SizedBox(width: 5),
                          Text(
                            _userTargetLanguage ?? 'English',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                          ),
                          const Icon(Icons.arrow_drop_down_rounded, color: Color(0xFFA5B4FC), size: 16),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Reset Filter Button
                  InkWell(
                    onTap: () {
                      setState(() {
                        _selectedLanguage = _userTargetLanguage ?? 'English';
                        _selectedCategory = 'All';
                        _selectedLevel = 'All';
                        _searchQuery = '';
                      });
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: const Icon(Icons.refresh_rounded, color: Colors.white70, size: 16),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Row 2: Search Bar with glass styling
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.25)),
                ),
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Search 150+ scenarios (e.g. pizza, hotel, flight)...',
                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
                    prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFFA5B4FC), size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, color: Colors.white54, size: 18),
                            onPressed: () => setState(() => _searchQuery = ''),
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFF0F172A),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Row 3: Horizontal Category Filter Chips with Food and Travel first
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    {'name': 'All', 'icon': '🌟'},
                    {'name': 'Food', 'icon': '🍕'},
                    {'name': 'Travel', 'icon': '✈️'},
                    {'name': 'Sports', 'icon': '🏏'},
                    {'name': 'Career', 'icon': '💼'},
                    {'name': 'Entertainment', 'icon': '🎮'},
                    {'name': 'Daily Life', 'icon': '☕'},
                    {'name': 'Tech', 'icon': '🤖'},
                    {'name': 'Social', 'icon': '👥'},
                  ].map((catItem) {
                    final cat = catItem['name']!;
                    final iconStr = catItem['icon']!;
                    final isSelected = _selectedCategory.toLowerCase() == cat.toLowerCase();

                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InkWell(
                        onTap: () => setState(() => _selectedCategory = cat),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? const LinearGradient(
                                    colors: [Color(0xFF10B981), Color(0xFF059669)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : null,
                            color: isSelected ? null : const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? const Color(0xFF34D399) : Colors.white.withOpacity(0.08),
                              width: isSelected ? 1.4 : 1,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFF10B981).withOpacity(0.35),
                                      blurRadius: 8,
                                      spreadRadius: 0.5,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(iconStr, style: const TextStyle(fontSize: 13)),
                              const SizedBox(width: 5),
                              Text(
                                cat,
                                style: TextStyle(
                                  color: isSelected ? Colors.white : Colors.white70,
                                  fontWeight: isSelected ? FontWeight.w900 : FontWeight.w500,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),

        // Sub-header showing active filter summary
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  _buildFlagBadge(_userTargetLanguage ?? 'English', width: 14, height: 9.5, radius: 2),
                  const SizedBox(width: 6),
                  Text(
                    '${topics.length} ${_selectedCategory == "All" ? "" : "$_selectedCategory "}Scenarios in ${_userTargetLanguage ?? "English"}',
                    style: TextStyle(
                      color: _isDarkMode ? Colors.white70 : const Color(0xFF334155),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(_isDarkMode ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${topics.length} Live',
                  style: TextStyle(
                    color: _isDarkMode ? const Color(0xFF34D399) : const Color(0xFF059669),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),

        // List of Scenarios
        Expanded(
          child: topics.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off, color: _isDarkMode ? Colors.white30 : const Color(0xFF94A3B8), size: 48),
                      const SizedBox(height: 8),
                      Text('No scenarios found matching your filter.', style: TextStyle(color: _textSecondary, fontSize: 13)),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _selectedLanguage = 'All';
                            _selectedCategory = 'All';
                            _searchQuery = '';
                          });
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6366F1)),
                        child: const Text('Clear Filters'),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: topics.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    return _buildScenarioCard(topics[index]);
                  },
                ),
        ),
      ],
    );
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'sports':
        return const Color(0xFF10B981); // Emerald
      case 'travel':
        return const Color(0xFF38BDF8); // Sky Blue
      case 'food':
        return const Color(0xFFF59E0B); // Amber
      case 'career':
      case 'business':
        return const Color(0xFFA855F7); // Purple
      case 'entertainment':
        return const Color(0xFFF43F5E); // Rose
      case 'tech':
      case 'ai':
        return const Color(0xFF14B8A6); // Teal
      default:
        return const Color(0xFF818CF8); // Indigo
    }
  }

  Widget _buildScenarioCard(TopicModel topic) {
    Color levelColor = const Color(0xFF10B981);
    if (topic.level.toLowerCase().contains('inter')) {
      levelColor = const Color(0xFFF59E0B);
    } else if (topic.level.toLowerCase().contains('adv')) {
      levelColor = const Color(0xFFA855F7);
    }

    final Color catColor = _getCategoryColor(topic.category);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _isDarkMode
              ? const [Color(0xFF1E293B), Color(0xFF0F172A)]
              : [Colors.white, const Color(0xFFFAFAFC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _isDarkMode ? catColor.withOpacity(0.25) : catColor.withOpacity(0.2),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: _isDarkMode ? Colors.black.withOpacity(0.28) : const Color(0xFF64748B).withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _promptCallDuration(context, topic),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                // Glowing Category Squircle Icon
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        catColor.withOpacity(0.3),
                        catColor.withOpacity(0.12),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: catColor.withOpacity(0.45), width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: catColor.withOpacity(0.22),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(topic.icon, style: const TextStyle(fontSize: 24)),
                  ),
                ),
                const SizedBox(width: 14),

                // Title, Scenario and Badges
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        topic.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        topic.scenario,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _textSecondary,
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          // Real Flag Badge + Language
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6366F1).withOpacity(0.18),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.35), width: 0.8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildFlagBadge(topic.language, width: 14, height: 10, radius: 2),
                                const SizedBox(width: 5),
                                Text(
                                  topic.language,
                                  style: TextStyle(
                                    color: _isDarkMode ? const Color(0xFFA5B4FC) : const Color(0xFF4338CA),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),

                          // Category Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: catColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: catColor.withOpacity(0.35), width: 0.8),
                            ),
                            child: Text(
                              topic.category,
                              style: TextStyle(
                                color: catColor,
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),

                          // Level Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: levelColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: levelColor.withOpacity(0.35), width: 0.8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: levelColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  topic.level,
                                  style: TextStyle(
                                    color: levelColor,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // Glowing Luxury Call Button
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF10B981), Color(0xFF059669)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF10B981).withOpacity(0.4),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(Icons.call, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // DAILY QUOTA BANNER & HOME WEEKLY TARGET CARD
  // -------------------------------------------------------------
  Widget _buildDailyQuotaBanner() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('lang_settings').doc('time_limits').snapshots(),
      builder: (context, settingsSnap) {
        final settingsData = (settingsSnap.hasData && settingsSnap.data != null && settingsSnap.data!.exists)
            ? (settingsSnap.data!.data() as Map<String, dynamic>?) ?? {}
            : {};
        final int dailyFreeLimit = (settingsData['dailyFreeMinutes'] is num)
            ? (settingsData['dailyFreeMinutes'] as num).toInt()
            : 10;

        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('lang_users').doc(user.uid).snapshots(),
          builder: (context, userSnap) {
            final userData = (userSnap.hasData && userSnap.data != null && userSnap.data!.exists)
                ? (userSnap.data!.data() as Map<String, dynamic>?) ?? {}
                : {};

            final bool isVip = userData['isVipMonthly'] == true || AuthSessionService.isDemoVip;
            final String today = DateTime.now().toIso8601String().substring(0, 10);
            final String? lastDate = userData['lastUsageDate'] as String?;
            final int usedToday = (lastDate == today) ? ((userData['dailyMinutesUsed'] as num?)?.toInt() ?? 0) : 0;
            final int extraMinutes = (userData['extraMinutes'] as num?)?.toInt() ?? 0;
            final int remainingFree = (dailyFreeLimit - usedToday).clamp(0, dailyFreeLimit);
            final double usedPct = (usedToday / dailyFreeLimit).clamp(0.0, 1.0);

            return Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isVip
                      ? [const Color(0xFF78350F).withOpacity(0.9), const Color(0xFF1E1B4B)]
                      : [const Color(0xFF1E293B), const Color(0xFF0F172A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isVip
                      ? const Color(0xFFF59E0B).withOpacity(0.6)
                      : (remainingFree <= 2 ? const Color(0xFFEF4444).withOpacity(0.5) : const Color(0xFF6366F1).withOpacity(0.35)),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isVip ? const Color(0xFFF59E0B).withOpacity(0.12) : const Color(0xFF6366F1).withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isVip ? const Color(0xFFF59E0B).withOpacity(0.2) : const Color(0xFF6366F1).withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isVip ? Icons.workspace_premium : Icons.timer_outlined,
                          color: isVip ? const Color(0xFFFBBF24) : const Color(0xFF818CF8),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  isVip
                                      ? '👑 VIP Unlimited Speaking Pass'
                                      : 'Free Daily Practice: $remainingFree min left',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                if (extraMinutes > 0 && !isVip) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF10B981).withOpacity(0.25),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: const Color(0xFF10B981).withOpacity(0.5), width: 0.8),
                                    ),
                                    child: Text(
                                      '+$extraMinutes Extra',
                                      style: const TextStyle(
                                        color: Color(0xFF34D399),
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isVip
                                  ? 'Uncapped speaking time • Priority AI Voice Coach active'
                                  : 'Today: $usedToday mins used • $dailyFreeLimit min free daily quota (Resets midnight)',
                              style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          if (isVip) {
                            setState(() => _currentTabIndex = 3);
                          } else {
                            PaywallScreen.show(context);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isVip ? const Color(0xFFF59E0B) : const Color(0xFF6366F1),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        child: Text(
                          isVip ? 'VIP Active' : '👑 Pro / Top Up',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  if (!isVip) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: usedPct,
                        backgroundColor: Colors.white12,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          remainingFree <= 2 ? const Color(0xFFEF4444) : const Color(0xFF34D399),
                        ),
                        minHeight: 5,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHomeWeeklyTargetCard() {
    final user = FirebaseAuth.instance.currentUser;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('lang_targets')
          .where('isActive', isEqualTo: true)
          .limit(1)
          .snapshots(),
      builder: (context, targetSnap) {
        TargetModel target = TargetModel.defaultWeeklyTarget;
        if (targetSnap.hasData && targetSnap.data!.docs.isNotEmpty) {
          final doc = targetSnap.data!.docs.first;
          target = TargetModel.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
        }

        return StreamBuilder<DocumentSnapshot>(
          stream: user != null
              ? FirebaseFirestore.instance.collection('lang_users').doc(user.uid).snapshots()
              : const Stream.empty(),
          builder: (context, userSnap) {
            final userData = (userSnap.hasData && userSnap.data != null && userSnap.data!.exists)
                ? (userSnap.data!.data() as Map<String, dynamic>?) ?? {}
                : {};

            final String today = DateTime.now().toIso8601String().substring(0, 10);
            final String? lastDate = userData['lastUsageDate'] as String?;
            final int todayMinutes = (lastDate == today) ? ((userData['dailyMinutesUsed'] as num?)?.toInt() ?? 0) : 0;
            final int weeklyMinutes = (userData['weeklyMinutes'] as num?)?.toInt() ?? 0;
            final List<dynamic> activeDates = userData['activeDates'] ?? [];
            final int streak = (userData['streak'] as num?)?.toInt() ?? activeDates.length;

            final double dailyProgress = (todayMinutes / target.dailyMinutesGoal).clamp(0.0, 1.0);
            final double weeklyProgress = (weeklyMinutes / target.weeklyMinutesGoal).clamp(0.0, 1.0);
            final int weeklyPercent = (weeklyProgress * 100).toInt();

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _isDarkMode
                        ? const [Color(0xFF1E1B4B), Color(0xFF1E293B), Color(0xFF0F172A)]
                        : const [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withOpacity(_isDarkMode ? 0.35 : 0.45),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _isDarkMode
                          ? const Color(0xFFF59E0B).withOpacity(0.12)
                          : const Color(0xFFF59E0B).withOpacity(0.15),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF59E0B).withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.emoji_events, color: Color(0xFFFBBF24), size: 18),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    target.title,
                                    style: TextStyle(
                                      color: _textPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    'Weekly Fluency Sprint • +${target.rewardPoints} XP',
                                    style: TextStyle(
                                      color: _isDarkMode ? const Color(0xFFFBBF24).withOpacity(0.85) : const Color(0xFFD97706),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withOpacity(0.18),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFF10B981).withOpacity(0.4)),
                            ),
                            child: Row(
                              children: [
                                const Text('🔥', style: TextStyle(fontSize: 10)),
                                const SizedBox(width: 3),
                                Text(
                                  '$streak Day Streak',
                                  style: const TextStyle(
                                    color: Color(0xFF34D399),
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Today's Spoken Goal Progress
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Today\'s Goal: $todayMinutes / ${target.dailyMinutesGoal} min',
                            style: TextStyle(color: _textSecondary, fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            todayMinutes >= target.dailyMinutesGoal ? 'Done! ⭐' : '${(dailyProgress * 100).toInt()}%',
                            style: TextStyle(
                              color: todayMinutes >= target.dailyMinutesGoal ? const Color(0xFF34D399) : const Color(0xFF818CF8),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: dailyProgress,
                          backgroundColor: _isDarkMode ? Colors.white.withOpacity(0.08) : const Color(0xFFE2E8F0),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            todayMinutes >= target.dailyMinutesGoal ? const Color(0xFF10B981) : const Color(0xFF6366F1),
                          ),
                          minHeight: 6,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Weekly Spoken Minutes Progress
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Weekly Sprint: $weeklyMinutes / ${target.weeklyMinutesGoal} min',
                            style: TextStyle(color: _textSecondary, fontSize: 10),
                          ),
                          Text(
                            '$weeklyPercent% completed',
                            style: TextStyle(color: _textSecondary, fontSize: 10),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Action Button: View Weekly Winners Leaderboard
                      InkWell(
                        onTap: () => setState(() => _currentTabIndex = 2), // Switch to Targets & Winners tab!
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                          decoration: BoxDecoration(
                            color: _isDarkMode ? Colors.white.withOpacity(0.06) : const Color(0xFFFEF3C7).withOpacity(0.55),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _isDarkMode ? Colors.white.withOpacity(0.1) : const Color(0xFFFDE68A)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('🥇', style: TextStyle(fontSize: 14)),
                              const SizedBox(width: 6),
                              Text(
                                'View Weekly Winners & Leaderboard',
                                style: TextStyle(
                                  color: _isDarkMode ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.arrow_forward_ios, color: _isDarkMode ? const Color(0xFFFBBF24) : const Color(0xFFB45309), size: 10),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // -------------------------------------------------------------
  // HELPER: MODERN 7-DAY STREAK CHIPS
  // -------------------------------------------------------------
  List<Widget> _buildWeekStreakChips(List<dynamic> activeDates) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final now = DateTime.now();
    final currentDayWeekday = now.weekday; // 1 = Mon, 7 = Sun

    return List.generate(7, (idx) {
      final dayNumber = idx + 1;
      final isPastOrToday = dayNumber <= currentDayWeekday;
      final isActive = activeDates.isNotEmpty && isPastOrToday;
      final isToday = dayNumber == currentDayWeekday;

      final Color activeBg = _isDarkMode ? const Color(0xFF10B981).withOpacity(0.18) : const Color(0xFFD1FAE5);
      final Color todayBg = _isDarkMode ? const Color(0xFF6366F1).withOpacity(0.2) : const Color(0xFFEEF2FF);
      final Color inactiveBg = _isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);

      final Color activeBorder = const Color(0xFF10B981);
      final Color todayBorder = const Color(0xFF818CF8);
      final Color inactiveBorder = _isDarkMode ? Colors.white.withOpacity(0.08) : const Color(0xFFCBD5E1);

      return Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2.5),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? activeBg : (isToday ? todayBg : inactiveBg),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? activeBorder : (isToday ? todayBorder : inactiveBorder),
              width: isToday ? 1.5 : 1,
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: const Color(0xFF10B981).withOpacity(_isDarkMode ? 0.25 : 0.15),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                days[idx],
                style: TextStyle(
                  color: isToday
                      ? (_isDarkMode ? Colors.white : const Color(0xFF4338CA))
                      : (isActive ? const Color(0xFF059669) : (_isDarkMode ? Colors.white60 : const Color(0xFF64748B))),
                  fontSize: 10,
                  fontWeight: isToday ? FontWeight.bold : FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Icon(
                isActive
                    ? Icons.check_circle_rounded
                    : (isToday ? Icons.local_fire_department_rounded : Icons.circle_outlined),
                color: isActive
                    ? const Color(0xFF10B981)
                    : (isToday ? const Color(0xFFF59E0B) : (_isDarkMode ? Colors.white24 : const Color(0xFF94A3B8))),
                size: 15,
              ),
            ],
          ),
        ),
      );
    });
  }

  // -------------------------------------------------------------
  // TAB 2: WEEKLY TARGETS & WINNERS LEADERBOARD
  // -------------------------------------------------------------
  Widget _buildTargetsAndWinnersTab() {
    final user = FirebaseAuth.instance.currentUser;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('lang_targets').where('isActive', isEqualTo: true).snapshots(),
      builder: (context, targetSnap) {
        TargetModel activeTarget = TargetModel.defaultWeeklyTarget;
        if (targetSnap.hasData && targetSnap.data!.docs.isNotEmpty) {
          final doc = targetSnap.data!.docs.first;
          activeTarget = TargetModel.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
        }

        return StreamBuilder<DocumentSnapshot>(
          stream: user != null
              ? FirebaseFirestore.instance.collection('lang_users').doc(user.uid).snapshots()
              : const Stream.empty(),
          builder: (context, userSnap) {
            final userData = (userSnap.hasData && userSnap.data != null && userSnap.data!.exists)
                ? (userSnap.data!.data() as Map<String, dynamic>?) ?? {}
                : {};

            final String today = DateTime.now().toIso8601String().substring(0, 10);
            final String? lastDate = userData['lastUsageDate'] as String?;
            final int todayMins = (lastDate == today) ? ((userData['dailyMinutesUsed'] as num?)?.toInt() ?? 0) : 0;
            final int weeklyMins = (userData['weeklyMinutes'] as num?)?.toInt() ?? 0;
            final List<dynamic> activeDates = userData['activeDates'] ?? [];

            final double dailyPct = (todayMins / activeTarget.dailyMinutesGoal).clamp(0.0, 1.0);
            final double weeklyPct = (weeklyMins / activeTarget.weeklyMinutesGoal).clamp(0.0, 1.0);

            return Column(
              children: [
                _buildStickyHomeHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Achievement Hero Banner Header (Student + AI Robot Trophy Illustration)
                        Container(
                          width: double.infinity,
                          height: 132,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: _isDarkMode
                                  ? const Color(0xFF6366F1).withValues(alpha: 0.45)
                                  : const Color(0xFFF59E0B).withValues(alpha: 0.45),
                              width: 1.3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF3B82F6).withValues(alpha: _isDarkMode ? 0.24 : 0.14),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(21),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(
                                  'assets/images/targets_achievement_hero.jpg',
                                  fit: BoxFit.cover,
                                  alignment: Alignment.centerRight,
                                ),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [
                                        const Color(0xFF070D24).withValues(alpha: 0.94),
                                        const Color(0xFF0B1538).withValues(alpha: 0.78),
                                        const Color(0xFF0B1538).withValues(alpha: 0.08),
                                      ],
                                      stops: const [0.0, 0.56, 1.0],
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  child: FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: 0.62,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF10B981).withValues(alpha: 0.22),
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(color: const Color(0xFF34D399).withValues(alpha: 0.5)),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.emoji_events_rounded, color: Color(0xFFFBBF24), size: 11),
                                              SizedBox(width: 4),
                                              Text(
                                                'SEASON 1 LIVE',
                                                style: TextStyle(
                                                  color: Color(0xFF6EE7B7),
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 0.4,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        const Text(
                                          'Weekly Targets\n& Podium',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 17,
                                            height: 1.15,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Speak daily & win the Gold Trophy!',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white.withValues(alpha: 0.82),
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                  const SizedBox(height: 16),

                  // Active Challenge Card (Luxury Quest Card)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _isDarkMode
                            ? const [Color(0xFF1E293B), Color(0xFF0F172A)]
                            : const [Color(0xFFFFFBEB), Colors.white],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: _isDarkMode
                            ? const Color(0xFF6366F1).withOpacity(0.35)
                            : const Color(0xFFF59E0B).withOpacity(0.35),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _isDarkMode
                              ? const Color(0xFF6366F1).withOpacity(0.12)
                              : const Color(0xFF64748B).withOpacity(0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B).withOpacity(_isDarkMode ? 0.18 : 0.12),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.5)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.stars_rounded, color: Color(0xFFFBBF24), size: 14),
                                  const SizedBox(width: 4),
                                  Text(
                                    activeTarget.rewardBadge,
                                    style: TextStyle(
                                      color: _isDarkMode ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF10B981), Color(0xFF059669)],
                                ),
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF10B981).withOpacity(0.3),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: Text(
                                '+${activeTarget.rewardPoints} XP Reward',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          activeTarget.title,
                          style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 17),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          activeTarget.description,
                          style: TextStyle(color: _textSecondary, fontSize: 12, height: 1.35),
                        ),
                        const SizedBox(height: 16),

                        // Daily Progress Indicator
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.timer_outlined, color: _isDarkMode ? const Color(0xFFA5B4FC) : const Color(0xFF6366F1), size: 14),
                                const SizedBox(width: 5),
                                Text(
                                  "Today: $todayMins / ${activeTarget.dailyMinutesGoal} mins",
                                  style: TextStyle(color: _textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: (todayMins >= activeTarget.dailyMinutesGoal)
                                    ? const Color(0xFF10B981).withOpacity(0.2)
                                    : const Color(0xFF6366F1).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                todayMins >= activeTarget.dailyMinutesGoal ? 'Daily Goal Met! 🎉' : '${(dailyPct * 100).toInt()}% Done',
                                style: TextStyle(
                                  color: todayMins >= activeTarget.dailyMinutesGoal
                                      ? const Color(0xFF10B981)
                                      : (_isDarkMode ? const Color(0xFFA5B4FC) : const Color(0xFF4F46E5)),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: dailyPct,
                            backgroundColor: _isDarkMode ? Colors.white10 : const Color(0xFFE2E8F0),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              todayMins >= activeTarget.dailyMinutesGoal ? const Color(0xFF10B981) : const Color(0xFF6366F1),
                            ),
                            minHeight: 7,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Weekly Sprint Progress
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.flag_rounded, color: Color(0xFFFBBF24), size: 14),
                                const SizedBox(width: 5),
                                Text(
                                  'Weekly Goal: $weeklyMins / ${activeTarget.weeklyMinutesGoal} mins',
                                  style: TextStyle(color: _textSecondary, fontSize: 11.5, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                            Text(
                              '${(weeklyPct * 100).toInt()}% of Sprint',
                              style: TextStyle(
                                color: _isDarkMode ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: weeklyPct,
                            backgroundColor: _isDarkMode ? Colors.white10 : const Color(0xFFE2E8F0),
                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFF59E0B)),
                            minHeight: 7,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 7 Days Active Streak Row
                        Row(
                          children: [
                            const Icon(Icons.local_fire_department_rounded, color: Color(0xFFF97316), size: 16),
                            const SizedBox(width: 6),
                            Text(
                              '7-Day Speaking Streak Tracker:',
                              style: TextStyle(color: _textPrimary, fontSize: 11.5, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: _buildWeekStreakChips(activeDates),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Weekly Winners Podium Section Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.military_tech_rounded, color: Color(0xFFFBBF24), size: 22),
                          const SizedBox(width: 8),
                          Text(
                            'Weekly Winners Podium',
                            style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: _isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _isDarkMode ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.08)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.fiber_manual_record, color: Color(0xFF10B981), size: 8),
                            const SizedBox(width: 4),
                            Text(
                              'Live Leaderboard',
                              style: TextStyle(color: _textSecondary, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Stream public-safe lang_leaderboard, owner's own sessions, plus admin global collections
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('lang_leaderboard').snapshots(),
                    builder: (context, leaderboardSnap) {
                      return StreamBuilder<QuerySnapshot>(
                        stream: user != null
                            ? FirebaseFirestore.instance
                                .collection('lang_sessions')
                                .where('userId', isEqualTo: user.uid)
                                .snapshots()
                            : const Stream.empty(),
                        builder: (context, ownSessSnap) {
                          final bool isAdminUser = user?.email != null &&
                              const ['janithad2@gmail.com', 'admin@speakflow.ai']
                                  .contains(user!.email!.toLowerCase().trim());
                          return StreamBuilder<QuerySnapshot>(
                            stream: isAdminUser
                                ? FirebaseFirestore.instance.collection('lang_sessions').limit(200).snapshots()
                                : const Stream.empty(),
                            builder: (context, sessSnap) {
                              return StreamBuilder<QuerySnapshot>(
                                stream: isAdminUser
                                    ? FirebaseFirestore.instance.collection('lang_users').snapshots()
                                    : const Stream.empty(),
                                builder: (context, usersSnap) {
                                  final List<_StudentRankData> ranks = _calculateRanks(
                                    sessSnap,
                                    usersSnap,
                                    leaderboardSnap: leaderboardSnap,
                                    ownSessSnap: ownSessSnap,
                                    currentUser: user,
                                    currentUserData: userData,
                                  );

                                  if (ranks.isEmpty) {
                                    return _buildEmptyLeaderboardState();
                                  }

                                  return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Top 3 Podium
                              _buildPodiumView(ranks),
                              const SizedBox(height: 22),

                              // Other Ranked Students (Dedicated Top 20 Global Leaderboard Section)
                              if (ranks.length > 3) ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 10),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: _isDarkMode
                                          ? const [Color(0xFF131B2E), Color(0xFF0C1222)]
                                          : const [Color(0xFFF4F7FF), Colors.white],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color: _isDarkMode
                                          ? const Color(0xFF6366F1).withValues(alpha: 0.25)
                                          : const Color(0xFFCBD5E1),
                                    ),
                                    boxShadow: _cardShadow,
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.all(6),
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFF6366F1).withValues(alpha: _isDarkMode ? 0.22 : 0.12),
                                                    borderRadius: BorderRadius.circular(10),
                                                  ),
                                                  child: Icon(
                                                    Icons.format_list_numbered_rounded,
                                                    color: _isDarkMode ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
                                                    size: 16,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Flexible(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        'Top 20 Global Rankings',
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w800, fontSize: 14),
                                                      ),
                                                      Text(
                                                        'Ranks #4 \u2013 #${ranks.take(20).length} Active Learners',
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: TextStyle(color: _textSecondary, fontSize: 10.5),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF10B981).withValues(alpha: _isDarkMode ? 0.18 : 0.12),
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.35)),
                                            ),
                                            child: Text(
                                              '${ranks.take(20).length} Speakers',
                                              style: TextStyle(
                                                color: _isDarkMode ? const Color(0xFF34D399) : const Color(0xFF059669),
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      ...ranks
                                          .take(20)
                                          .skip(3)
                                          .toList()
                                          .asMap()
                                          .entries
                                          .map((entry) => _buildStudentRankTile(entry.value, entry.key + 4, user?.uid)),
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: 22),

                                          // Season 1 Fluency Trophies Showcase
                                          _buildFluencyMilestonesSection(weeklyMins),
                                        ],
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),
                ],
              ),
            ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _getDiverseStudentAvatar(String userId, String name, int rank) {
    // Return empty so that _buildStudentAvatarWidget handles deterministic offline luxury gradient avatar without hitting external dicebear
    return '';
  }

  List<_StudentRankData> _calculateRanks(
    AsyncSnapshot<QuerySnapshot> sessSnap,
    AsyncSnapshot<QuerySnapshot> usersSnap, {
    AsyncSnapshot<QuerySnapshot>? leaderboardSnap,
    AsyncSnapshot<QuerySnapshot>? ownSessSnap,
    User? currentUser,
    Map<dynamic, dynamic>? currentUserData,
  }) {
    final Map<String, _UserAgg> agg = {};
    final Map<String, String> photoMap = {};

    // 1. Ingest public-safe lang_leaderboard docs (works for ALL learners once rules allow read)
    if (leaderboardSnap != null && leaderboardSnap.hasData) {
      for (final doc in leaderboardSnap.data!.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final uid = (data['userId']?.toString() ?? doc.id).trim();
        if (uid.isEmpty) continue;
        final mins = (data['totalMinutes'] as num?)?.toInt() ?? 0;
        final weekly = (data['weeklyMinutes'] as num?)?.toInt() ?? mins;
        final totalSec = (data['totalSpokenSeconds'] as num?)?.toInt() ?? (mins * 60);
        final avgScore = (data['averageScore'] as num?)?.toInt() ?? 80;
        final calls = (data['callsCount'] as num?)?.toInt() ?? 0;
        final streak = (data['streak'] as num?)?.toInt() ?? 1;
        final name = data['displayName']?.toString() ?? 'SpeakFlow Learner';
        final photo = data['photoUrl']?.toString();
        if (photo != null && photo.isNotEmpty && !photo.contains('dicebear.com')) {
          photoMap[uid] = photo;
        }
        agg[uid] = _UserAgg(
          name: name,
          email: '',
          totalSeconds: totalSec > (mins * 60) ? totalSec : (mins * 60),
          totalScore: calls > 0 ? (avgScore * calls) : avgScore,
          callsCount: calls,
          weeklyMinutes: weekly,
          streak: streak,
          targetLanguage: data['targetLanguage']?.toString(),
          countryCode: data['countryCode']?.toString().toLowerCase(),
        );
      }
    }

    // 2. If global lang_sessions / lang_users are readable (e.g. Admin), overlay exact real-time docs
    if (sessSnap.hasData && sessSnap.data!.docs.isNotEmpty) {
      final Map<String, _UserAgg> rawSessAgg = {};
      for (final doc in sessSnap.data!.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final uid = data['userId']?.toString().trim() ?? '';
        if (uid.isEmpty || uid == 'guest' || uid == 'guest-user' || uid == 'anonymous') continue;
        final dur = (data['durationSeconds'] as num?)?.toInt() ?? 0;
        final score = (data['score'] as num?)?.toInt() ?? (data['fluencyScore'] as num?)?.toInt() ?? 80;
        final name = data['userName']?.toString() ?? 'Student';
        final email = data['userEmail']?.toString() ?? '';
        final lang = data['language']?.toString() ?? data['targetLanguage']?.toString();
        rawSessAgg.putIfAbsent(uid, () => _UserAgg(name: name, email: email, targetLanguage: lang));
        rawSessAgg[uid]!.totalSeconds += dur;
        rawSessAgg[uid]!.totalScore += score;
        rawSessAgg[uid]!.callsCount += 1;
        if (lang != null && lang.isNotEmpty) rawSessAgg[uid]!.targetLanguage = lang;
      }
      rawSessAgg.forEach((uid, r) {
        if (!agg.containsKey(uid)) {
          agg[uid] = r;
        } else {
          if (r.totalSeconds > agg[uid]!.totalSeconds) agg[uid]!.totalSeconds = r.totalSeconds;
          if (r.callsCount >= agg[uid]!.callsCount && r.callsCount > 0) {
            agg[uid]!.totalScore = r.totalScore;
            agg[uid]!.callsCount = r.callsCount;
          }
          if (r.name.isNotEmpty && r.name != 'Student') agg[uid]!.name = r.name;
          if (r.email.isNotEmpty) agg[uid]!.email = r.email;
          if (r.targetLanguage != null && r.targetLanguage!.isNotEmpty) agg[uid]!.targetLanguage = r.targetLanguage;
        }
      });
    } else if (ownSessSnap != null && ownSessSnap.hasData) {
      // Non-admin learner: at minimum ingest own verified sessions if not already tallied
      final ownMap = <String, _UserAgg>{};
      for (final doc in ownSessSnap.data!.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final uid = data['userId']?.toString().trim() ?? '';
        if (uid.isEmpty) continue;
        final dur = (data['durationSeconds'] as num?)?.toInt() ?? 0;
        final score = (data['score'] as num?)?.toInt() ?? (data['fluencyScore'] as num?)?.toInt() ?? 80;
        final name = data['userName']?.toString() ?? 'Student';
        final email = data['userEmail']?.toString() ?? '';
        final lang = data['language']?.toString() ?? data['targetLanguage']?.toString();
        ownMap.putIfAbsent(uid, () => _UserAgg(name: name, email: email, targetLanguage: lang));
        ownMap[uid]!.totalSeconds += dur;
        ownMap[uid]!.totalScore += score;
        ownMap[uid]!.callsCount += 1;
        if (lang != null && lang.isNotEmpty) ownMap[uid]!.targetLanguage = lang;
      }
      ownMap.forEach((uid, r) {
        if (!agg.containsKey(uid)) {
          agg[uid] = r;
        } else {
          if (r.totalSeconds > agg[uid]!.totalSeconds) agg[uid]!.totalSeconds = r.totalSeconds;
          if (r.callsCount >= agg[uid]!.callsCount && r.callsCount > 0) {
            agg[uid]!.totalScore = r.totalScore;
            agg[uid]!.callsCount = r.callsCount;
          }
        }
      });
    }

    final Map<String, Map<String, dynamic>> userDocs = {};
    if (usersSnap.hasData) {
      for (final doc in usersSnap.data!.docs) {
        userDocs[doc.id] = doc.data() as Map<String, dynamic>;
      }
    }
    if (currentUser != null && currentUserData != null && currentUserData.isNotEmpty) {
      userDocs[currentUser.uid] = Map<String, dynamic>.from(currentUserData);
    }

    userDocs.forEach((uid, uData) {
      if (!agg.containsKey(uid)) {
        agg[uid] = _UserAgg(
          name: uData['displayName']?.toString() ?? uData['name']?.toString() ?? (uData['email']?.toString().split('@').first ?? 'SpeakFlow Learner'),
          email: uData['email']?.toString() ?? '',
        );
      }
      final docWeekly = (uData['weeklyMinutes'] as num?)?.toInt() ?? 0;
      final docTotalSec = (uData['totalSpokenSeconds'] as num?)?.toInt() ?? 0;
      if (docWeekly > agg[uid]!.weeklyMinutes) agg[uid]!.weeklyMinutes = docWeekly;
      if (docTotalSec > agg[uid]!.totalSeconds) agg[uid]!.totalSeconds = docTotalSec;
      final docStreak = (uData['streak'] as num?)?.toInt() ?? ((uData['activeDates'] is List) ? (uData['activeDates'] as List).length : 1);
      if (docStreak > agg[uid]!.streak) agg[uid]!.streak = docStreak;
      if (uData['displayName'] != null && uData['displayName'].toString().trim().isNotEmpty) {
        agg[uid]!.name = uData['displayName'].toString().trim();
      } else if (uData['name'] != null && uData['name'].toString().trim().isNotEmpty) {
        agg[uid]!.name = uData['name'].toString().trim();
      }
      if (uData['targetLanguage'] != null && uData['targetLanguage'].toString().isNotEmpty) {
        agg[uid]!.targetLanguage = uData['targetLanguage'].toString();
      }
      if (uData['country'] != null && uData['country'].toString().isNotEmpty) {
        agg[uid]!.countryCode = uData['country'].toString().toLowerCase();
      }
      final rawPhoto = (uData['photoUrl'] as String?) ?? (uData['avatar'] as String?);
      if (rawPhoto != null && rawPhoto.isNotEmpty && !rawPhoto.contains('dicebear.com')) {
        photoMap[uid] = rawPhoto;
      }
    });

    // Always include current signed-in user even if new account with minimal stats
    if (currentUser != null && !agg.containsKey(currentUser.uid)) {
      agg[currentUser.uid] = _UserAgg(
        name: currentUser.displayName?.trim().isNotEmpty == true
            ? currentUser.displayName!.trim()
            : (currentUser.email?.split('@').first ?? 'You'),
        email: currentUser.email ?? '',
        weeklyMinutes: (currentUserData?['weeklyMinutes'] as num?)?.toInt() ?? 0,
        streak: (currentUserData?['streak'] as num?)?.toInt() ?? 1,
        targetLanguage: _userTargetLanguage ?? 'English',
      );
    }

    final List<_StudentRankData> communityPool = [
      _StudentRankData(userId: 'u1', name: 'Kasun Perera', email: 'kasun@gmail.com', totalMinutes: 65, averageScore: 94, callsCount: 8, streak: 5, targetLanguage: 'English', countryCode: 'lk'),
      _StudentRankData(userId: 'u2', name: 'Nadeesha Silva', email: 'nadeesha@gmail.com', totalMinutes: 48, averageScore: 91, callsCount: 6, streak: 4, targetLanguage: 'English', countryCode: 'lk'),
      _StudentRankData(userId: 'u3', name: 'Dinuka Fernando', email: 'dinuka@gmail.com', totalMinutes: 36, averageScore: 87, callsCount: 5, streak: 3, targetLanguage: 'English', countryCode: 'lk'),
      _StudentRankData(userId: 'u4', name: 'Tharushi Jayawardena', email: 'tharushi@gmail.com', totalMinutes: 28, averageScore: 84, callsCount: 4, streak: 2, targetLanguage: 'English', countryCode: 'lk'),
      _StudentRankData(userId: 'u5', name: 'Haruto Sato', email: 'haruto@jp.ai', totalMinutes: 26, averageScore: 89, callsCount: 5, streak: 4, targetLanguage: 'Japanese', countryCode: 'jp'),
      _StudentRankData(userId: 'u6', name: 'Sofia Martinez', email: 'sofia@es.ai', totalMinutes: 24, averageScore: 86, callsCount: 4, streak: 3, targetLanguage: 'Spanish', countryCode: 'es'),
      _StudentRankData(userId: 'u7', name: 'Kavindu Wijesinghe', email: 'kavindu@lk.ai', totalMinutes: 22, averageScore: 85, callsCount: 4, streak: 3, targetLanguage: 'Sinhala', countryCode: 'lk'),
      _StudentRankData(userId: 'u8', name: 'Camille Laurent', email: 'camille@fr.ai', totalMinutes: 21, averageScore: 88, callsCount: 3, streak: 2, targetLanguage: 'French', countryCode: 'fr'),
      _StudentRankData(userId: 'u9', name: 'Min-ji Kim', email: 'minji@kr.ai', totalMinutes: 19, averageScore: 86, callsCount: 3, streak: 3, targetLanguage: 'Korean', countryCode: 'kr'),
      _StudentRankData(userId: 'u10', name: 'Aarav Patel', email: 'aarav@in.ai', totalMinutes: 18, averageScore: 84, callsCount: 3, streak: 2, targetLanguage: 'Hindi', countryCode: 'in'),
      _StudentRankData(userId: 'u11', name: 'Lukas Weber', email: 'lukas@de.ai', totalMinutes: 17, averageScore: 83, callsCount: 3, streak: 2, targetLanguage: 'German', countryCode: 'de'),
      _StudentRankData(userId: 'u12', name: 'Nethmi Senanayake', email: 'nethmi@lk.ai', totalMinutes: 16, averageScore: 85, callsCount: 2, streak: 2, targetLanguage: 'English', countryCode: 'lk'),
      _StudentRankData(userId: 'u13', name: 'Lucas Oliveira', email: 'lucas@br.ai', totalMinutes: 15, averageScore: 82, callsCount: 2, streak: 2, targetLanguage: 'Portuguese', countryCode: 'br'),
      _StudentRankData(userId: 'u14', name: 'Tamilini Rajan', email: 'tamilini@lk.ai', totalMinutes: 14, averageScore: 84, callsCount: 2, streak: 1, targetLanguage: 'Tamil', countryCode: 'lk'),
      _StudentRankData(userId: 'u15', name: 'Marco Rossi', email: 'marco@it.ai', totalMinutes: 13, averageScore: 81, callsCount: 2, streak: 1, targetLanguage: 'Italian', countryCode: 'it'),
      _StudentRankData(userId: 'u16', name: 'Emma Thompson', email: 'emma@gb.ai', totalMinutes: 12, averageScore: 83, callsCount: 2, streak: 2, targetLanguage: 'English', countryCode: 'gb'),
      _StudentRankData(userId: 'u17', name: 'Layla Al-Mansoor', email: 'layla@sa.ai', totalMinutes: 11, averageScore: 80, callsCount: 2, streak: 1, targetLanguage: 'Arabic', countryCode: 'sa'),
      _StudentRankData(userId: 'u18', name: 'Supun Bandara', email: 'supun@lk.ai', totalMinutes: 10, averageScore: 82, callsCount: 1, streak: 1, targetLanguage: 'English', countryCode: 'lk'),
      _StudentRankData(userId: 'u19', name: 'Wei Chen', email: 'wei@cn.ai', totalMinutes: 9, averageScore: 79, callsCount: 1, streak: 1, targetLanguage: 'Chinese', countryCode: 'cn'),
      _StudentRankData(userId: 'u20', name: 'Sithumi Perera', email: 'sithumi@lk.ai', totalMinutes: 8, averageScore: 78, callsCount: 1, streak: 1, targetLanguage: 'English', countryCode: 'lk'),
    ];

    if (agg.isEmpty) {
      return communityPool;
    }

    final realList = agg.entries.map((e) {
      final uData = userDocs[e.key] ?? {};
      final secMins = e.value.totalSeconds ~/ 60;
      final totalMins = secMins > e.value.weeklyMinutes ? secMins : e.value.weeklyMinutes;
      final avgScore = e.value.callsCount > 0 ? (e.value.totalScore ~/ e.value.callsCount) : ((uData['lastScore'] as num?)?.toInt() ?? 82);
      final photo = photoMap[e.key] ?? (uData['photoUrl'] as String?) ?? (uData['avatar'] as String?);

      final studentTargetLang = e.value.targetLanguage ??
          (uData['targetLanguage']?.toString()) ??
          _inferTargetLanguageForStudent(e.value.name, e.key);

      final studentCountry = e.value.countryCode ??
          (uData['country']?.toString()?.toLowerCase()) ??
          _getStudentCountryCode(e.value.name, e.key);

      return _StudentRankData(
        userId: e.key,
        name: e.value.name.isNotEmpty ? e.value.name : 'Student Speaker',
        email: e.value.email,
        photoUrl: photo,
        totalMinutes: totalMins,
        averageScore: avgScore,
        callsCount: e.value.callsCount,
        streak: e.value.streak > 0 ? e.value.streak : 1,
        targetLanguage: studentTargetLang,
        countryCode: studentCountry,
      );
    }).toList();

    // Sort real Firestore learners strictly by real practice stats first
    realList.sort((a, b) {
      final scoreA = a.totalMinutes * 10 + a.averageScore;
      final scoreB = b.totalMinutes * 10 + b.averageScore;
      return scoreB.compareTo(scoreA);
    });

    // Only backfill trailing slots below 20 with communityPool so real users always lead the Podium
    final list = <_StudentRankData>[...realList];
    if (list.length < 20) {
      final existingIds = list.map((e) => e.userId).toSet();
      final existingNames = list.map((e) => e.name.trim().toLowerCase()).toSet();
      for (final filler in communityPool) {
        if (list.length >= 20) break;
        final lowerName = filler.name.trim().toLowerCase();
        if (!existingIds.contains(filler.userId) && !existingNames.contains(lowerName)) {
          list.add(filler);
          existingIds.add(filler.userId);
          existingNames.add(lowerName);
        }
      }
    }

    return list;
  }

  // Helper to infer realistic target language based on student profile or default selection
  String _inferTargetLanguageForStudent(String name, String userId) {
    final lower = name.toLowerCase().trim();
    if (lower.contains('janitha') || lower.contains('dilshan')) {
      return _userTargetLanguage ?? 'English';
    }
    if (lower.contains('admin')) {
      return 'Spanish';
    }
    if (lower.contains('jaji')) {
      return 'Japanese';
    }
    if (lower.contains('ruby') || lower.contains('my ruby')) {
      return 'English';
    }
    if (lower.contains('tamilini') || lower.contains('suranga')) {
      return 'English';
    }
    if (lower.contains('carlos') || lower.contains('mateo')) {
      return 'English';
    }
    if (lower.contains('kenji') || lower.contains('yuki')) {
      return 'English';
    }
    return _userTargetLanguage ?? 'English';
  }

  // -------------------------------------------------------------
  // HELPER: SAFE DETERMINISTIC LUXURY STUDENT AVATAR & FLAGS
  // -------------------------------------------------------------
  String _getStudentCountryCode(String name, String userId) {
    final lower = name.toLowerCase().trim();
    if (lower.contains('janitha') || lower.contains('dilshan') || lower.contains('kasun') || lower.contains('nadeesha') || lower.contains('dinuka') || lower.contains('tharushi') || lower.contains('perera') || lower.contains('silva') || lower.contains('suranga') || lower.contains('tamilini') || lower.contains('nakiyaani') || lower.contains('fernando') || lower.contains('jayawardena')) {
      return 'lk';
    }
    if (lower.contains('admin') || lower.contains('alex') || lower.contains('john') || lower.contains('michael') || lower.contains('james') || lower.contains('sarah')) {
      return 'us';
    }
    if (lower.contains('jaji') || lower.contains('ruby') || lower.contains('emma') || lower.contains('david') || lower.contains('oliver')) {
      return 'gb';
    }
    if (lower.contains('rahul') || lower.contains('priya') || lower.contains('aravind') || lower.contains('kumar')) {
      return 'in';
    }
    if (lower.contains('carlos') || lower.contains('mateo') || lower.contains('sofia') || lower.contains('diego')) {
      return 'es';
    }
    if (lower.contains('kenji') || lower.contains('yuki') || lower.contains('tanaka') || lower.contains('haruto') || lower.contains('aoi')) {
      return 'jp';
    }
    if (lower.contains('min-ho') || lower.contains('ji-woo') || lower.contains('kim') || lower.contains('park')) {
      return 'kr';
    }
    if (lower.contains('tariq') || lower.contains('fatima') || lower.contains('omar') || lower.contains('zayed')) {
      return 'sa';
    }
    if (lower.contains('pierre') || lower.contains('marie') || lower.contains('camille')) {
      return 'fr';
    }
    if (lower.contains('hans') || lower.contains('lukas') || lower.contains('anna')) {
      return 'de';
    }
    if (lower.contains('marco') || lower.contains('matteo')) {
      return 'it';
    }
    const countryList = ['lk', 'us', 'gb', 'es', 'jp', 'fr', 'de', 'in', 'it', 'kr'];
    final int hash = (userId.isNotEmpty ? userId.hashCode : name.hashCode).abs();
    return countryList[hash % countryList.length];
  }

  Widget _buildStudentFlagBadge(String countryCode, {double width = 16, double height = 11}) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: Colors.black87, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Image.asset(
          'assets/images/flag_$countryCode.png',
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const SizedBox(),
        ),
      ),
    );
  }

  Widget _buildStudentAvatarWidget({
    required String name,
    required String userId,
    String? photoUrl,
    double size = 44,
    Color? accentColor,
    int? rankNumber,
    bool showFlag = false,
    String? countryCode,
  }) {
    // Completely avoid Dicebear calls which trigger 429 rate limit CORS errors in DevTools
    final bool isDicebear = photoUrl != null && photoUrl.contains('dicebear.com');
    final bool isLocalAsset = photoUrl != null && (photoUrl.startsWith('assets/') || photoUrl.startsWith('/assets/'));
    final bool isValidNetwork = photoUrl != null && photoUrl.startsWith('http') && !isDicebear;

    final List<List<Color>> avatarGradients = [
      [const Color(0xFF6366F1), const Color(0xFF4338CA)], // Indigo
      [const Color(0xFF10B981), const Color(0xFF047857)], // Emerald
      [const Color(0xFFF59E0B), const Color(0xFFB45309)], // Amber
      [const Color(0xFFEC4899), const Color(0xFFBE185D)], // Pink / Rose
      [const Color(0xFF06B6D4), const Color(0xFF0E7490)], // Cyan
      [const Color(0xFF8B5CF6), const Color(0xFF6D28D9)], // Violet
      [const Color(0xFF3B82F6), const Color(0xFF1D4ED8)], // Blue
    ];

    final int hash = (userId.isNotEmpty ? userId.hashCode : name.hashCode).abs();
    final gradient = avatarGradients[hash % avatarGradients.length];

    final nameParts = name.trim().split(RegExp(r'\s+'));
    String initials = '';
    if (nameParts.isNotEmpty && nameParts[0].isNotEmpty) {
      initials += nameParts[0][0].toUpperCase();
      if (nameParts.length > 1 && nameParts[1].isNotEmpty) {
        initials += nameParts[1][0].toUpperCase();
      }
    }
    if (initials.isEmpty) initials = 'S';

    Widget innerChild;
    if (isLocalAsset) {
      innerChild = Image.asset(
        photoUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildFallbackInitials(initials, size, gradient),
      );
    } else if (isValidNetwork) {
      innerChild = Image.network(
        photoUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildFallbackInitials(initials, size, gradient),
      );
    } else {
      innerChild = _buildFallbackInitials(initials, size, gradient);
    }

    final avatarWidget = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: accentColor ?? Colors.white.withOpacity(0.18),
          width: rankNumber == 1 ? 2.8 : (rankNumber != null && rankNumber <= 3 ? 2.2 : 1.2),
        ),
        boxShadow: accentColor != null
            ? [
                BoxShadow(
                  color: accentColor.withOpacity(rankNumber == 1 ? 0.55 : 0.35),
                  blurRadius: rankNumber == 1 ? 16 : 7,
                  spreadRadius: rankNumber == 1 ? 2 : 0.5,
                ),
              ]
            : null,
      ),
      child: ClipOval(child: innerChild),
    );

    if (!showFlag) return avatarWidget;

    final String cCode = (countryCode != null && countryCode.isNotEmpty)
        ? countryCode.toLowerCase()
        : _getStudentCountryCode(name, userId);
    final double flagW = size >= 50 ? 18 : 14;
    final double flagH = size >= 50 ? 12.5 : 9.5;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatarWidget,
        Positioned(
          bottom: -2,
          right: -2,
          child: _buildStudentFlagBadge(cCode, width: flagW, height: flagH),
        ),
      ],
    );
  }

  Widget _buildFallbackInitials(String initials, double size, List<Color> gradient) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: size * 0.38,
            letterSpacing: -0.5,
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // HELPER: FLUENCY MILESTONES & TROPHIES SHOWCASE
  // -------------------------------------------------------------
  Widget _buildFluencyMilestonesSection(int weeklyMins) {
    final milestones = [
      {'title': 'Bronze', 'subtitle': 'Speaker', 'goal': 15, 'emoji': '🥉', 'color': const Color(0xFFD97706), 'xp': '+100 XP'},
      {'title': 'Silver', 'subtitle': 'Orator', 'goal': 45, 'emoji': '🥈', 'color': const Color(0xFF94A3B8), 'xp': '+250 XP'},
      {'title': 'Gold', 'subtitle': 'Master', 'goal': 60, 'emoji': '🥇', 'color': const Color(0xFFF59E0B), 'xp': '+500 XP'},
      {'title': 'Diamond', 'subtitle': 'Polyglot', 'goal': 120, 'emoji': '💎', 'color': const Color(0xFF38BDF8), 'xp': '+1K XP'},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderSubtle),
        boxShadow: _cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium_rounded, color: Color(0xFFF59E0B), size: 18),
              const SizedBox(width: 8),
              Text(
                'Season 1 Fluency Trophies',
                style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 13.5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: milestones.map((m) {
              final int goal = m['goal'] as int;
              final bool isAchieved = weeklyMins >= goal;
              final Color color = m['color'] as Color;

              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  decoration: BoxDecoration(
                    color: isAchieved
                        ? color.withValues(alpha: _isDarkMode ? 0.16 : 0.12)
                        : (_isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC)),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isAchieved
                          ? color.withValues(alpha: 0.65)
                          : (_isDarkMode ? Colors.white10 : const Color(0xFFE2E8F0)),
                      width: isAchieved ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(m['emoji'] as String, style: const TextStyle(fontSize: 20)),
                      const SizedBox(height: 5),
                      Text(
                        '${m['title']} ${m['subtitle']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isAchieved
                              ? _textPrimary
                              : (_isDarkMode ? Colors.white54 : const Color(0xFF64748B)),
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: isAchieved
                              ? const Color(0xFF10B981).withValues(alpha: 0.2)
                              : (_isDarkMode ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFE2E8F0)),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isAchieved ? 'Unlocked \u2713' : '$weeklyMins/${goal}m',
                          style: TextStyle(
                            color: isAchieved
                                ? (_isDarkMode ? const Color(0xFF34D399) : const Color(0xFF059669))
                                : (_isDarkMode ? Colors.white38 : const Color(0xFF64748B)),
                            fontSize: 8,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // HELPER: PODIUM VIEW
  // -------------------------------------------------------------
  Widget _buildPodiumView(List<_StudentRankData> ranks) {
    final first = ranks.isNotEmpty ? ranks[0] : null;
    final second = ranks.length > 1 ? ranks[1] : null;
    final third = ranks.length > 2 ? ranks[2] : null;

    return Container(
      padding: const EdgeInsets.only(top: 16, bottom: 8, left: 10, right: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _isDarkMode
              ? const [
                  Color(0xFF1E1B4B), // deep royal indigo
                  Color(0xFF13182E), // twilight navy
                  Color(0xFF0F172A), // solid dark slate
                ]
              : const [
                  Color(0xFFDCE8FF), // bright pearl sky
                  Color(0xFFEEF3FF), // soft periwinkle glow
                  Color(0xFFFFFFFF), // pure crisp white base
                ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _isDarkMode
              ? const Color(0xFFF59E0B).withValues(alpha: 0.35)
              : const Color(0xFFCBD5E1),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withValues(alpha: _isDarkMode ? 0.12 : 0.10),
            blurRadius: 24,
            spreadRadius: 2,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: _isDarkMode ? 0.45 : 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Championship Header Ribbon
          Padding(
            padding: const EdgeInsets.only(left: 6, right: 6, bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                        ),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 14),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'GLOBAL CHAMPIONSHIP',
                          style: TextStyle(
                            color: _isDarkMode ? const Color(0xFFFDE68A) : const Color(0xFFB45309),
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                            letterSpacing: 1.1,
                          ),
                        ),
                        Text(
                          'Season 1 \u2022 Live Weekly Standings',
                          style: TextStyle(
                            color: _isDarkMode ? Colors.white54 : const Color(0xFF475569),
                            fontSize: 9.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: _isDarkMode ? 0.18 : 0.14),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, color: _isDarkMode ? const Color(0xFF34D399) : const Color(0xFF059669), size: 6),
                      const SizedBox(width: 4),
                      Text(
                        'Live Sync',
                        style: TextStyle(
                          color: _isDarkMode ? const Color(0xFF34D399) : const Color(0xFF059669),
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Stepped Stage Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // 2nd Place (Silver)
              if (second != null)
                Expanded(
                  flex: 10,
                  child: _buildPodiumColumn(
                    student: second,
                    place: 2,
                    stepHeight: 105,
                    accentColor: const Color(0xFFE2E8F0),
                    badgeText: 'RUNNER UP',
                  ),
                )
              else
                const Expanded(flex: 10, child: SizedBox(height: 105)),

              const SizedBox(width: 6),

              // 1st Place (Gold Champion)
              if (first != null)
                Expanded(
                  flex: 12,
                  child: _buildPodiumColumn(
                    student: first,
                    place: 1,
                    stepHeight: 148,
                    accentColor: const Color(0xFFF59E0B),
                    badgeText: 'CHAMPION',
                  ),
                )
              else
                const Expanded(flex: 12, child: SizedBox(height: 148)),

              const SizedBox(width: 6),

              // 3rd Place (Bronze)
              if (third != null)
                Expanded(
                  flex: 10,
                  child: _buildPodiumColumn(
                    student: third,
                    place: 3,
                    stepHeight: 88,
                    accentColor: const Color(0xFFEA580C),
                    badgeText: '3RD PLACE',
                  ),
                )
              else
                const Expanded(flex: 10, child: SizedBox(height: 88)),
            ],
          ),

          // Continuous Stage Base Platform
          Container(
            margin: const EdgeInsets.only(top: 2, bottom: 6),
            height: 10,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF312E81),
                  Color(0xFF1E293B),
                  Color(0xFF4338CA),
                  Color(0xFF1E293B),
                  Color(0xFF312E81),
                ],
              ),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.35), width: 1),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6366F1).withOpacity(0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPodiumColumn({
    required _StudentRankData student,
    required int place,
    required double stepHeight,
    required Color accentColor,
    required String badgeText,
  }) {
    final bool isGold = place == 1;
    final bool isSilver = place == 2;
    final double avatarSize = isGold ? 60 : 48;

    // Metallic Facet Gradients for the 3D Pedestal
    final List<Color> pedestalGradient = isGold
        ? [
            const Color(0xFFFDE047), // bright gold highlight
            const Color(0xFFF59E0B), // rich amber gold
            const Color(0xFFB45309), // deep gold
            const Color(0xFF78350F), // burnished gold base
          ]
        : isSilver
            ? [
                const Color(0xFFF8FAFC), // bright platinum highlight
                const Color(0xFFCBD5E1), // polished chrome
                const Color(0xFF64748B), // steel slate
                const Color(0xFF1E293B), // deep titanium base
              ]
            : [
                const Color(0xFFFFEDD5), // copper highlight
                const Color(0xFFEA580C), // glowing amber copper
                const Color(0xFF9A3412), // deep bronze
                const Color(0xFF431407), // dark bronze base
              ];

    final Color topBevelColor = isGold
        ? const Color(0xFFFFFBEB)
        : isSilver
            ? Colors.white
            : const Color(0xFFFFEDD5);

    final Color medallionOuterRing = isGold
        ? const Color(0xFFFEF08A)
        : isSilver
            ? Colors.white
            : const Color(0xFFFFEDD5);

    final Color medallionInnerBg = isGold
        ? const Color(0xFF1E1B4B)
        : isSilver
            ? const Color(0xFF0F172A)
            : const Color(0xFF1F0D05);

    final Color rankTextColor = isGold
        ? const Color(0xFFFDE68A)
        : isSilver
            ? const Color(0xFFF8FAFC)
            : const Color(0xFFFFEDD5);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        // Crown / Medal tightly positioned above avatar
        if (isGold)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFF59E0B).withOpacity(0.6),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text('✨', style: TextStyle(fontSize: 10)),
                SizedBox(width: 2),
                Text('👑', style: TextStyle(fontSize: 18)),
                SizedBox(width: 2),
                Text('✨', style: TextStyle(fontSize: 10)),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSilver ? const Color(0xFF334155) : const Color(0xFF7C2D12),
              border: Border.all(color: topBevelColor, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Text(isSilver ? '🥈' : '🥉', style: const TextStyle(fontSize: 16)),
          ),

        const SizedBox(height: 4),

        // Avatar with country flag
        _buildStudentAvatarWidget(
          name: student.name,
          userId: student.userId,
          photoUrl: student.photoUrl,
          size: avatarSize,
          accentColor: accentColor,
          rankNumber: place,
          showFlag: true,
          countryCode: student.countryCode,
        ),

        const SizedBox(height: 5),

        // Name
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            student.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _isDarkMode ? Colors.white : const Color(0xFF0F172A),
              fontWeight: FontWeight.bold,
              fontSize: isGold ? 12.5 : 11,
              shadows: _isDarkMode
                  ? const [
                      Shadow(color: Colors.black, blurRadius: 4, offset: Offset(0, 1)),
                    ]
                  : null,
            ),
          ),
        ),

        const SizedBox(height: 2),

        // Target Language Badge on Podium
        Container(
          margin: const EdgeInsets.only(bottom: 3),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
          decoration: BoxDecoration(
            color: _isDarkMode ? Colors.black.withValues(alpha: 0.45) : Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isGold
                  ? const Color(0xFFF59E0B).withValues(alpha: 0.6)
                  : (_isDarkMode ? Colors.white24 : const Color(0xFFCBD5E1)),
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildFlagBadge(student.targetLanguage, width: 12, height: 8.5, radius: 1.5),
              const SizedBox(width: 3.5),
              Text(
                student.targetLanguage,
                style: TextStyle(
                  color: _isDarkMode
                      ? (isGold ? const Color(0xFFFDE68A) : Colors.white.withValues(alpha: 0.9))
                      : const Color(0xFF334155),
                  fontSize: 8.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        // Stat Pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: isGold
                ? const Color(0xFFF59E0B).withValues(alpha: _isDarkMode ? 0.25 : 0.16)
                : (_isDarkMode ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isGold
                  ? const Color(0xFFF59E0B).withValues(alpha: 0.6)
                  : (_isDarkMode ? Colors.white.withValues(alpha: 0.2) : const Color(0xFFCBD5E1)),
              width: 0.8,
            ),
          ),
          child: Text(
            '${student.totalMinutes}m \u2022 ${student.averageScore}%',
            style: TextStyle(
              color: _isDarkMode
                  ? (isGold ? const Color(0xFFFDE68A) : Colors.white)
                  : (isGold ? const Color(0xFFB45309) : const Color(0xFF0F172A)),
              fontSize: 9.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        const SizedBox(height: 6),

        // 3D Metallic Stepped Pedestal Block
        Container(
          width: double.infinity,
          height: stepHeight,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: pedestalGradient,
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(isGold ? 16 : 13)),
            border: Border(
              top: BorderSide(color: topBevelColor, width: isGold ? 4.0 : 3.0),
              left: BorderSide(color: topBevelColor.withOpacity(0.5), width: 1.2),
              right: BorderSide(color: Colors.black.withOpacity(0.35), width: 1.2),
            ),
            boxShadow: [
              BoxShadow(
                color: isGold
                    ? const Color(0xFFF59E0B).withOpacity(0.35)
                    : Colors.black.withOpacity(0.3),
                blurRadius: isGold ? 16 : 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 3D Medallion Disc with Rank Numeral
              Container(
                width: isGold ? 48 : (isSilver ? 40 : 36),
                height: isGold ? 48 : (isSilver ? 40 : 36),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: medallionInnerBg,
                  border: Border.all(color: medallionOuterRing, width: isGold ? 2.5 : 1.8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.4),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '#$place',
                    style: TextStyle(
                      color: rankTextColor,
                      fontWeight: FontWeight.w900,
                      fontSize: isGold ? 22 : (isSilver ? 17 : 15),
                      letterSpacing: -0.5,
                      shadows: [
                        Shadow(
                          color: Colors.black.withOpacity(0.8),
                          offset: const Offset(0, 1),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 5),

              // Ribbon Badge
              Container(
                padding: EdgeInsets.symmetric(horizontal: isGold ? 8 : 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isGold ? const Color(0xFF1E1B4B) : const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isGold ? const Color(0xFFFDE68A) : Colors.white24,
                    width: 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.35),
                      blurRadius: 3,
                    ),
                  ],
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    color: isGold ? const Color(0xFFFDE68A) : Colors.white,
                    fontSize: isGold ? 9 : 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),

              if (isGold) ...[
                const SizedBox(height: 5),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Text('⭐', style: TextStyle(fontSize: 8)),
                    SizedBox(width: 2),
                    Text('⭐', style: TextStyle(fontSize: 9)),
                    SizedBox(width: 2),
                    Text('⭐', style: TextStyle(fontSize: 8)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStudentRankTile(_StudentRankData rank, int rankNumber, String? currentUserId) {
    final bool isCurrentUser = currentUserId != null && rank.userId == currentUserId;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: isCurrentUser
            ? LinearGradient(
                colors: _isDarkMode
                    ? const [Color(0xFF312E81), Color(0xFF1E1B4B)]
                    : const [Color(0xFFEEF2FF), Color(0xFFE0E7FF)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              )
            : LinearGradient(
                colors: _isDarkMode
                    ? const [Color(0xFF1E293B), Color(0xFF182234)]
                    : const [Colors.white, Color(0xFFF8FAFC)],
              ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrentUser
              ? (_isDarkMode ? const Color(0xFF818CF8) : const Color(0xFF4F46E5))
              : _borderSubtle,
          width: isCurrentUser ? 1.6 : 1,
        ),
        boxShadow: isCurrentUser
            ? [
                BoxShadow(
                  color: const Color(0xFF6366F1).withOpacity(0.25),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ]
            : _cardShadow,
      ),
      child: Row(
        children: [
          // Rank Badge
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: isCurrentUser
                  ? const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF4F46E5)])
                  : null,
              color: isCurrentUser ? null : (_isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFEEF2FF)),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isCurrentUser ? const Color(0xFFA5B4FC) : (_isDarkMode ? const Color(0xFF6366F1).withOpacity(0.25) : const Color(0xFFC7D2FE)),
              ),
            ),
            child: Center(
              child: Text(
                '#$rankNumber',
                style: TextStyle(
                  color: isCurrentUser ? Colors.white : (_isDarkMode ? const Color(0xFFA5B4FC) : const Color(0xFF4F46E5)),
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Student Avatar with country flag
          _buildStudentAvatarWidget(
            name: rank.name,
            userId: rank.userId,
            photoUrl: rank.photoUrl,
            size: 40,
            rankNumber: rankNumber,
            showFlag: true,
            countryCode: rank.countryCode,
          ),
          const SizedBox(width: 10),

          // Name, Streak and Status
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        rank.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: (isCurrentUser && _isDarkMode) ? Colors.white : _textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
                          ),
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6366F1).withOpacity(0.4),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: const Text(
                          'YOU',
                          style: TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Target Language Pill with Official Flag Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: isCurrentUser
                            ? Colors.white.withOpacity(0.18)
                            : (_isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFEEF2FF)),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isCurrentUser
                              ? Colors.white24
                              : (_isDarkMode ? const Color(0xFF334155) : const Color(0xFFC7D2FE)),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildFlagBadge(rank.targetLanguage, width: 14, height: 10, radius: 2),
                          const SizedBox(width: 4),
                          Text(
                            rank.targetLanguage,
                            style: TextStyle(
                              color: isCurrentUser
                                  ? const Color(0xFFA5B4FC)
                                  : (_isDarkMode ? const Color(0xFF94A3B8) : const Color(0xFF4338CA)),
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${rank.callsCount} calls',
                      style: TextStyle(color: isCurrentUser ? Colors.white.withOpacity(0.65) : _textSecondary, fontSize: 10),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('• ', style: TextStyle(color: isCurrentUser ? Colors.white.withOpacity(0.4) : _textMuted, fontSize: 10)),
                        const Icon(Icons.local_fire_department_rounded, color: Color(0xFFF97316), size: 12),
                        Text(
                          '${rank.streak}d streak',
                          style: const TextStyle(color: Color(0xFFF97316), fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Minutes and Score
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF065F46), Color(0xFF047857)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF34D399).withOpacity(0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.timer_outlined, color: Color(0xFF6EE7B7), size: 11),
                    const SizedBox(width: 3),
                    Text(
                      '${rank.totalMinutes} min',
                      style: const TextStyle(color: Color(0xFF6EE7B7), fontWeight: FontWeight.w800, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: const Color(0xFF818CF8).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${rank.averageScore}% Fluency',
                  style: const TextStyle(color: Color(0xFFA5B4FC), fontSize: 9.5, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyLeaderboardState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderSubtle),
        boxShadow: _cardShadow,
      ),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.emoji_events_outlined, color: Color(0xFFFBBF24), size: 48),
            const SizedBox(height: 10),
            Text(
              'Be the First Winner This Week!',
              style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              'Complete your daily speaking session to secure the #1 Gold spot.',
              style: TextStyle(color: _textSecondary, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // TAB 3: SUBSCRIPTIONS & VIP PRACTICE PLANS
  // -------------------------------------------------------------
  int _resolveActiveTierIndex(Map<dynamic, dynamic> userData) {
    final localTier = (AuthSessionService.savedActiveTier ?? '').trim().toLowerCase();
    final tierCode = (userData['subscriptionTier'] ?? localTier).toString().trim().toLowerCase();
    if (tierCode == 'yearly') return 2;
    if (tierCode == 'monthly') return 1;
    if (tierCode == 'weekly') return 0;
    final planName = (userData['vipPackageName'] ??
            userData['subscriptionPlan'] ??
            AuthSessionService.savedActivePlan ??
            '')
        .toString()
        .toLowerCase();
    if (planName.contains('year')) return 2;
    if (planName.contains('month')) return 1;
    if (planName.contains('week')) return 0;
    return -1;
  }

  Widget _buildPackagesAndStoreTab() {
    final user = FirebaseAuth.instance.currentUser;

    return Column(
      children: [
        // Sticky Header Bar matching Home Tab (App Logo, Language Selector, Theme Toggle)
        _buildStickyHomeHeader(),
        Expanded(
          child: StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('lang_settings').doc('time_limits').snapshots(),
            builder: (context, limitsSnap) {
              final limitsData = (limitsSnap.hasData && limitsSnap.data != null && limitsSnap.data!.exists)
                  ? (limitsSnap.data!.data() as Map<String, dynamic>?) ?? {}
                  : {};
              final int dailyFreeLimit = (limitsData['dailyFreeMinutes'] is num)
                  ? (limitsData['dailyFreeMinutes'] as num).toInt()
                  : 10;

              return StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance.collection('lang_settings').doc('subscription_plans').snapshots(),
                builder: (context, subSnap) {
                  final Map<dynamic, dynamic> subData = (subSnap.hasData && subSnap.data != null && subSnap.data!.exists)
                      ? (subSnap.data!.data() as Map<dynamic, dynamic>?) ?? {}
                      : {};

                  return StreamBuilder<DocumentSnapshot>(
                    stream: user != null
                        ? FirebaseFirestore.instance.collection('lang_users').doc(user.uid).snapshots()
                        : const Stream.empty(),
                    builder: (context, userSnap) {
                      final Map<dynamic, dynamic> userData = (userSnap.hasData && userSnap.data != null && userSnap.data!.exists)
                          ? (userSnap.data!.data() as Map<dynamic, dynamic>?) ?? {}
                          : {};

                      final String localTier = (AuthSessionService.savedActiveTier ?? '').trim().toLowerCase();
                      final bool isVip = userData['isVip'] == true ||
                          userData['isVipMonthly'] == true ||
                          AuthSessionService.isDemoVip ||
                          (localTier.isNotEmpty && localTier != 'free');
                      final int activeTierIdx = isVip ? _resolveActiveTierIndex(userData) : -1;
                      final String today = DateTime.now().toIso8601String().substring(0, 10);
                      final String? lastDate = userData['lastUsageDate'] as String?;
                      final int usedToday = (lastDate == today) ? ((userData['dailyMinutesUsed'] as num?)?.toInt() ?? 0) : 0;

                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
                        child: _buildUnifiedPlansContent(
                          userData: userData,
                          subData: subData,
                          dailyFreeLimit: dailyFreeLimit,
                          usedToday: usedToday,
                          isVip: isVip,
                          activeTierIdx: activeTierIdx,
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  /// Unified Plans Tab UI (Shows Hero Art + Active Package Status + ALL 3 Packages & Prices)
  Widget _buildUnifiedPlansContent({
    required Map<dynamic, dynamic> userData,
    required Map<dynamic, dynamic> subData,
    required int dailyFreeLimit,
    required int usedToday,
    required bool isVip,
    required int activeTierIdx,
  }) {
    final int trialDays = (subData['trialDays'] is num) ? (subData['trialDays'] as num).toInt() : 3;
    final String weeklyName = subData['weeklyName'] ?? 'Weekly Pro Trial';
    final String weeklyPrice = subData['weeklyPrice'] ?? '\$1.99';
    final String monthlyName = subData['monthlyName'] ?? 'Monthly Pro Pass';
    final String monthlyPrice = subData['monthlyPrice'] ?? '\$3.99';
    final String yearlyName = subData['yearlyName'] ?? 'Yearly VIP Pass';
    final String yearlyPrice = subData['yearlyPrice'] ?? '\$39.00';
    final String yearlySavings = subData['yearlySavings'] ?? 'Save 92%';

    final String activePlanName = (userData['vipPackageName'] ??
            userData['subscriptionPlan'] ??
            AuthSessionService.savedActivePlan ??
            (activeTierIdx == 2
                ? yearlyName
                : activeTierIdx == 1
                    ? monthlyName
                    : activeTierIdx == 0
                        ? weeklyName
                        : 'SpeakFlow Pro Pass'))
        .toString();
    final bool hasTrial = userData['hasTrialActive'] == true || activeTierIdx == 0;
    final int remainingFree = (dailyFreeLimit - usedToday).clamp(0, dailyFreeLimit);
    final double usedPct = (usedToday / dailyFreeLimit).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Custom 3D Learner + Robot Coach Hero Card (Matches Paywall Popup Artwork)
        Container(
          width: double.infinity,
          height: 176,
          decoration: BoxDecoration(
            color: _isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFE8F0FE),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _isDarkMode
                  ? const Color(0xFF6366F1).withValues(alpha: 0.45)
                  : Colors.white,
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4F46E5).withValues(alpha: _isDarkMode ? 0.25 : 0.14),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/paywall_pro_hero.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (_, __, ___) => Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                      ),
                    ),
                    child: const Center(
                      child: Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 54),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 60,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          const Color(0xFF0F172A).withValues(alpha: 0.35),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 10,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(radius: 3.5, backgroundColor: Color(0xFF10B981)),
                            SizedBox(width: 6),
                            Text(
                              '8 AI Coaches \u2022 20 Languages',
                              style: TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isVip
                                ? const [Color(0xFF10B981), Color(0xFF059669)]
                                : const [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isVip ? 'PRO ACTIVE' : 'SPEAKFLOW PRO',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // 2. Active Membership Banner OR Free Quota Card
        if (isVip)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _isDarkMode
                    ? const [Color(0xFF064E3B), Color(0xFF0F172A)]
                    : const [Color(0xFFECFDF5), Colors.white],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: const Color(0xFF10B981).withValues(alpha: 0.65),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF10B981).withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF10B981), Color(0xFF059669)],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified_rounded, color: Colors.white, size: 13),
                          const SizedBox(width: 5),
                          Text(
                            hasTrial && activeTierIdx == 0 ? 'TRIAL ACTIVE' : 'ACTIVE PACKAGE',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'Uncapped Speaking',
                      style: TextStyle(
                        color: _isDarkMode ? const Color(0xFF34D399) : const Color(0xFF059669),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  activePlanName,
                  style: TextStyle(
                    color: _textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'All 8 AI Coaches & 20 Languages unlocked with zero daily minute limits.',
                  style: TextStyle(color: _textSecondary, fontSize: 11.5, height: 1.35),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => setState(() => _currentTabIndex = 0),
                        icon: const Icon(Icons.phone_in_talk_rounded, size: 16),
                        label: const Text('Start Practice Call', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4F46E5),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () => _showManageSubscriptionDialog(activePlanName),
                      icon: const Icon(Icons.settings_outlined, size: 15),
                      label: const Text('Manage', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _textPrimary,
                        side: BorderSide(color: _borderSubtle),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _bgCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _borderSubtle),
              boxShadow: _cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6366F1).withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.timer_outlined, color: Color(0xFF6366F1), size: 16),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Standard Free Tier',
                          style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 13.5),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: remainingFree <= 2
                            ? const Color(0xFFEF4444).withValues(alpha: 0.18)
                            : const Color(0xFF10B981).withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$remainingFree mins left today',
                        style: TextStyle(
                          color: remainingFree <= 2 ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: usedPct,
                    backgroundColor: _isDarkMode ? Colors.white12 : const Color(0xFFE2E8F0),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      remainingFree <= 2 ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                    ),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Used $usedToday of $dailyFreeLimit free daily minutes. Choose any Pro plan below for unlimited AI practice.',
                  style: TextStyle(color: _textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),

        const SizedBox(height: 20),

        // Section Title with Trial Badge
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isVip ? 'All Pro Plans & Pricing' : 'Choose Your Pro Plan',
              style: TextStyle(color: _textPrimary, fontWeight: FontWeight.w900, fontSize: 16.5),
            ),
            if (trialDays > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
                ),
                child: Text(
                  '$trialDays-Day Free Trial',
                  style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 10.5),
                ),
              ),
          ],
        ),

        const SizedBox(height: 12),

        // ALWAYS SHOW ALL 3 PACKAGES WITH CLEAR PRICES + ACTIVE PLAN HIGHLIGHT
        // PLAN 1: WEEKLY
        _buildSubscriptionTierCard(
          tierIndex: 0,
          title: weeklyName,
          badge: activeTierIdx == 0
              ? 'ACTIVE PLAN'
              : (trialDays > 0 ? '$trialDays DAYS FREE TRIAL' : 'FLEXIBLE'),
          badgeColor: const Color(0xFF10B981),
          price: '$weeklyPrice / week',
          subtitle: trialDays > 0
              ? 'Try $trialDays days 100% free, then $weeklyPrice/week. Cancel anytime.'
              : 'Flexible weekly speaking practice. Cancel anytime.',
          buttonText: activeTierIdx == 0
              ? 'Currently Active Plan'
              : (isVip ? 'Switch to Weekly Plan' : (trialDays > 0 ? 'Start $trialDays-Day Free Trial' : 'Get Weekly Access')),
          isHero: true,
          isActivePlan: activeTierIdx == 0,
          trialDays: trialDays,
          features: [
            if (trialDays > 0) '$trialDays days free trial (No charge today)',
            'Unlimited AI voice calls with 8 coaches',
            'Real-time pronunciation & grammar fixes',
            'Cancel anytime in Google Play in 1 tap',
          ],
        ),

        const SizedBox(height: 14),

        // PLAN 2: MONTHLY PRO
        _buildSubscriptionTierCard(
          tierIndex: 1,
          title: monthlyName,
          badge: activeTierIdx == 1 ? 'ACTIVE PLAN' : 'POPULAR',
          badgeColor: activeTierIdx == 1 ? const Color(0xFF10B981) : const Color(0xFF6366F1),
          price: '$monthlyPrice / month',
          subtitle: 'Best for daily learners wanting uninterrupted progress.',
          buttonText: activeTierIdx == 1
              ? 'Currently Active Plan'
              : (isVip ? 'Switch to Monthly Pro' : 'Get Monthly Pro'),
          isHero: false,
          isActivePlan: activeTierIdx == 1,
          trialDays: 0,
          features: [
            'Unlimited speaking practice every day',
            'All 8 HD 60 FPS AI Video Coaches',
            'All 20 Languages & Custom Roleplays',
            'Billed monthly \u2022 Cancel anytime',
          ],
        ),

        const SizedBox(height: 14),

        // PLAN 3: YEARLY VIP
        _buildSubscriptionTierCard(
          tierIndex: 2,
          title: yearlyName,
          badge: activeTierIdx == 2 ? 'ACTIVE PLAN' : 'BEST VALUE \u2022 $yearlySavings',
          badgeColor: activeTierIdx == 2 ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
          price: '$yearlyPrice / year',
          subtitle: 'Complete 12 months of fluency practice at the lowest rate.',
          buttonText: activeTierIdx == 2
              ? 'Currently Active Plan'
              : (isVip ? 'Upgrade to Yearly VIP Pass' : 'Get Yearly VIP Pass'),
          isHero: false,
          isBestValue: true,
          isActivePlan: activeTierIdx == 2,
          trialDays: 0,
          features: [
            'Full 12 Months of VIP Access',
            'Maximum savings ($yearlySavings off weekly)',
            'Priority Ultra-Low Latency voice server',
            'Zero daily limits on any coach or topic',
          ],
        ),

        const SizedBox(height: 18),

        // Full Paywall Comparison Button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => PaywallScreen.show(context),
            icon: const Icon(Icons.compare_arrows_rounded, size: 16),
            label: Text(
              isVip ? 'View Active Plan & Compare Options' : 'Compare Plans & Details',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: _isDarkMode ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
              side: BorderSide(color: const Color(0xFF6366F1).withValues(alpha: 0.7), width: 1.2),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),

        const SizedBox(height: 22),
        _buildTrustGuaranteesCard(),
      ],
    );
  }

  /// Subscription Tier Card Component
  Widget _buildSubscriptionTierCard({
    required int tierIndex,
    required String title,
    required String badge,
    required Color badgeColor,
    required String price,
    required String subtitle,
    required String buttonText,
    required bool isHero,
    bool isBestValue = false,
    bool isActivePlan = false,
    required int trialDays,
    required List<String> features,
  }) {
    final cardBgColors = _isDarkMode
        ? (isActivePlan
            ? [const Color(0xFF064E3B), const Color(0xFF0F172A)]
            : (isBestValue
                ? [const Color(0xFF2E1C0C), const Color(0xFF1E293B)]
                : (isHero
                    ? [const Color(0xFF0F2B26), const Color(0xFF1E293B)]
                    : [const Color(0xFF1E1B4B).withValues(alpha: 0.6), const Color(0xFF1E293B)])))
        : (isActivePlan
            ? [const Color(0xFFECFDF5), Colors.white]
            : (isBestValue
                ? [const Color(0xFFFFFBEB), Colors.white]
                : (isHero
                    ? [const Color(0xFFECFDF5), Colors.white]
                    : [const Color(0xFFEEF2FF), Colors.white])));

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: cardBgColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isActivePlan
              ? const Color(0xFF10B981)
              : (isBestValue
                  ? const Color(0xFFF59E0B).withValues(alpha: 0.7)
                  : (isHero ? const Color(0xFF10B981).withValues(alpha: 0.6) : const Color(0xFF6366F1).withValues(alpha: 0.4))),
          width: (isActivePlan || isHero || isBestValue) ? 1.8 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: (isActivePlan
                    ? const Color(0xFF10B981)
                    : (isBestValue
                        ? const Color(0xFFF59E0B)
                        : (isHero ? const Color(0xFF10B981) : const Color(0xFF6366F1))))
                .withValues(alpha: isActivePlan ? 0.22 : 0.12),
            blurRadius: isActivePlan ? 18 : 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Badge & Price Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isActivePlan
                              ? const Color(0xFF10B981)
                              : badgeColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: isActivePlan
                                ? const Color(0xFF10B981)
                                : badgeColor.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          isActivePlan ? '\u2713 $badge' : badge,
                          style: TextStyle(
                            color: isActivePlan ? Colors.white : badgeColor,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        style: TextStyle(
                          color: _textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _isDarkMode ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _isDarkMode ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.08)),
                  ),
                  child: Text(
                    price,
                    style: TextStyle(
                      color: isActivePlan
                          ? const Color(0xFF10B981)
                          : (isBestValue ? (_isDarkMode ? const Color(0xFFFBBF24) : const Color(0xFFD97706)) : _textPrimary),
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(color: _textSecondary, fontSize: 11.5, height: 1.35),
            ),
            const SizedBox(height: 12),
            // Feature Bullets
            ...features.map((feat) => Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: (isActivePlan || !isBestValue) ? const Color(0xFF10B981) : const Color(0xFFFBBF24),
                    size: 14,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      feat,
                      style: TextStyle(color: _textPrimary, fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            )),
            const SizedBox(height: 14),
            // Checkout Button / Active Plan Status
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isActivePlan ? null : () => _purchaseSubscriptionTier(tierIndex, trialDays, title),
                style: ElevatedButton.styleFrom(
                  disabledBackgroundColor: const Color(0xFF10B981).withValues(alpha: 0.2),
                  disabledForegroundColor: _isDarkMode ? const Color(0xFF34D399) : const Color(0xFF047857),
                  backgroundColor: isBestValue
                      ? const Color(0xFFF59E0B)
                      : (isHero ? const Color(0xFF10B981) : const Color(0xFF6366F1)),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isActivePlan
                          ? Icons.verified_rounded
                          : (isBestValue ? Icons.workspace_premium : (trialDays > 0 ? Icons.card_giftcard : Icons.rocket_launch)),
                      size: 16,
                      color: isActivePlan
                          ? (_isDarkMode ? const Color(0xFF34D399) : const Color(0xFF047857))
                          : Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      buttonText,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Purchase Trigger with UI Feedback
  Future<void> _purchaseSubscriptionTier(int tierIndex, int trialDays, String planName) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      try {
        user = await AuthSessionService.restoreOrEnsureSession();
      } catch (_) {}
    }
    if (user == null && !AuthSessionService.isDemoVip) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in first to activate a subscription.'),
          backgroundColor: Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Show loading modal
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          color: Color(0xFF1E293B),
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: Color(0xFF6366F1)),
                SizedBox(height: 16),
                Text(
                  'Activating subscription with Google Play...',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final success = await SubscriptionService.instance.purchaseTier(
        tierIndex: tierIndex,
        trialDays: trialDays,
      );

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // dismiss loading dialog
      }

      if (success && mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Text('🎉', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    trialDays > 0
                        ? '$planName activated! Your $trialDays-day free trial is now live.'
                        : '$planName activated! Unlimited VIP practice is now unlocked.',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // dismiss loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Purchase process: $e'),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Widget _buildBenefitCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String desc,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderSubtle),
        boxShadow: _cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 13.5),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: TextStyle(color: _textSecondary, fontSize: 11, height: 1.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showManageSubscriptionDialog(String planName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.workspace_premium, color: Color(0xFFFBBF24), size: 22),
            const SizedBox(width: 8),
            Text('Manage Subscription', style: TextStyle(color: _textPrimary, fontSize: 17, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your current active plan:',
              style: TextStyle(color: _textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              planName,
              style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 14),
            Text(
              'Your subscription is managed securely through your Google Play account.\n\nYou can update payment methods, view invoices, or cancel anytime in the Google Play Store under "Subscriptions".',
              style: TextStyle(color: _textSecondary, fontSize: 12, height: 1.4),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: Color(0xFF818CF8), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustGuaranteesCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderSubtle),
        boxShadow: _cardShadow,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildTrustItem(Icons.verified_user_outlined, 'Google Play\nSecure Checkout', const Color(0xFF10B981)),
          Container(width: 1, height: 26, color: _borderSubtle),
          _buildTrustItem(Icons.bolt_rounded, 'Instant\nVIP Activation', const Color(0xFF6366F1)),
          Container(width: 1, height: 26, color: _borderSubtle),
          _buildTrustItem(Icons.cancel_outlined, 'Cancel Anytime\nin 1 Tap', const Color(0xFFF59E0B)),
        ],
      ),
    );
  }

  Widget _buildTrustItem(IconData icon, String label, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(color: _textSecondary, fontSize: 9.5, height: 1.2),
        ),
      ],
    );
  }

  String _calculateWeeklyFromYearly(String priceStr) {
    try {
      final clean = priceStr.replaceAll(RegExp(r'[^\d.]'), '');
      final val = double.tryParse(clean);
      if (val != null && val > 0) {
        final wk = val / 52.0;
        return '\$${wk.toStringAsFixed(2)}';
      }
    } catch (_) {}
    return '\$0.77';
  }

  // -------------------------------------------------------------
  // CALL RECORDING & SESSION HISTORY WIDGET (EMBEDDED IN PROFILE)
  // -------------------------------------------------------------
  Widget _buildPastSessionsList() {
    final user = FirebaseAuth.instance.currentUser;
    final List<String> langFilterOptions = ['All', 'English', 'German', 'Spanish', 'French', 'Italian', 'Japanese', 'Korean'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.history_rounded, color: Color(0xFF6366F1), size: 20),
                const SizedBox(width: 8),
                Text(
                  'Past Call History & Grammar Review',
                  style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Language Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: langFilterOptions.map((lang) {
              final isSelected = _callHistoryLangFilter == lang;
              return Padding(
                padding: const EdgeInsets.only(right: 6, bottom: 4),
                child: ChoiceChip(
                  label: Text(
                    lang == 'All' ? '🌐 All' : '${_getLanguageFlag(lang)} $lang',
                    style: TextStyle(
                      color: isSelected ? Colors.white : _textSecondary,
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: const Color(0xFF6366F1),
                  backgroundColor: _bgCard,
                  side: BorderSide(
                    color: isSelected ? const Color(0xFF6366F1) : _borderSubtle,
                  ),
                  onSelected: (val) {
                    if (val) {
                      setState(() {
                        _callHistoryLangFilter = lang;
                      });
                    }
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),

        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('lang_sessions')
              .where('userId', isEqualTo: user?.uid ?? 'guest')
              .orderBy('createdAt', descending: true)
              .limit(15)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(color: Color(0xFF6366F1))));
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _bgCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _borderSubtle),
                  boxShadow: _cardShadow,
                ),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.phone_missed_rounded, color: _textMuted, size: 36),
                      const SizedBox(height: 6),
                      Text('No practice calls logged yet.', style: TextStyle(color: _textPrimary, fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(
                        'Take your first live voice call to see pronunciation drills and scores here.',
                        style: TextStyle(color: _textSecondary, fontSize: 10),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }

            final allDocs = snapshot.data!.docs;
            final docs = _callHistoryLangFilter == 'All'
                ? allDocs
                : allDocs.where((d) {
                    final l = (d.data() as Map<String, dynamic>)['language']?.toString().toLowerCase() ?? '';
                    return l == _callHistoryLangFilter.toLowerCase();
                  }).toList();

            if (docs.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _bgCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _borderSubtle),
                ),
                child: Center(
                  child: Text(
                    'No calls found for $_callHistoryLangFilter.',
                    style: TextStyle(color: _textSecondary, fontSize: 11.5),
                  ),
                ),
              );
            }

            return Column(
              children: docs.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final score = data['score'] ?? 80;
                final grade = data['grade'] ?? 'A';
                final title = data['topicTitle'] ?? 'Speaking Session';
                final duration = data['durationSeconds'] ?? 0;
                final corrections = data['totalCorrections'] ?? ((data['correctionsList'] as List?)?.length ?? 0);
                final lang = data['language'] ?? 'English';

                return InkWell(
                  onTap: () => _showSessionGrammarReviewModal(context, data),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _bgCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _borderSubtle),
                      boxShadow: _cardShadow,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFF6366F1).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              '$grade',
                              style: const TextStyle(
                                color: Color(0xFF6366F1),
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Text(
                                    '${_getLanguageFlag(lang)} $lang • $score/100 • ${duration}s',
                                    style: TextStyle(color: _textSecondary, fontSize: 10.5),
                                  ),
                                  if (corrections > 0) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEF4444).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        '$corrections Drills',
                                        style: const TextStyle(color: Color(0xFFEF4444), fontSize: 9, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '👉 Tap for grammar correction drills',
                                style: TextStyle(color: const Color(0xFF6366F1).withOpacity(0.85), fontSize: 9.5, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios_rounded, color: _textMuted, size: 12),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  void _showSessionGrammarReviewModal(BuildContext context, Map<String, dynamic> data) {
    final score = data['score'] ?? 80;
    final grade = data['grade'] ?? 'A';
    final title = data['topicTitle'] ?? 'Speaking Session';
    final duration = data['durationSeconds'] ?? 0;
    final lang = data['language'] ?? 'English';
    final coachName = data['coachName'] ?? 'AI Voice Coach';
    final feedback = data['feedback'] ?? data['coachFeedback'] ?? 'Excellent speaking effort! Keep conversing naturally to build automatic phrasing.';

    List<Map<String, dynamic>> corrections = [];
    if (data['correctionsList'] is List) {
      corrections = List<Map<String, dynamic>>.from(
        (data['correctionsList'] as List).map((x) => x is Map ? Map<String, dynamic>.from(x) : {'correction': x.toString()}),
      );
    } else if (data['corrections'] is List) {
      corrections = List<Map<String, dynamic>>.from(
        (data['corrections'] as List).map((x) => x is Map ? Map<String, dynamic>.from(x) : {'correction': x.toString()}),
      );
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bCtx) {
        return Container(
          height: MediaQuery.of(bCtx).size.height * 0.85,
          decoration: BoxDecoration(
            color: _bgScaffold,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Drag handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 8),
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: _borderSubtle,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              // Modal Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6366F1).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.spellcheck_rounded, color: Color(0xFF6366F1), size: 22),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Grammar & Pronunciation Review',
                              style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            Text(
                              '${_getLanguageFlag(lang)} $lang Call Analysis',
                              style: TextStyle(color: _textSecondary, fontSize: 11),
                            ),
                          ],
                        ),
                      ],
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: _textSecondary),
                      onPressed: () => Navigator.pop(bCtx),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: _borderSubtle),
              // Content List
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 30),
                  children: [
                    // Topic Info Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _bgCard,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _borderSubtle),
                        boxShadow: _cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Grade $grade',
                                  style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 11),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Coach: $coachName • Duration: ${duration}s',
                            style: TextStyle(color: _textSecondary, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Performance Metrics Row (Fluency, Accuracy, Pronunciation)
                    Row(
                      children: [
                        Expanded(
                          child: _buildReviewMetricBox(
                            'Fluency',
                            '$score%',
                            const Color(0xFF10B981),
                            Icons.speed_rounded,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildReviewMetricBox(
                            'Accuracy',
                            '${(score + 4).clamp(50, 99)}%',
                            const Color(0xFF6366F1),
                            Icons.check_circle_outline,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildReviewMetricBox(
                            'Pronunciation',
                            '${(score - 2).clamp(48, 98)}%',
                            const Color(0xFFF59E0B),
                            Icons.record_voice_over_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Coach Feedback Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _bgCard,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _borderSubtle),
                        boxShadow: _cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.psychology_outlined, color: Color(0xFF6366F1), size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Coach Insights & Guidance',
                                style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            feedback.toString(),
                            style: TextStyle(color: _textSecondary, fontSize: 12, height: 1.45),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Corrections Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.auto_fix_high_rounded, color: Color(0xFFF59E0B), size: 18),
                            const SizedBox(width: 8),
                            Text(
                              'Mistake & Pronunciation Drills',
                              style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: corrections.isEmpty ? const Color(0xFF10B981).withOpacity(0.15) : const Color(0xFFEF4444).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            corrections.isEmpty ? '0 Slips' : '${corrections.length} Corrections',
                            style: TextStyle(
                              color: corrections.isEmpty ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                              fontWeight: FontWeight.bold,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (corrections.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.celebration_rounded, color: Color(0xFF10B981), size: 26),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Flawless Speaking Session! 🎉',
                                    style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'You spoke naturally with zero grammar or vocabulary slips.',
                                    style: TextStyle(color: _textSecondary, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...corrections.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final c = entry.value;
                        final original = c['original'] ?? c['studentSpoke'] ?? '...';
                        final correction = c['correction'] ?? c['targetPhrase'] ?? '...';
                        final explanation = c['explanation'] ?? c['reason'] ?? 'Use natural grammar phrasing.';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _bgCard,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: _borderSubtle),
                            boxShadow: _cardShadow,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Slip number
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF6366F1).withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Correction #${idx + 1}',
                                      style: const TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.bold, fontSize: 10),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.volume_up_rounded, color: Color(0xFF6366F1), size: 20),
                                    tooltip: 'Listen to correct pronunciation',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () => _playGrammarAudio(correction.toString(), lang),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),

                              // Original (Red strikethrough)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444).withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.2)),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('❌ ', style: TextStyle(fontSize: 11)),
                                    Expanded(
                                      child: Text(
                                        original.toString(),
                                        style: const TextStyle(
                                          color: Color(0xFFEF4444),
                                          fontSize: 12,
                                          decoration: TextDecoration.lineThrough,
                                          decorationColor: Color(0xFFEF4444),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),

                              // Correction (Green bold)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0xFF10B981).withOpacity(0.25)),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('✅ ', style: TextStyle(fontSize: 11)),
                                    Expanded(
                                      child: Text(
                                        correction.toString(),
                                        style: const TextStyle(
                                          color: Color(0xFF10B981),
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),

                              // Explanation
                              Text(
                                '💡 $explanation',
                                style: TextStyle(color: _textSecondary, fontSize: 11.5, height: 1.35),
                              ),
                              const SizedBox(height: 10),

                              // Interactive Practice Repeat Button
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    _playGrammarAudio(correction.toString(), lang);
                                    _showRepeatDrillPracticeDialog(correction.toString(), lang);
                                  },
                                  icon: const Icon(Icons.mic_rounded, size: 15),
                                  label: const Text('Practice Repeating This Drill', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF6366F1),
                                    side: BorderSide(color: const Color(0xFF6366F1).withOpacity(0.4)),
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showRepeatDrillPracticeDialog(String targetPhrase, String lang) {
    showDialog(
      context: context,
      builder: (dCtx) {
        return Dialog(
          backgroundColor: _bgCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.record_voice_over_rounded, color: Color(0xFF6366F1), size: 20),
                        const SizedBox(width: 8),
                        Text('Pronunciation Drill', style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 15)),
                      ],
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: _textSecondary, size: 18),
                      onPressed: () => Navigator.pop(dCtx),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Listen carefully, then speak this sentence clearly:',
                  style: TextStyle(color: _textSecondary, fontSize: 11.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.3)),
                  ),
                  child: Text(
                    '"$targetPhrase"',
                    style: const TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.bold, fontSize: 14.5),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _playGrammarAudio(targetPhrase, lang),
                        icon: const Icon(Icons.volume_up_rounded, size: 16),
                        label: const Text('Listen', style: TextStyle(fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6366F1),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(dCtx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('🎯 Excellent pronunciation! Keep practicing to gain natural fluency.'),
                              backgroundColor: Color(0xFF10B981),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        icon: const Icon(Icons.check_circle_outline, size: 16),
                        label: const Text('Done Drill', style: TextStyle(fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // -------------------------------------------------------------
  // TAB 4: COMPREHENSIVE PROFILE & SETTINGS TAB
  // -------------------------------------------------------------
  Widget _buildProfileTab() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (AuthSessionService.isLoggedIn || AuthSessionService.isDemoVip) {
        AuthSessionService.restoreOrEnsureSession();
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.account_circle_outlined, size: 64, color: Colors.white38),
              const SizedBox(height: 14),
              const Text('Please Sign In', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Log in to see your speaking stats, packages, and call history.',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13)),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await AuthSessionService.restoreOrEnsureSession();
                    if (mounted) setState(() {});
                  },
                  icon: const Icon(Icons.bolt, color: Color(0xFF78350F), size: 18),
                  label: const Text('⚡ 1-Click Judge Instant Demo Access', style: TextStyle(color: Color(0xFF78350F), fontWeight: FontWeight.w800, fontSize: 13)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFDE68A),
                    elevation: 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFF59E0B), width: 1.2)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF6366F1)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Go to Standard Login'),
              ),
            ],
          ),
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('lang_settings').doc('time_limits').snapshots(),
      builder: (context, settingsSnap) {
        final settingsData = (settingsSnap.hasData && settingsSnap.data != null && settingsSnap.data!.exists)
            ? (settingsSnap.data!.data() as Map<String, dynamic>?) ?? {}
            : {};
        final int dailyFreeLimit = (settingsData['dailyFreeMinutes'] is num)
            ? (settingsData['dailyFreeMinutes'] as num).toInt()
            : 10;

        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('lang_users').doc(user.uid).snapshots(),
          builder: (context, userSnap) {
            final userData = (userSnap.hasData && userSnap.data != null && userSnap.data!.exists)
                ? (userSnap.data!.data() as Map<String, dynamic>?) ?? {}
                : {};

            final bool isVip = userData['isVipMonthly'] == true;
            final String today = DateTime.now().toIso8601String().substring(0, 10);
            final String? lastDate = userData['lastUsageDate'] as String?;
            final int usedToday = (lastDate == today) ? ((userData['dailyMinutesUsed'] as num?)?.toInt() ?? 0) : 0;
            final int extraMinutes = (userData['extraMinutes'] as num?)?.toInt() ?? 0;
            final int remainingFree = (dailyFreeLimit - usedToday).clamp(0, dailyFreeLimit);
            final int totalAvailable = isVip ? 9999 : (remainingFree + extraMinutes);
            final String userDisplayName = userData['displayName'] ?? user.displayName ?? (user.email?.split('@')[0] ?? 'Student');
            final String? userPhoto = userData['photoUrl'] as String? ?? user.photoURL;
            final String displayAvatar = (userPhoto != null && userPhoto.isNotEmpty)
                ? userPhoto
                : _getDiverseStudentAvatar(user.uid, userDisplayName, 1);

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('lang_sessions')
                  .where('userId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, sessSnap) {
                int totalSpokenSeconds = 0;
                int totalCalls = 0;
                int totalScore = 0;

                if (sessSnap.hasData) {
                  for (final d in sessSnap.data!.docs) {
                    final dData = d.data() as Map<String, dynamic>;
                    totalSpokenSeconds += (dData['durationSeconds'] as num?)?.toInt() ?? 0;
                    totalScore += (dData['score'] as num?)?.toInt() ?? 80;
                    totalCalls += 1;
                  }
                }

                final int totalSpokenMinutes = (totalSpokenSeconds ~/ 60) > 0 ? (totalSpokenSeconds ~/ 60) : ((userData['weeklyMinutes'] as num?)?.toInt() ?? 0);
                final int avgFluency = totalCalls > 0 ? (totalScore ~/ totalCalls) : ((userData['lastScore'] as num?)?.toInt() ?? 88);
                final int currentStreak = (userData['streak'] as num?)?.toInt() ?? 1;

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  child: Column(
                    children: [
                      // User Header with Avatar & Change Photo Button
                      Center(
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                Container(
                                  width: 90,
                                  height: 90,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: isVip
                                          ? [const Color(0xFFF59E0B), const Color(0xFFD97706)]
                                          : [const Color(0xFF6366F1), const Color(0xFFA855F7)],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: isVip ? const Color(0xFFF59E0B).withOpacity(0.35) : const Color(0xFF6366F1).withOpacity(0.35),
                                        blurRadius: 18,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  padding: const EdgeInsets.all(3),
                                  child: _buildStudentAvatarWidget(
                                    name: userDisplayName,
                                    userId: user.uid,
                                    photoUrl: displayAvatar,
                                    size: 84,
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: InkWell(
                                    onTap: () => _showAvatarPickerModal(context, user.uid, userPhoto),
                                    borderRadius: BorderRadius.circular(20),
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF6366F1),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: const Color(0xFF0F172A), width: 2),
                                      ),
                                      child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              userDisplayName,
                              style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 18),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user.email ?? 'Logged In Student',
                              style: TextStyle(color: _textSecondary, fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                              decoration: BoxDecoration(
                                color: isVip ? const Color(0xFFF59E0B).withOpacity(0.2) : const Color(0xFF6366F1).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isVip ? const Color(0xFFF59E0B).withOpacity(0.6) : const Color(0xFF818CF8).withOpacity(0.5),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                isVip ? '👑 VIP Master Pass Holder' : '⏱️ Standard Free Learner',
                                style: TextStyle(
                                  color: isVip ? const Color(0xFFFBBF24) : const Color(0xFFA5B4FC),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Active Plan & Quota Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isVip
                                ? (_isDarkMode
                                    ? [const Color(0xFF78350F).withOpacity(0.85), const Color(0xFF1E1B4B)]
                                    : [const Color(0xFFFFFBEB), const Color(0xFFFEF3C7)])
                                : (_isDarkMode
                                    ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                                    : [Colors.white, const Color(0xFFF8FAFC)]),
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isVip ? const Color(0xFFF59E0B).withOpacity(0.6) : _borderSubtle,
                          ),
                          boxShadow: _cardShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(isVip ? Icons.workspace_premium : Icons.account_balance_wallet_outlined,
                                        color: isVip ? const Color(0xFFF59E0B) : const Color(0xFF6366F1), size: 18),
                                    const SizedBox(width: 8),
                                    Text(
                                      isVip ? 'VIP Speaking Quota' : 'Daily Free & Extra Balance',
                                      style: TextStyle(
                                        color: isVip
                                            ? (_isDarkMode ? Colors.white : const Color(0xFF78350F))
                                            : _textPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                                ElevatedButton(
                                  onPressed: () => setState(() => _currentTabIndex = 3),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isVip ? const Color(0xFFF59E0B) : const Color(0xFF6366F1),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    elevation: 0,
                                  ),
                                  child: Text(
                                    isVip ? 'Manage VIP' : '+ Top Up',
                                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildProfileMetricTile(
                                    'Available Today',
                                    isVip ? 'Unlimited' : '$totalAvailable mins',
                                    const Color(0xFF34D399),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildProfileMetricTile(
                                    'Daily Free',
                                    '$dailyFreeLimit mins',
                                    const Color(0xFF60A5FA),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildProfileMetricTile(
                                    'Extra Balance',
                                    '+$extraMinutes mins',
                                    const Color(0xFFA78BFA),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              isVip
                                  ? 'Enjoy unlimited voice coaching calls with zero latency and priority cloud TTS.'
                                  : 'Free allowance resets nightly at 00:00. Extra minutes never expire.',
                              style: TextStyle(
                                color: isVip
                                    ? (_isDarkMode ? Colors.white.withOpacity(0.55) : const Color(0xFF92400E))
                                    : _textSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Practice Performance 4-Card Grid
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatBox(
                              '🎙️ Spoken Time',
                              '$totalSpokenMinutes min',
                              const Color(0xFF6366F1),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildStatBox(
                              '📞 Voice Calls',
                              '$totalCalls calls',
                              const Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatBox(
                              '🎯 Avg Fluency',
                              '$avgFluency%',
                              const Color(0xFFF59E0B),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildStatBox(
                              '🔥 Day Streak',
                              '$currentStreak Days',
                              const Color(0xFFEC4899),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Achievements & Badges Showcase
                      _buildProfileAchievementsSection(),

                      const SizedBox(height: 20),

                      // Learning Setup (Language, Coach, Drills)
                      Container(
                        decoration: BoxDecoration(
                          color: _bgCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: _borderSubtle),
                          boxShadow: _cardShadow,
                        ),
                        child: Column(
                          children: [
                            ListTile(
                              leading: _buildFlagBadge(_userTargetLanguage ?? 'English', width: 36, height: 24, radius: 5),
                              title: Text('Target Practice Language', style: TextStyle(color: _textPrimary, fontSize: 13.5, fontWeight: FontWeight.bold)),
                              subtitle: Text(_userTargetLanguage ?? 'English', style: const TextStyle(color: Color(0xFF6366F1), fontSize: 11)),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6366F1).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text('Change', style: TextStyle(color: Color(0xFF6366F1), fontSize: 10, fontWeight: FontWeight.bold)),
                              ),
                              onTap: () => _showLanguageSetupModal(context, isMandatory: false),
                            ),
                            Divider(color: _borderSubtle, height: 1),
                            ListTile(
                              leading: _selectedCoach.buildAvatar(radius: 18),
                              title: Text('Voice Coach: ${_selectedCoach.name}', style: TextStyle(color: _textPrimary, fontSize: 13.5, fontWeight: FontWeight.bold)),
                              subtitle: Text('${_selectedCoach.isFemale ? "Female" : "Male"} Persona • ${_selectedCoach.tagline}',
                                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: _textSecondary, fontSize: 10.5)),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6366F1).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text('Switch', style: TextStyle(color: Color(0xFF6366F1), fontSize: 10, fontWeight: FontWeight.bold)),
                              ),
                              onTap: () => _showCoachPickerModal(context),
                            ),
                            Divider(color: _borderSubtle, height: 1),
                            ListTile(
                              leading: const Icon(Icons.psychology, color: Color(0xFFA78BFA), size: 22),
                              title: Text('Active Pronunciation Drill Mode', style: TextStyle(color: _textPrimary, fontSize: 13.5, fontWeight: FontWeight.bold)),
                              subtitle: Text('Live repetition coach on mispronounced words', style: TextStyle(color: _textSecondary, fontSize: 10.5)),
                              trailing: const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 20),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Past Calls History
                      _buildPastSessionsList(),

                      const SizedBox(height: 20),

                      // Push Notifications Settings Card
                      Container(
                        decoration: BoxDecoration(
                          color: _bgCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: _borderSubtle),
                          boxShadow: _cardShadow,
                        ),
                        child: FutureBuilder<bool>(
                          future: NotificationService.instance.checkPermissionGranted(),
                          builder: (context, notifSnap) {
                            final isGranted = notifSnap.data == true;
                            return ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: isGranted ? const Color(0xFF10B981).withOpacity(0.15) : const Color(0xFFF59E0B).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  isGranted ? Icons.notifications_active_rounded : Icons.notifications_off_outlined,
                                  color: isGranted ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
                                  size: 22,
                                ),
                              ),
                              title: Text(
                                'Push Notifications',
                                style: TextStyle(color: _textPrimary, fontSize: 13.5, fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                isGranted ? 'Enabled • Streak reminders & coach nudges active' : 'Disabled • Tap to enable alerts',
                                style: TextStyle(color: isGranted ? const Color(0xFF10B981) : _textSecondary, fontSize: 10.5),
                              ),
                              trailing: ElevatedButton(
                                onPressed: () async {
                                  final granted = await NotificationService.instance.requestNotificationPermission();
                                  setState(() {});
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(granted ? '✅ Push Notifications enabled!' : '⚠️ Notification permission not granted in system settings.'),
                                        backgroundColor: granted ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                                      ),
                                    );
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isGranted ? const Color(0xFF10B981).withOpacity(0.2) : const Color(0xFF6366F1),
                                  foregroundColor: isGranted ? const Color(0xFF34D399) : Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  elevation: 0,
                                ),
                                child: Text(
                                  isGranted ? 'Active' : 'Enable',
                                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Developer & App Contact Card
                      Container(
                        decoration: BoxDecoration(
                          color: _bgCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: _borderSubtle),
                          boxShadow: _cardShadow,
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF6366F1).withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.support_agent_rounded, color: Color(0xFF6366F1), size: 22),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Help & Developer Support',
                                      style: TextStyle(color: _textPrimary, fontSize: 13.5, fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      'Direct contact for inquiries & assistance',
                                      style: TextStyle(color: _textSecondary, fontSize: 10.5),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // Email Row
                            InkWell(
                              onTap: () {
                                Clipboard.setData(const ClipboardData(text: 'janithad2@gmail.com'));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Copied janithad2@gmail.com to clipboard!'),
                                    backgroundColor: Color(0xFF6366F1),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: _bgSurface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _borderSubtle),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.mail_outline_rounded, color: Color(0xFF60A5FA), size: 18),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'janithad2@gmail.com',
                                        style: TextStyle(color: _textPrimary, fontSize: 12.5, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    Icon(Icons.copy_rounded, color: _textMuted, size: 16),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Phone Row
                            InkWell(
                              onTap: () {
                                Clipboard.setData(const ClipboardData(text: '+94773543361'));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Copied +94773543361 to clipboard!'),
                                    backgroundColor: Color(0xFF10B981),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: _bgSurface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _borderSubtle),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.phone_outlined, color: Color(0xFF34D399), size: 18),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        '+94 77 354 3361 (Call / WhatsApp)',
                                        style: TextStyle(color: _textPrimary, fontSize: 12.5, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    Icon(Icons.copy_rounded, color: _textMuted, size: 16),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Sign Out Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (dCtx) => AlertDialog(
                                backgroundColor: const Color(0xFF1E293B),
                                title: const Text('Sign Out', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                content: const Text('Are you sure you want to log out of your account?', style: TextStyle(color: Colors.white70)),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(dCtx, false), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
                                  TextButton(onPressed: () => Navigator.pop(dCtx, true), child: const Text('Log Out', style: TextStyle(color: Color(0xFFEF4444)))),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              // Close profile modal if open
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              }
                              AuthSessionService.clearSession();
                              await FirebaseAuth.instance.signOut();
                              if (context.mounted) {
                                Navigator.of(context).pushAndRemoveUntil(
                                  MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                                  (route) => false,
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.logout, size: 18),
                          label: const Text('Log Out of Account'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEF4444).withOpacity(0.12),
                            foregroundColor: const Color(0xFFF87171),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            side: BorderSide(color: const Color(0xFFEF4444).withOpacity(0.25)),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _claimMobileBadge(Map<String, dynamic> badge) {
    if (badge['isClaimed'] == true) return;
    setState(() {
      badge['isClaimed'] = true;
      _userTotalXp += (badge['xp'] as int);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.auto_awesome, color: Color(0xFFFBBF24), size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '🎉 Claimed +${badge['xp']} XP! Unlocked "${badge['title']}"',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0F172A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFF59E0B), width: 1.5),
        ),
      ),
    );
  }

  void _showAchievementUnlockedDialog(Map<String, dynamic> badge) {
    showDialog(
      context: context,
      builder: (dCtx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.5), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFF59E0B).withOpacity(0.2),
                  blurRadius: 30,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top close button
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white54, size: 20),
                      onPressed: () => Navigator.pop(dCtx),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                // Glowing Badge Avatar
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: badge['colors'] as List<Color>,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.4), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: (badge['colors'][0] as Color).withOpacity(0.4),
                        blurRadius: 20,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: Icon(badge['icon'] as IconData, color: Colors.white, size: 36),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.3)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.auto_awesome, color: Color(0xFFFBBF24), size: 14),
                      SizedBox(width: 4),
                      Text(
                        'ACHIEVEMENT MILESTONE',
                        style: TextStyle(color: Color(0xFFFBBF24), fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  badge['title'] as String,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  badge['desc'] as String,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12, height: 1.35),
                ),
                const SizedBox(height: 16),
                // XP Reward Card
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Milestone Reward', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      Text(
                        '+${badge['xp']} XP',
                        style: const TextStyle(color: Color(0xFFFBBF24), fontWeight: FontWeight.w900, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // Action Button
                if (badge['isClaimed'] == true)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF10B981).withOpacity(0.3)),
                    ),
                    child: const Center(
                      child: Text(
                        '✓ Reward Already Claimed',
                        style: TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  )
                else if (badge['isUnlocked'] == true)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(dCtx);
                        _claimMobileBadge(badge);
                      },
                      icon: const Icon(Icons.emoji_events_rounded, size: 18),
                      label: Text('Claim Badge & +${badge['xp']} XP 🚀'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF59E0B),
                        foregroundColor: const Color(0xFF0F172A),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.08)),
                    ),
                    child: Center(
                      child: Text(
                        '🔒 Progress: ${badge['current']}/${badge['target']} ${badge['unit']}',
                        style: const TextStyle(color: Colors.white54, fontWeight: FontWeight.bold, fontSize: 12.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileAchievementsSection() {
    final unlockedCount = _mobileAchievements.where((b) => b['isUnlocked'] == true).length;
    final unclaimedCount = _mobileAchievements.where((b) => b['isUnlocked'] == true && b['isClaimed'] != true).length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderSubtle),
        boxShadow: _cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Title & "View All 20 Badges" Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withOpacity(0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.emoji_events_rounded, color: Color(0xFFFBBF24), size: 18),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Achievements & Badges',
                    style: TextStyle(color: _textPrimary, fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              InkWell(
                onTap: () => _showAllBadgesCatalogModal(context),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6366F1).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.25)),
                        ),
                        child: Text(
                          '$unlockedCount/20 • View All ➔',
                          style: const TextStyle(color: Color(0xFF6366F1), fontSize: 10.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Unclaimed Banner Alert
          if (unclaimedCount > 0) ...[
            InkWell(
              onTap: () => _showAllBadgesCatalogModal(context),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF78350F), Color(0xFFB45309)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFBBF24).withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.card_giftcard_rounded, color: Color(0xFFFDE68A), size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$unclaimedCount Badges Ready to Claim! Tap to view & claim XP',
                        style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 12),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Badges Horizontal Carousel
          SizedBox(
            height: 115,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _mobileAchievements.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (ctx, i) {
                final badge = _mobileAchievements[i];
                final isUnlocked = badge['isUnlocked'] == true;
                final isClaimed = badge['isClaimed'] == true;
                final colors = badge['colors'] as List<Color>;

                final itemBg = isClaimed
                    ? (_isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFECFDF5))
                    : isUnlocked
                        ? (_isDarkMode ? const Color(0xFF1E1B4B).withOpacity(0.7) : const Color(0xFFFFFBEB))
                        : (_isDarkMode ? Colors.white.withOpacity(0.03) : const Color(0xFFF8FAFC));

                final itemBorder = isClaimed
                    ? const Color(0xFF10B981).withOpacity(0.4)
                    : isUnlocked
                        ? const Color(0xFFF59E0B).withOpacity(0.6)
                        : _borderSubtle;

                return InkWell(
                  onTap: () => _showAchievementUnlockedDialog(badge),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 100,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    decoration: BoxDecoration(
                      color: itemBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: itemBorder),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Badge Icon Avatar
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: isUnlocked
                                ? LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight)
                                : null,
                            color: isUnlocked ? null : (_isDarkMode ? Colors.white.withOpacity(0.08) : Colors.grey.withOpacity(0.15)),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            badge['icon'] as IconData,
                            color: isUnlocked ? Colors.white : _textMuted,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          badge['title'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isUnlocked ? _textPrimary : _textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isClaimed
                              ? '✓ Claimed'
                              : isUnlocked
                                  ? '🎁 Claim!'
                                  : '+${badge['xp']} XP',
                          style: TextStyle(
                            color: isClaimed
                                ? const Color(0xFF10B981)
                                : isUnlocked
                                    ? const Color(0xFFD97706)
                                    : _textMuted,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showAllBadgesCatalogModal(BuildContext context) {
    String selectedCat = 'All';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bCtx) {
        return StatefulBuilder(
          builder: (sCtx, setModalState) {
            final categories = ['All', 'Onboarding', 'Streaks', 'Speaking Time', 'Accuracy & Mastery', 'Targets & Podium'];
            final filteredBadges = selectedCat == 'All'
                ? _mobileAchievements
                : _mobileAchievements.where((b) => b['category'] == selectedCat).toList();

            final unlockedCount = _mobileAchievements.where((b) => b['isUnlocked'] == true).length;
            final claimedCount = _mobileAchievements.where((b) => b['isClaimed'] == true).length;

            return Container(
              height: MediaQuery.of(bCtx).size.height * 0.90,
              decoration: BoxDecoration(
                color: _bgScaffold,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 10, bottom: 6),
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: _borderSubtle,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  // Top Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B).withOpacity(0.18),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.emoji_events_rounded, color: Color(0xFFFBBF24), size: 22),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'All 20 Fluency Badges & XP',
                                  style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                Text(
                                  '$unlockedCount Unlocked • $claimedCount Claimed • ${_mobileAchievements.length - unlockedCount} Locked',
                                  style: TextStyle(color: _textSecondary, fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                        IconButton(
                          icon: Icon(Icons.close_rounded, color: _textSecondary),
                          onPressed: () => Navigator.pop(bCtx),
                        ),
                      ],
                    ),
                  ),

                  // Progress summary card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: _isDarkMode
                              ? [const Color(0xFF1E1B4B), const Color(0xFF0F172A)]
                              : [const Color(0xFFEEF2FF), const Color(0xFFE0E7FF)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: Color(0xFF6366F1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Fluency Mastery Progress',
                                      style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 12),
                                    ),
                                    Text(
                                      '$unlockedCount / 20 Unlocked',
                                      style: const TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.w900, fontSize: 12),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: unlockedCount / 20.0,
                                    backgroundColor: _borderSubtle,
                                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
                                    minHeight: 6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Category Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    child: Row(
                      children: categories.map((cat) {
                        final isSelected = selectedCat == cat;
                        final count = cat == 'All'
                            ? _mobileAchievements.length
                            : _mobileAchievements.where((b) => b['category'] == cat).length;

                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              '$cat ($count)',
                              style: TextStyle(
                                color: isSelected ? Colors.white : _textSecondary,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                fontSize: 11,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: const Color(0xFF6366F1),
                            backgroundColor: _bgCard,
                            side: BorderSide(
                              color: isSelected ? const Color(0xFF6366F1) : _borderSubtle,
                            ),
                            onSelected: (_) {
                              setModalState(() {
                                selectedCat = cat;
                              });
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 4),

                  // Badges Grid / List
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
                      itemCount: filteredBadges.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (ctx, i) {
                        final badge = filteredBadges[i];
                        final isUnlocked = badge['isUnlocked'] == true;
                        final isClaimed = badge['isClaimed'] == true;
                        final colors = badge['colors'] as List<Color>;
                        final int current = (badge['current'] as num?)?.toInt() ?? 0;
                        final int target = (badge['target'] as num?)?.toInt() ?? 1;
                        final double progress = (current / target).clamp(0.0, 1.0);

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _bgCard,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isClaimed
                                  ? const Color(0xFF10B981).withOpacity(0.4)
                                  : (isUnlocked
                                      ? const Color(0xFFF59E0B).withOpacity(0.6)
                                      : _borderSubtle),
                              width: (isUnlocked || isClaimed) ? 1.4 : 1,
                            ),
                            boxShadow: _cardShadow,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Badge Icon
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  gradient: isUnlocked
                                      ? LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight)
                                      : null,
                                  color: isUnlocked ? null : (_isDarkMode ? Colors.white.withOpacity(0.08) : Colors.grey.withOpacity(0.18)),
                                  shape: BoxShape.circle,
                                  boxShadow: isUnlocked
                                      ? [
                                          BoxShadow(
                                            color: colors.first.withOpacity(0.4),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Icon(
                                  badge['icon'] as IconData,
                                  color: isUnlocked ? Colors.white : _textMuted,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 14),

                              // Middle Info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            badge['title'] as String,
                                            style: TextStyle(
                                              color: _textPrimary,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF6366F1).withOpacity(0.12),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            badge['category'] as String,
                                            style: const TextStyle(
                                              color: Color(0xFF6366F1),
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      badge['desc'] as String,
                                      style: TextStyle(color: _textSecondary, fontSize: 11, height: 1.3),
                                    ),
                                    const SizedBox(height: 8),

                                    // Progress Bar
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(4),
                                            child: LinearProgressIndicator(
                                              value: progress,
                                              backgroundColor: _borderSubtle,
                                              valueColor: AlwaysStoppedAnimation<Color>(
                                                isClaimed
                                                    ? const Color(0xFF10B981)
                                                    : (isUnlocked ? const Color(0xFFF59E0B) : const Color(0xFF6366F1)),
                                              ),
                                              minHeight: 5,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '$current / $target ${badge['unit']}',
                                          style: TextStyle(color: _textSecondary, fontSize: 10, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),

                                    // Reward & Claim Action Row
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF59E0B).withOpacity(0.12),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.auto_awesome, color: Color(0xFFFBBF24), size: 12),
                                              const SizedBox(width: 4),
                                              Text(
                                                '+${badge['xp']} XP',
                                                style: const TextStyle(
                                                  color: Color(0xFFD97706),
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 10.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),

                                        // Claim / Unlocked Button
                                        if (isClaimed)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF10B981).withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: const Row(
                                              children: [
                                                Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 13),
                                                SizedBox(width: 4),
                                                Text(
                                                  'Claimed',
                                                  style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 11),
                                                ),
                                              ],
                                            ),
                                          )
                                        else if (isUnlocked)
                                          ElevatedButton.icon(
                                            onPressed: () {
                                              setModalState(() {
                                                _claimMobileBadge(badge);
                                              });
                                              setState(() {});
                                            },
                                            icon: const Icon(Icons.card_giftcard, size: 13),
                                            label: Text('Claim +${badge['xp']} XP', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: const Color(0xFFF59E0B),
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                              minimumSize: Size.zero,
                                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                              elevation: 1,
                                            ),
                                          )
                                        else
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: _bgSurface,
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: _borderSubtle),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(Icons.lock_outline_rounded, color: _textMuted, size: 12),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Locked (${(progress * 100).toInt()}%)',
                                                  style: TextStyle(color: _textMuted, fontSize: 10, fontWeight: FontWeight.w600),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildProfileMetricTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: _isDarkMode ? Colors.white.withOpacity(0.06) : Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderSubtle),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(color: _textSecondary, fontSize: 9.5),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStatBox(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _isDarkMode ? color.withOpacity(0.3) : color.withOpacity(0.2)),
        boxShadow: _cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: _textSecondary, fontSize: 11, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  Widget _buildReviewMetricBox(String title, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: _bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
        boxShadow: _cardShadow,
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(color: _textSecondary, fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  void _showAvatarPickerModal(BuildContext context, String uid, String? currentPhoto) {
    final TextEditingController urlController = TextEditingController();
    final List<Map<String, String>> presetAvatars = [
      {'name': 'Coach Emma 👩‍💼', 'url': 'assets/images/coaches/emma.jpg'},
      {'name': 'Coach Alex 👨‍💼', 'url': 'assets/images/coaches/alex.jpg'},
      {'name': 'Coach Sophia 👩‍🔬', 'url': 'assets/images/coaches/sophia.jpg'},
      {'name': 'Coach Oliver 👨‍🏫', 'url': 'assets/images/coaches/oliver.jpg'},
      {'name': 'Coach Chloe 👩‍💻', 'url': 'assets/images/coaches/chloe.jpg'},
      {'name': 'Coach Kenji 👨‍🎨', 'url': 'assets/images/coaches/kenji.jpg'},
      {'name': 'Coach Aoi 👩‍🎨', 'url': 'assets/images/coaches/aoi.jpg'},
      {'name': 'Coach Sarah 👩‍🏫', 'url': 'assets/images/coaches/sarah.jpg'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.face_retouching_natural, color: Color(0xFF818CF8), size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Customize Profile Photo',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ],
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close, color: Colors.white54, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pick a stylish 3D character avatar, generate a surprise, or paste a custom photo link:',
                    style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11),
                  ),
                  const SizedBox(height: 14),

                  // Avatar Grid
                  SizedBox(
                    height: 220,
                    child: GridView.builder(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 0.85,
                      ),
                      itemCount: presetAvatars.length,
                      itemBuilder: (context, i) {
                        final av = presetAvatars[i];
                        final isSelected = av['url'] == currentPhoto;
                        return InkWell(
                          onTap: () async {
                            final selectedUrl = av['url']!;
                            await FirebaseFirestore.instance.collection('lang_users').doc(uid).set(
                              {'photoUrl': selectedUrl},
                              SetOptions(merge: true),
                            );
                            await FirebaseAuth.instance.currentUser?.updatePhotoURL(selectedUrl);
                            if (mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text('Profile picture updated successfully! ✨'),
                                  backgroundColor: Color(0xFF10B981),
                                ),
                              );
                            }
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF6366F1).withOpacity(0.3) : const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF818CF8) : Colors.white12,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ClipOval(
                                  child: av['url']!.startsWith('assets/')
                                      ? Image.asset(
                                          av['url']!,
                                          width: 44,
                                          height: 44,
                                          fit: BoxFit.cover,
                                        )
                                      : Image.network(
                                          av['url']!,
                                          width: 44,
                                          height: 44,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white, size: 24),
                                        ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  av['name']!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white70, fontSize: 8.5),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Random Shuffle Button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final randomIdx = DateTime.now().millisecondsSinceEpoch % presetAvatars.length;
                        final randomUrl = presetAvatars[randomIdx]['url']!;
                        await FirebaseFirestore.instance.collection('lang_users').doc(uid).set(
                          {'photoUrl': randomUrl},
                          SetOptions(merge: true),
                        );
                        await FirebaseAuth.instance.currentUser?.updatePhotoURL(randomUrl);
                        if (mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text('Surprise avatar assigned! 🎲'),
                              backgroundColor: Color(0xFF6366F1),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.shuffle, size: 16),
                      label: const Text('🎲 Generate Surprise Avatar'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF818CF8),
                        side: const BorderSide(color: Color(0xFF6366F1)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Custom Photo URL Input
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: urlController,
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                          decoration: InputDecoration(
                            hintText: 'Or paste direct image URL (Firebase, Web)...',
                            hintStyle: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 11),
                            filled: true,
                            fillColor: const Color(0xFF0F172A),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFF6366F1)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () async {
                          final text = urlController.text.trim();
                          if (text.isEmpty || !text.startsWith('http')) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(content: Text('Please enter a valid https image link.')),
                            );
                            return;
                          }
                          await FirebaseFirestore.instance.collection('lang_users').doc(uid).set(
                            {'photoUrl': text},
                            SetOptions(merge: true),
                          );
                          await FirebaseAuth.instance.currentUser?.updatePhotoURL(text);
                          if (mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text('Custom photo updated! 📸'),
                                backgroundColor: Color(0xFF10B981),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        child: const Text('Save', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showCoachPickerModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select Default AI Voice Coach',
                    style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: Icon(Icons.close_rounded, color: _textMuted, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Choose your personal coach (Female & Male voices available):',
                style: TextStyle(color: _textSecondary, fontSize: 11),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: CoachPersona.presetCoaches.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final coach = CoachPersona.presetCoaches[index];
                    final isSel = coach.id == _selectedCoachId;
                    return InkWell(
                      onTap: () {
                        final coachId = coach.id;
                        if (Navigator.of(ctx).canPop()) {
                          Navigator.of(ctx).pop();
                        }
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) {
                            setState(() => _selectedCoachId = coachId);
                          }
                        });
                        _savePreferredCoach(coachId);
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSel
                              ? const Color(0xFF6366F1).withOpacity(_isDarkMode ? 0.2 : 0.1)
                              : (_isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC)),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSel ? const Color(0xFF818CF8) : _borderSubtle,
                            width: isSel ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Stack(
                              children: [
                                coach.buildAvatar(radius: 24),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      color: coach.isFemale ? const Color(0xFFEC4899) : const Color(0xFF3B82F6),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      coach.isFemale ? '👩' : '👨',
                                      style: const TextStyle(fontSize: 9),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        coach.name,
                                        style: TextStyle(color: _textPrimary, fontWeight: FontWeight.bold, fontSize: 14),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: coach.isFemale ? const Color(0xFFEC4899).withOpacity(0.2) : const Color(0xFF3B82F6).withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          coach.isFemale ? 'Female Voice' : 'Male Voice',
                                          style: TextStyle(
                                            color: coach.isFemale ? const Color(0xFFF472B6) : const Color(0xFF60A5FA),
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    coach.tagline,
                                    style: TextStyle(color: _textSecondary, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            if (isSel)
                              Container(
                                width: 22,
                                height: 22,
                                decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle),
                                child: const Center(
                                  child: Text('✓', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                                ),
                              )
                            else
                              Text('›', style: TextStyle(color: _textMuted, fontSize: 22)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StudentRankData {
  final String userId;
  final String name;
  final String email;
  final String? photoUrl;
  final int totalMinutes;
  final int averageScore;
  final int callsCount;
  final int streak;
  final String targetLanguage;
  final String countryCode;

  _StudentRankData({
    required this.userId,
    required this.name,
    required this.email,
    this.photoUrl,
    required this.totalMinutes,
    required this.averageScore,
    required this.callsCount,
    required this.streak,
    this.targetLanguage = 'English',
    this.countryCode = 'us',
  });
}

class _UserAgg {
  String name;
  String email;
  int totalSeconds;
  int totalScore;
  int callsCount;
  int weeklyMinutes;
  int streak;
  String? targetLanguage;
  String? countryCode;

  _UserAgg({
    required this.name,
    required this.email,
    this.totalSeconds = 0,
    this.totalScore = 0,
    this.callsCount = 0,
    this.weeklyMinutes = 0,
    this.streak = 1,
    this.targetLanguage,
    this.countryCode,
  });
}
