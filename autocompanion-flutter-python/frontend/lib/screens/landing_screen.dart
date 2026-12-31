import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/templates.dart';
import '../theme.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({
    super.key,
    required this.onSignIn,
    required this.signingIn,
    this.error,
  });

  final VoidCallback onSignIn;
  final bool signingIn;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: CockpitColors.pageGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: CockpitColors.bgHeader,
          elevation: 0,
          scrolledUnderElevation: 0,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: CockpitColors.border),
          ),
          title: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: CockpitColors.mint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.directions_car_rounded, color: CockpitColors.mintInk, size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                'AutoCompanion',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: CockpitColors.bright,
                ),
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: FilledButton(
                onPressed: signingIn ? null : onSignIn,
                style: FilledButton.styleFrom(
                  backgroundColor: CockpitColors.mint,
                  foregroundColor: CockpitColors.mintInk,
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                child: Text(signingIn ? 'Signing in...' : 'Sign In'),
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero
                  Wrap(
                    spacing: 28,
                    runSpacing: 24,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 540),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Every route planned,\nevery document ready.',
                              style: GoogleFonts.outfit(
                                fontSize: 40,
                                height: 1.08,
                                fontWeight: FontWeight.w700,
                                color: CockpitColors.bright,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'AutoCompanion pairs AI-generated day-by-day road trip itineraries with a private vehicle and travel document vault that extracts dates and flags upcoming expiries.',
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.55,
                                color: CockpitColors.softText,
                              ),
                            ),
                            const SizedBox(height: 22),
                            FilledButton.icon(
                              onPressed: signingIn ? null : onSignIn,
                              style: FilledButton.styleFrom(
                                backgroundColor: CockpitColors.mint,
                                foregroundColor: CockpitColors.mintInk,
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                                shape: const StadiumBorder(),
                              ),
                              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                              label: Text(
                                signingIn ? 'Connecting account...' : 'Continue with Google',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                            ),
                            if (error != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: cockpitGradientDecoration(
                                  CockpitColors.gradRose,
                                  borderColor: CockpitColors.rose.withOpacity(0.4),
                                  radius: 12,
                                ),
                                child: Text(
                                  error!,
                                  style: const TextStyle(color: CockpitColors.roseText, fontSize: 13),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Container(
                        constraints: const BoxConstraints(maxWidth: 560, minHeight: 240),
                        padding: const EdgeInsets.all(24),
                        decoration: cockpitGradientDecoration(CockpitColors.gradObsidian),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              'EV, Hybrid & Multi-Day Road Trips',
                              style: monoStyle(size: 12, color: CockpitColors.mint),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Built around charging legs, budget tracking, and compliance checklists',
                              style: GoogleFonts.outfit(
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                color: CockpitColors.bright,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 44),
                  // 3 Gradient Feature Cards
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth > 760 ? 3 : 1;
                      final cards = [
                        _FeatureCard(
                          gradient: CockpitColors.gradEmerald,
                          borderColor: CockpitColors.emerald.withOpacity(0.3),
                          iconBg: CockpitColors.mint,
                          iconInk: CockpitColors.mintInk,
                          icon: Icons.route_rounded,
                          title: 'AI Itinerary Generator',
                          body:
                              'Generate day-by-day driving legs, EV charging or fuel stops, realistic budget splits, and tailored packing checklists in seconds.',
                        ),
                        _FeatureCard(
                          gradient: CockpitColors.gradCyan,
                          borderColor: CockpitColors.cyan.withOpacity(0.3),
                          iconBg: CockpitColors.cyan,
                          iconInk: CockpitColors.cyanInk,
                          icon: Icons.document_scanner_rounded,
                          title: 'Smart Document Scanning',
                          body:
                              'Upload photos or PDFs of registrations, licenses, insurance policies, or bookings to extract key fields and expiry dates automatically.',
                        ),
                        _FeatureCard(
                          gradient: CockpitColors.gradRose,
                          borderColor: CockpitColors.rose.withOpacity(0.3),
                          iconBg: CockpitColors.roseText,
                          iconInk: CockpitColors.roseDeep,
                          icon: Icons.verified_user_rounded,
                          title: 'Private Cloud Vault',
                          body:
                              'Sign in securely with Google to save your itineraries and document metadata privately across desktop, tablet, and mobile devices.',
                        ),
                      ];
                      if (cols == 3) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (int i = 0; i < cards.length; i++) ...[
                              Expanded(child: cards[i]),
                              if (i < cards.length - 1) const SizedBox(width: 18),
                            ],
                          ],
                        );
                      }
                      return Column(
                        children: [
                          for (final card in cards) ...[
                            card,
                            const SizedBox(height: 14),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 44),
                  Text(
                    'Sample routes to launch from',
                    style: GoogleFonts.outfit(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: CockpitColors.bright,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Sign in to customize any template with your own vehicle mode, dates, and budget.',
                    style: TextStyle(fontSize: 14, color: CockpitColors.muted),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      for (final tpl in routeTemplates)
                        Container(
                          width: 360,
                          padding: const EdgeInsets.all(20),
                          decoration: cockpitCardDecoration(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(tpl.distance, style: monoStyle(color: CockpitColors.mint)),
                                  Text(tpl.daysLabel, style: monoStyle(color: CockpitColors.cyan)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                tpl.title,
                                style: GoogleFonts.outfit(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: CockpitColors.bright,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                tpl.subtitle,
                                style: const TextStyle(fontSize: 13, color: CockpitColors.muted),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                tpl.draft.vehicleMode,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: CockpitColors.emerald,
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
          ),
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.gradient,
    required this.borderColor,
    required this.iconBg,
    required this.iconInk,
    required this.icon,
    required this.title,
    required this.body,
  });

  final Gradient gradient;
  final Color borderColor;
  final Color iconBg;
  final Color iconInk;
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: cockpitGradientDecoration(gradient, borderColor: borderColor),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: iconInk, size: 20),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: GoogleFonts.outfit(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: CockpitColors.bright,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(fontSize: 13.5, height: 1.5, color: CockpitColors.bright.withOpacity(0.88)),
          ),
        ],
      ),
    );
  }
}
