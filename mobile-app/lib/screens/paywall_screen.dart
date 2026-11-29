import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'terms_policy_screen.dart';
import '../services/subscription_service.dart';
import '../services/auth_session_service.dart';

class PaywallScreen extends StatefulWidget {
  final bool isDismissible;

  const PaywallScreen({
    super.key,
    this.isDismissible = true,
  });

  static Future<bool?> show(BuildContext context, {bool isDismissible = true}) {
    return Navigator.of(context).push<bool>(
      PageRouteBuilder(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (context, animation, secondaryAnimation) => PaywallScreen(
          isDismissible: isDismissible,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(0.0, 1.0);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;
          final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(position: animation.drive(tween), child: child);
        },
      ),
    );
  }

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  // 0: Weekly, 1: Monthly, 2: Yearly
  int _selectedTierIndex = 0;
  bool _isProcessing = false;

  // Defaults fallback
  int _trialDays = 3;
  String _weeklyPrice = '\$9.99';
  String _monthlyPrice = '\$19.99';
  String _yearlyPrice = '\$39.99';
  String _yearlySavings = 'Save 92%';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgGradientColors = isDark
        ? const [
            Color(0xFF090E1E),
            Color(0xFF0F1733),
            Color(0xFF0B1124),
            Color(0xFF070B16),
          ]
        : const [
            Color(0xFFDCE7FE),
            Color(0xFFEDF2FF),
            Color(0xFFF8FAFC),
            Colors.white,
          ];

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF070B16) : const Color(0xFFF8FAFC),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('lang_settings')
            .doc('subscription_plans')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasData && snapshot.data != null && snapshot.data!.exists) {
            final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};
            _trialDays = (data['trialDays'] is num) ? (data['trialDays'] as num).toInt() : 3;
            if (data['weeklyPrice'] != null) _weeklyPrice = data['weeklyPrice'].toString();
            if (data['monthlyPrice'] != null) _monthlyPrice = data['monthlyPrice'].toString();
            if (data['yearlyPrice'] != null) _yearlyPrice = data['yearlyPrice'].toString();
            if (data['yearlySavings'] != null) _yearlySavings = data['yearlySavings'].toString();
          }

          return Stack(
            children: [
              // 1. Soft Ambient Studio Background
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: bgGradientColors,
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.28, 0.58, 1.0],
                  ),
                ),
              ),

              // Decorative ambient glow orbs
              Positioned(
                top: -60,
                right: -50,
                child: Container(
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF6366F1).withValues(alpha: isDark ? 0.25 : 0.16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // 2. Main Scrollable Content
              SafeArea(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Top Action Bar (Close & Restore)
                      _buildTopBar(isDark),

                      const SizedBox(height: 12),

                      // Custom 3D AI Studio Hero Banner
                      _buildProHeroBanner(isDark),

                      const SizedBox(height: 16),

                      // Pro Membership Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF4F46E5).withValues(alpha: 0.28),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.auto_awesome_rounded, color: Color(0xFFFDE047), size: 14),
                            SizedBox(width: 6),
                            Text(
                              'SPEAKFLOW PRO',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Main Bold Headline
                      Text(
                        'Unlock Full Access',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.6,
                          height: 1.15,
                        ),
                      ),

                      const SizedBox(height: 6),

                      // Subtitle
                      Text(
                        'Master any of 20 languages with 24/7 AI voice coaches',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : const Color(0xFF475569).withValues(alpha: 0.92),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Feature Highlights Bento Card
                      _buildFeatureBullets(isDark),

                      const SizedBox(height: 22),

                      // Subscription Tiers (Weekly with Trial, Monthly, Yearly)
                      _buildTierCards(isDark),

                      const SizedBox(height: 18),

                      // Big Gradient Primary CTA Button
                      _buildStartButton(),

                      const SizedBox(height: 10),

                      // Auto-renewal reassurance
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            size: 14,
                            color: isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Auto-renewable â€¢ Cancel anytime with 1 tap',
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Bottom Legal Fine Print
                      _buildLegalDisclaimer(isDark),
                    ],
                  ),
                ),
              ),

              // Processing overlay
              if (_isProcessing)
                Container(
                  color: Colors.black45,
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF6366F1),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // -------------------------------------------------------------
  // TOP ACTION BAR
  // -------------------------------------------------------------
  Widget _buildTopBar(bool isDark) {
    final pillColor = isDark
        ? Colors.white.withValues(alpha: 0.1)
        : Colors.white.withValues(alpha: 0.9);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : const Color(0xFFE2E8F0);
    final textColor = isDark ? Colors.white70 : const Color(0xFF475569);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (widget.isDismissible)
          GestureDetector(
            onTap: () => Navigator.of(context).pop(false),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: pillColor,
                shape: BoxShape.circle,
                border: Border.all(color: borderColor),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.close_rounded,
                color: textColor,
                size: 20,
              ),
            ),
          )
        else
          const SizedBox(width: 36),
        GestureDetector(
          onTap: _restorePurchases,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: pillColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              'Restore',
              style: TextStyle(
                color: textColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // PRO STUDIO 3D HERO BANNER
  // -------------------------------------------------------------
  Widget _buildProHeroBanner(bool isDark) {
    return Container(
      width: double.infinity,
      height: 196,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: const Color(0xFF6366F1).withValues(alpha: isDark ? 0.5 : 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4F46E5).withValues(alpha: isDark ? 0.36 : 0.24),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Generated 3D AI Voice Studio Artwork
            Image.asset(
              'assets/images/paywall_pro_hero.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (ctx, err, stack) {
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF131836), Color(0xFF252E6E)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.graphic_eq_rounded,
                      size: 64,
                      color: Color(0xFF818CF8),
                    ),
                  ),
                );
              },
            ),

            // Subtle bottom contrast gradient for pill legibility
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      const Color(0xFF0B1026).withValues(alpha: 0.75),
                    ],
                    begin: Alignment.center,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            // Top-right Neural Speed Badge
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bolt_rounded, color: Color(0xFF34D399), size: 13),
                    SizedBox(width: 4),
                    Text(
                      'Hybrid AI Studio',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom-left Live Voice Pill
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 3.5,
                          backgroundColor: Color(0xFF34D399),
                        ),
                        SizedBox(width: 6),
                        Text(
                          '8 AI Coaches â€¢ 20 Languages',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF34D399).withValues(alpha: 0.5)),
                    ),
                    child: const Text(
                      'HD Voice',
                      style: TextStyle(
                        color: Color(0xFFA7F3D0),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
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
  // FEATURE HIGHLIGHTS BENTO CARD
  // -------------------------------------------------------------
  Widget _buildFeatureBullets(bool isDark) {
    final features = [
      (
        icon: Icons.mic_rounded,
        color: const Color(0xFF4F46E5),
        title: 'Unlimited Learning with AI',
        desc: 'Real-time voice conversations & roleplays 24/7',
      ),
      (
        icon: Icons.auto_fix_high_rounded,
        color: const Color(0xFF10B981),
        title: 'Instant Speaking Analysis',
        desc: 'Live grammar fixes & repeat-until-fluent drills',
      ),
      (
        icon: Icons.route_rounded,
        color: const Color(0xFF8B5CF6),
        title: 'Your Unique Study Plan',
        desc: 'Adaptive scenarios across 8 real-life categories',
      ),
      (
        icon: Icons.insights_rounded,
        color: const Color(0xFFF59E0B),
        title: 'Track Your Daily Progress',
        desc: 'XP streaks, CEFR ratings & fluency scorecards',
      ),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF111830).withValues(alpha: 0.88) : Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : const Color(0xFF4F46E5).withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: List.generate(features.length, (i) {
          final item = features[i];
          return Padding(
            padding: EdgeInsets.only(bottom: i == features.length - 1 ? 0 : 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: item.color.withValues(alpha: isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    item.icon,
                    color: isDark ? item.color.withValues(alpha: 0.95) : item.color,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        item.desc,
                        style: TextStyle(
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.check_circle_rounded,
                  color: const Color(0xFF10B981).withValues(alpha: 0.9),
                  size: 18,
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // -------------------------------------------------------------
  // TIER SELECTION CARDS
  // -------------------------------------------------------------
  Widget _buildTierCards(bool isDark) {
    return Column(
      children: [
        // 1. Weekly Card (With Free Trial)
        _buildTierOptionCard(
          index: 0,
          isDark: isDark,
          title: 'Weekly',
          subtitle: '$_trialDays-day free trial, then USD $_weeklyPrice/week',
          badgeText: 'No payment now',
          badgeColor: const Color(0xFF10B981),
        ),

        const SizedBox(height: 12),

        // 2. Monthly Card
        _buildTierOptionCard(
          index: 1,
          isDark: isDark,
          title: 'Monthly',
          subtitle: 'USD $_monthlyPrice/month',
          badgeText: 'Popular',
          badgeColor: const Color(0xFF6366F1),
        ),

        const SizedBox(height: 12),

        // 3. Yearly Card (With Big Savings)
        _buildTierOptionCard(
          index: 2,
          isDark: isDark,
          title: 'Yearly',
          subtitle: 'USD $_yearlyPrice/year',
          badgeText: 'Best Value â€¢ $_yearlySavings',
          badgeColor: const Color(0xFF10B981),
        ),
      ],
    );
  }

  Widget _buildTierOptionCard({
    required int index,
    required bool isDark,
    required String title,
    required String subtitle,
    required String badgeText,
    required Color badgeColor,
  }) {
    final isSelected = _selectedTierIndex == index;
    final cardSurface = isSelected
        ? (isDark ? const Color(0xFF18224A) : const Color(0xFFF3F6FF))
        : (isDark ? const Color(0xFF111830) : Colors.white);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: () {
            setState(() {
              _selectedTierIndex = index;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              color: cardSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF6366F1)
                    : (isDark ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFE2E8F0)),
                width: isSelected ? 2.0 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? const Color(0xFF4F46E5).withValues(alpha: isDark ? 0.28 : 0.14)
                      : Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                  blurRadius: isSelected ? 16 : 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                // Radio indicator
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: isSelected
                        ? const LinearGradient(
                            colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                          )
                        : null,
                    color: isSelected
                        ? null
                        : (isDark ? Colors.white.withValues(alpha: 0.12) : const Color(0xFFE2E8F0)),
                  ),
                  child: isSelected
                      ? const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 16,
                        )
                      : null,
                ),
                const SizedBox(width: 14),

                // Title & Price subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // Savings / Popular pill
                if (index != 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: isDark ? 0.2 : 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: badgeColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        color: isDark ? badgeColor.withValues(alpha: 0.95) : badgeColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // Floating "No payment now" badge on top right for Weekly Trial
        if (index == 0)
          Positioned(
            top: -10,
            right: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF10B981), Color(0xFF059669)],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF10B981).withValues(alpha: 0.38),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_rounded, color: Colors.white, size: 12),
                  SizedBox(width: 4),
                  Text(
                    'No payment now',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // -------------------------------------------------------------
  // CTA BUTTON
  // -------------------------------------------------------------
  Widget _buildStartButton() {
    final isTrial = _selectedTierIndex == 0;
    final btnText = isTrial ? 'Start $_trialDays-Day Free Trial' : 'Unlock Full Access';

    return Container(
      width: double.infinity,
      height: 58,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4F46E5), Color(0xFF6366F1), Color(0xFF7C3AED)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4F46E5).withValues(alpha: 0.42),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _isProcessing ? null : _handleSubscribe,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  btnText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // LEGAL DISCLAIMER
  // -------------------------------------------------------------
  Widget _buildLegalDisclaimer(bool isDark) {
    String currentPriceText = 'USD $_weeklyPrice/week after $_trialDays days free trial';
    if (_selectedTierIndex == 1) currentPriceText = 'USD $_monthlyPrice/month';
    if (_selectedTierIndex == 2) currentPriceText = 'USD $_yearlyPrice/year';

    final linkColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final bodyColor = isDark
        ? const Color(0xFF64748B)
        : const Color(0xFF94A3B8).withValues(alpha: 0.9);

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: () => _openLegalDocs(0),
              child: Text(
                'Terms of Service',
                style: TextStyle(
                  color: linkColor,
                  fontSize: 11,
                  decoration: TextDecoration.underline,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              ' & ',
              style: TextStyle(color: bodyColor, fontSize: 11),
            ),
            GestureDetector(
              onTap: () => _openLegalDocs(1),
              child: Text(
                'Privacy Policy',
                style: TextStyle(
                  color: linkColor,
                  fontSize: 11,
                  decoration: TextDecoration.underline,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Please note: Your Google Play account payment method will automatically be charged $currentPriceText. Cancel your subscription at least 24 hours before the current subscription period ends to avoid being charged for a new period. Manage or cancel subscriptions anytime in Google Play Store settings.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: bodyColor,
            fontSize: 10,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  void _openLegalDocs(int tabIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TermsAndPrivacyScreen(initialTabIndex: tabIndex),
      ),
    );
  }

  // -------------------------------------------------------------
  // RESTORE PURCHASES
  // -------------------------------------------------------------
  Future<void> _restorePurchases() async {
    setState(() => _isProcessing = true);
    final restored = await SubscriptionService.instance.restorePurchases();
    if (!mounted) return;
    setState(() => _isProcessing = false);

    if (restored) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your Pro subscription was successfully restored! ðŸŽ‰'),
          backgroundColor: Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No active Google Play subscriptions found for this account.'),
        backgroundColor: Color(0xFF64748B),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // -------------------------------------------------------------
  // HANDLE SUBSCRIBE / FREE TRIAL ACTIVATION
  // -------------------------------------------------------------
  Future<void> _handleSubscribe() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      try {
        user = await AuthSessionService.restoreOrEnsureSession();
      } catch (_) {}
    }
    if (!mounted) return;
    if (user == null && !AuthSessionService.isDemoVip) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in first to activate your free trial.'),
          backgroundColor: Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final tierName = _selectedTierIndex == 0
          ? 'Weekly Pro Trial'
          : (_selectedTierIndex == 1 ? 'Monthly Pro Pass' : 'Yearly VIP Pass');
      final trialDays = _selectedTierIndex == 0 ? _trialDays : 0;

      // Call SubscriptionService (handles both real Play Billing via RevenueCat and fallback simulation)
      final success = await SubscriptionService.instance.purchaseTier(
        tierIndex: _selectedTierIndex,
        trialDays: trialDays,
      );

      if (!mounted) return;
      setState(() => _isProcessing = false);

      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not complete purchase. Please try again.'),
            backgroundColor: Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      // Show celebratory dialog
      final isDark = Theme.of(context).brightness == Brightness.dark;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) {
          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF111830) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF10B981).withValues(alpha: 0.2)
                        : const Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text('ðŸŽ‰', style: TextStyle(fontSize: 32)),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Welcome to Pro!',
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _selectedTierIndex == 0
                      ? 'Your $_trialDays-day free trial has been activated! Enjoy unlimited AI conversations.'
                      : 'Your $tierName is now active! All conversation topics & coaches are unlocked.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4F46E5),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text(
                      'Let\'s Start Speaking',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error activating plan: $e'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }
}

