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
  bool _userPickedTier = false;
  bool _isProcessing = false;

  // Defaults fallback
  int _trialDays = 3;
  String _weeklyPrice = '\$1.99';
  String _monthlyPrice = '\$3.99';
  String _yearlyPrice = '\$39.00';
  String _yearlySavings = 'Save 92%';

  int _resolveActiveTierIndex(Map<String, dynamic>? userData) {
    if (userData == null) return -1;
    final tierCode = (userData['subscriptionTier'] ?? '').toString().trim().toLowerCase();
    if (tierCode == 'yearly') return 2;
    if (tierCode == 'monthly') return 1;
    if (tierCode == 'weekly') return 0;
    final planName = (userData['vipPackageName'] ?? userData['subscriptionPlan'] ?? '').toString().toLowerCase();
    if (planName.contains('year')) return 2;
    if (planName.contains('month')) return 1;
    if (planName.contains('week')) return 0;
    return -1;
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final Stream<DocumentSnapshot?> userStream = currentUser != null
        ? FirebaseFirestore.instance.collection('lang_users').doc(currentUser.uid).snapshots()
        : const Stream<DocumentSnapshot?>.empty();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FF),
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

          return StreamBuilder<DocumentSnapshot?>(
            stream: userStream,
            builder: (context, userSnap) {
              final userData = (userSnap.hasData && userSnap.data != null && userSnap.data!.exists)
                  ? (userSnap.data!.data() as Map<String, dynamic>? ?? {})
                  : <String, dynamic>{};
              final localTier = (AuthSessionService.savedActiveTier ?? '').trim().toLowerCase();
              final tierRaw = (userData['subscriptionTier'] ?? localTier).toString().trim().toLowerCase();
              final bool isCurrentPro = userData['isVipMonthly'] == true ||
                  userData['isVip'] == true ||
                  AuthSessionService.isDemoVip ||
                  (tierRaw.isNotEmpty && tierRaw != 'free');
              final int activeTierIdx = isCurrentPro
                  ? _resolveActiveTierIndex({
                      ...userData,
                      if ((userData['subscriptionTier'] ?? '').toString().isEmpty && localTier.isNotEmpty)
                        'subscriptionTier': localTier,
                      if ((userData['vipPackageName'] ?? '').toString().isEmpty &&
                          AuthSessionService.savedActivePlan != null)
                        'vipPackageName': AuthSessionService.savedActivePlan,
                    })
                  : -1;
              final String activePlanName = (userData['vipPackageName'] ??
                      userData['subscriptionPlan'] ??
                      AuthSessionService.savedActivePlan ??
                      (activeTierIdx == 2
                          ? 'Yearly VIP Pass'
                          : activeTierIdx == 1
                              ? 'Monthly Pro Pass'
                              : activeTierIdx == 0
                                  ? 'Weekly Pro Trial'
                                  : 'SpeakFlow Pro'))
                  .toString();

              if (isCurrentPro && activeTierIdx >= 0 && !_userPickedTier) {
                _selectedTierIndex = activeTierIdx;
              }

              return Stack(
                children: [
                  // 1. Bright Airy Light Studio Gradient Background
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFFDCE8FF),
                          Color(0xFFECF2FF),
                          Color(0xFFF8FAFC),
                          Colors.white,
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.30, 0.62, 1.0],
                      ),
                    ),
                  ),

                  // Subtle top-right pastel indigo ambient halo
                  Positioned(
                    top: -50,
                    right: -40,
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFF6366F1).withValues(alpha: 0.14),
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
                          _buildTopBar(),

                          const SizedBox(height: 12),

                          // Custom Light-Theme Learner & Robot Coach 3D Artwork
                          _buildProHeroBanner(),

                          const SizedBox(height: 16),

                          // Pro Membership Badge (Reflects Active Pro Status cleanly)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isCurrentPro
                                    ? const [Color(0xFF10B981), Color(0xFF059669)]
                                    : const [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: (isCurrentPro
                                          ? const Color(0xFF10B981)
                                          : const Color(0xFF4F46E5))
                                      .withValues(alpha: 0.25),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isCurrentPro
                                      ? Icons.verified_rounded
                                      : Icons.auto_awesome_rounded,
                                  color: isCurrentPro ? Colors.white : const Color(0xFFFDE047),
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isCurrentPro ? 'ACTIVE PRO MEMBER' : 'SPEAKFLOW PRO',
                                  style: const TextStyle(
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
                            isCurrentPro ? 'Your Active Pro Plan' : 'Unlock Full Access',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.6,
                              height: 1.15,
                            ),
                          ),

                          const SizedBox(height: 6),

                          // Subtitle / Active Plan Summary
                          Text(
                            isCurrentPro
                                ? 'Current Package: $activePlanName \u2022 Unlimited Access'
                                : 'Learn anytime and anywhere at your own pace',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isCurrentPro
                                  ? const Color(0xFF059669)
                                  : const Color(0xFF475569),
                              fontSize: 13.5,
                              fontWeight: isCurrentPro ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),

                          const SizedBox(height: 18),

                          // Clean White Feature Highlights Bento Card
                          _buildFeatureBullets(),

                          const SizedBox(height: 22),

                          // High-Contrast Subscription Tier Cards with Clear Pricing + Current Plan indicator
                          _buildTierCards(activeTierIdx: activeTierIdx),

                          const SizedBox(height: 18),

                          // Big Gradient Primary CTA Button
                          _buildStartButton(
                            isCurrentPro: isCurrentPro,
                            activeTierIdx: activeTierIdx,
                          ),

                          const SizedBox(height: 10),

                          // Auto-renewal reassurance
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                size: 14,
                                color: Color(0xFF059669),
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Auto-renewable \u2022 Cancel anytime',
                                style: TextStyle(
                                  color: Color(0xFF475569),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 14),

                          // Bottom Legal Fine Print
                          _buildLegalDisclaimer(),
                        ],
                      ),
                    ),
                  ),

                  // Processing overlay
                  if (_isProcessing)
                    Container(
                      color: Colors.black38,
                      child: const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF4F46E5),
                        ),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  // -------------------------------------------------------------
  // TOP ACTION BAR
  // -------------------------------------------------------------
  Widget _buildTopBar() {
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
                color: Colors.white.withValues(alpha: 0.94),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.close_rounded,
                color: Color(0xFF334155),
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
              color: Colors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Text(
              'Restore',
              style: TextStyle(
                color: Color(0xFF334155),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // LIGHT-THEME HERO BANNER (LEARNER + ROBOT COACH)
  // -------------------------------------------------------------
  Widget _buildProHeroBanner() {
    return Container(
      width: double.infinity,
      height: 204,
      decoration: BoxDecoration(
        color: const Color(0xFFE8F0FE),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: Colors.white,
          width: 2.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4F46E5).withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Generated Learner & AI Robot 3D Light Illustration
            Image.asset(
              'assets/images/paywall_pro_hero.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (ctx, err, stack) {
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFDCE8FF), Color(0xFFF3F7FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.graphic_eq_rounded,
                      size: 64,
                      color: Color(0xFF4F46E5),
                    ),
                  ),
                );
              },
            ),

            // Soft bottom pearl gradient only along the lower edge for crisp badge readability
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 62,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      const Color(0xFF0F172A).withValues(alpha: 0.28),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            // Bottom Floating Frosted Pills (Crisp UTF-8 Bullet + High Contrast)
            Positioned(
              left: 12,
              right: 12,
              bottom: 10,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 3.5,
                          backgroundColor: Color(0xFF10B981),
                        ),
                        SizedBox(width: 6),
                        Text(
                          '8 AI Coaches \u2022 20 Languages',
                          style: TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5).withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF10B981).withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bolt_rounded, color: Color(0xFF059669), size: 13),
                        SizedBox(width: 3),
                        Text(
                          'HD Voice AI',
                          style: TextStyle(
                            color: Color(0xFF065F46),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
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
  // FEATURE HIGHLIGHTS BENTO CARD (CLEAN LIGHT SURFACE)
  // -------------------------------------------------------------
  Widget _buildFeatureBullets() {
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4F46E5).withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: List.generate(features.length, (i) {
          final item = features[i];
          return Padding(
            padding: EdgeInsets.only(bottom: i == features.length - 1 ? 0 : 11),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: item.color.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    item.icon,
                    color: item.color,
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
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        item.desc,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF10B981),
                  size: 19,
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // -------------------------------------------------------------
  // TIER SELECTION CARDS (HIGH-CONTRAST LIGHT MODE + BOLD PRICES)
  // -------------------------------------------------------------
  Widget _buildTierCards({int activeTierIdx = -1}) {
    return Column(
      children: [
        // 1. Weekly Card (With Free Trial)
        _buildTierOptionCard(
          index: 0,
          activeTierIdx: activeTierIdx,
          title: 'Weekly',
          subtitle: activeTierIdx == 0
              ? 'Your current Weekly Pro membership'
              : '$_trialDays-day free trial, then auto-renews',
          priceText: _weeklyPrice,
          periodText: '/ week',
          badgeText: 'No payment now',
          badgeColor: const Color(0xFF10B981),
          floatingTopBadge: true,
        ),

        const SizedBox(height: 12),

        // 2. Monthly Card
        _buildTierOptionCard(
          index: 1,
          activeTierIdx: activeTierIdx,
          title: 'Monthly',
          subtitle: activeTierIdx == 1
              ? 'Your current Monthly Pro membership'
              : 'Full unlimited access billed monthly',
          priceText: _monthlyPrice,
          periodText: '/ month',
          badgeText: 'Popular',
          badgeColor: const Color(0xFF4F46E5),
          floatingTopBadge: false,
        ),

        const SizedBox(height: 12),

        // 3. Yearly Card (With Big Savings)
        _buildTierOptionCard(
          index: 2,
          activeTierIdx: activeTierIdx,
          title: 'Yearly',
          subtitle: activeTierIdx == 2
              ? 'Your current Yearly VIP membership'
              : 'Best value \u2022 Full year Pro access',
          priceText: _yearlyPrice,
          periodText: '/ year',
          badgeText: _yearlySavings,
          badgeColor: const Color(0xFF059669),
          floatingTopBadge: false,
        ),
      ],
    );
  }

  Widget _buildTierOptionCard({
    required int index,
    required int activeTierIdx,
    required String title,
    required String subtitle,
    required String priceText,
    required String periodText,
    required String badgeText,
    required Color badgeColor,
    required bool floatingTopBadge,
  }) {
    final isSelected = _selectedTierIndex == index;
    final isCurrentPlan = activeTierIdx == index;
    final showTopFloating = isCurrentPlan || (floatingTopBadge && activeTierIdx == -1);
    final activeColor = isCurrentPlan ? const Color(0xFF10B981) : const Color(0xFF4F46E5);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: () {
            setState(() {
              _userPickedTier = true;
              _selectedTierIndex = index;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              color: isCurrentPlan
                  ? const Color(0xFFECFDF5)
                  : (isSelected ? const Color(0xFFF0F4FF) : Colors.white),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected
                    ? activeColor
                    : (isCurrentPlan ? const Color(0xFF10B981) : const Color(0xFFE2E8F0)),
                width: (isSelected || isCurrentPlan) ? 2.2 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isSelected || isCurrentPlan)
                      ? activeColor.withValues(alpha: 0.14)
                      : Colors.black.withValues(alpha: 0.04),
                  blurRadius: (isSelected || isCurrentPlan) ? 16 : 8,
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
                    gradient: (isSelected || isCurrentPlan)
                        ? LinearGradient(
                            colors: isCurrentPlan
                                ? const [Color(0xFF10B981), Color(0xFF059669)]
                                : const [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                          )
                        : null,
                    color: (isSelected || isCurrentPlan) ? null : const Color(0xFFE2E8F0),
                  ),
                  child: (isSelected || isCurrentPlan)
                      ? const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 16,
                        )
                      : null,
                ),
                const SizedBox(width: 12),

                // Plan Name & Sub-label + Inline Pill for Monthly/Yearly
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (!floatingTopBadge && !isCurrentPlan) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: badgeColor.withValues(alpha: 0.30),
                                ),
                              ),
                              child: Text(
                                badgeText,
                                style: TextStyle(
                                  color: badgeColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: isCurrentPlan ? const Color(0xFF047857) : const Color(0xFF475569),
                          fontSize: 12,
                          fontWeight: isCurrentPlan ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 10),

                // Prominent Right-Aligned High-Contrast Price Display
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      priceText,
                      style: TextStyle(
                        color: isCurrentPlan
                            ? const Color(0xFF059669)
                            : (isSelected ? const Color(0xFF4338CA) : const Color(0xFF0F172A)),
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      periodText,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Floating "Active Plan" or "No payment now" badge on top right
        if (showTopFloating)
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
                    color: const Color(0xFF10B981).withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isCurrentPlan ? Icons.verified_rounded : Icons.check_rounded,
                    color: Colors.white,
                    size: 12,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    isCurrentPlan ? 'Active Plan' : 'No payment now',
                    style: const TextStyle(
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
  Widget _buildStartButton({bool isCurrentPro = false, int activeTierIdx = -1}) {
    final bool isViewingCurrentPlan = isCurrentPro && _selectedTierIndex == activeTierIdx;
    final String btnText;
    if (isViewingCurrentPlan) {
      btnText = 'Current Plan Active \u2022 Continue';
    } else if (isCurrentPro) {
      btnText = _selectedTierIndex == 2
          ? 'Switch to Yearly VIP'
          : (_selectedTierIndex == 1 ? 'Switch to Monthly Pro' : 'Switch to Weekly Plan');
    } else {
      final isTrial = _selectedTierIndex == 0;
      btnText = isTrial ? 'Start $_trialDays-Day Free Trial' : 'Unlock Full Access';
    }

    return Container(
      width: double.infinity,
      height: 58,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isViewingCurrentPlan
              ? const [Color(0xFF10B981), Color(0xFF059669)]
              : const [Color(0xFF4F46E5), Color(0xFF6366F1), Color(0xFF7C3AED)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isViewingCurrentPlan ? const Color(0xFF10B981) : const Color(0xFF4F46E5))
                .withValues(alpha: 0.38),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _isProcessing
              ? null
              : (isViewingCurrentPlan ? () => Navigator.of(context).pop(true) : _handleSubscribe),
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
                Icon(
                  isViewingCurrentPlan ? Icons.check_circle_rounded : Icons.arrow_forward_rounded,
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
  Widget _buildLegalDisclaimer() {
    String currentPriceText = 'USD $_weeklyPrice/week after $_trialDays days free trial';
    if (_selectedTierIndex == 1) currentPriceText = 'USD $_monthlyPrice/month';
    if (_selectedTierIndex == 2) currentPriceText = 'USD $_yearlyPrice/year';

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: () => _openLegalDocs(0),
              child: const Text(
                'Terms of Service',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 11,
                  decoration: TextDecoration.underline,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Text(
              ' & ',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
            ),
            GestureDetector(
              onTap: () => _openLegalDocs(1),
              child: const Text(
                'Privacy Policy',
                style: TextStyle(
                  color: Color(0xFF64748B),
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
            color: const Color(0xFF64748B).withValues(alpha: 0.85),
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
          content: Text('Your Pro subscription was successfully restored! \u{1F389}'),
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
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text('\u{1F389}', style: TextStyle(fontSize: 32)),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Welcome to Pro!',
                  style: TextStyle(
                    color: Color(0xFF0F172A),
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
                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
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
