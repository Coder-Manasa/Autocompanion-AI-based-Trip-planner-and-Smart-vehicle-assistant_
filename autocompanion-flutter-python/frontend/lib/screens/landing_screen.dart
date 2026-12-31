import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/templates.dart';
import '../theme.dart';
import '../widgets/cockpit_graphics.dart';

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
    return MovingAmbientBackdrop(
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
                child: const Icon(Icons.directions_car_rounded,
                    color: CockpitColors.mintInk, size: 18),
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
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Split Hero with Real Scenic Photo + Animated Route Overlay + Compass
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 900;
                      final leftColumn = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text.rich(
                            TextSpan(
                              style: GoogleFonts.outfit(
                                fontSize: wide ? 46 : 36,
                                height: 1.08,
                                fontWeight: FontWeight.w700,
                                color: CockpitColors.bright,
                              ),
                              children: const [
                                TextSpan(text: 'Every route planned,\n'),
                                TextSpan(
                                  text: 'every document ready.',
                                  style: TextStyle(color: CockpitColors.mint),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'AutoCompanion pairs AI-generated day-by-day road trip itineraries with a private vehicle and travel document vault that extracts dates and flags upcoming expiries.',
                            style: TextStyle(
                              fontSize: 15.5,
                              height: 1.55,
                              color: CockpitColors.softText,
                            ),
                          ),
                          const SizedBox(height: 24),
                          FilledButton.icon(
                            onPressed: signingIn ? null : onSignIn,
                            style: FilledButton.styleFrom(
                              backgroundColor: CockpitColors.mint,
                              foregroundColor: CockpitColors.mintInk,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
                              shape: const StadiumBorder(),
                            ),
                            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                            label: Text(
                              signingIn ? 'Connecting account...' : 'Continue with Google',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 14),
                            ),
                          ),
                          if (error != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: cockpitGradientDecoration(
                                CockpitColors.gradRose,
                                borderColor: CockpitColors.rose.withValues(alpha: 0.4),
                                radius: 12,
                              ),
                              child: Text(
                                error!,
                                style: const TextStyle(
                                    color: CockpitColors.roseText, fontSize: 13),
                              ),
                            ),
                          ],
                        ],
                      );

                      final heroVisual = ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          height: wide ? 410 : 300,
                          decoration: BoxDecoration(
                            border: Border.all(color: CockpitColors.border),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(heroImageAsset, fit: BoxFit.cover),
                              Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      Color(0xE800110C),
                                      Color(0x5500110C),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                              const Positioned(
                                top: 18,
                                left: 18,
                                child: CompassOrbitGraphic(size: 74),
                              ),
                              if (wide && constraints.maxWidth >= 980)
                                const Positioned(
                                  top: 14,
                                  right: 14,
                                  width: 210,
                                  child: CockpitRouteCanvas(
                                    originLabel: '',
                                    destinationLabel: '',
                                    height: 86,
                                    showBackground: false,
                                  ),
                                ),
                              Positioned(
                                bottom: 22,
                                left: 22,
                                right: 22,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'EV, Hybrid & Multi-Day Road Trips',
                                      style: monoStyle(size: 12, color: CockpitColors.mint),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Built around charging legs, budget tracking, and compliance checklists',
                                      style: GoogleFonts.outfit(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w600,
                                        color: CockpitColors.bright,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );

                      if (wide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(flex: 5, child: leftColumn),
                            const SizedBox(width: 34),
                            Expanded(flex: 7, child: heroVisual),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          leftColumn,
                          const SizedBox(height: 24),
                          heroVisual,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 46),
                  // 3 Gradient Feature Cards
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cards = [
                        _FeatureCard(
                          gradient: CockpitColors.gradEmerald,
                          borderColor: CockpitColors.emerald.withValues(alpha: 0.3),
                          iconBg: CockpitColors.mint,
                          iconInk: CockpitColors.mintInk,
                          icon: Icons.route_rounded,
                          title: 'AI Itinerary Generator',
                          body:
                              'Generate day-by-day driving legs, EV charging or fuel stops, realistic budget splits, and tailored packing checklists in seconds.',
                        ),
                        _FeatureCard(
                          gradient: CockpitColors.gradCyan,
                          borderColor: CockpitColors.cyan.withValues(alpha: 0.3),
                          iconBg: CockpitColors.cyan,
                          iconInk: CockpitColors.cyanInk,
                          icon: Icons.document_scanner_rounded,
                          title: 'Smart Document Scanning',
                          body:
                              'Upload photos or PDFs of registrations, licenses, insurance policies, or bookings to extract key fields and expiry dates automatically.',
                        ),
                        _FeatureCard(
                          gradient: CockpitColors.gradRose,
                          borderColor: CockpitColors.rose.withValues(alpha: 0.3),
                          iconBg: CockpitColors.roseText,
                          iconInk: CockpitColors.roseDeep,
                          icon: Icons.verified_user_rounded,
                          title: 'Private Cloud Vault',
                          body:
                              'Sign in securely with Google to save your itineraries and document metadata privately across desktop, tablet, and mobile devices.',
                        ),
                      ];
                      if (constraints.maxWidth > 760) {
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (int i = 0; i < cards.length; i++) ...[
                                Expanded(child: cards[i]),
                                if (i < cards.length - 1) const SizedBox(width: 18),
                              ],
                            ],
                          ),
                        );
                      }
                      return Column(
                        children: [
                          for (final c in cards) ...[
                            c,
                            const SizedBox(height: 14),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 46),
                  Text(
                    'Sample routes to launch from',
                    style: GoogleFonts.outfit(
                      fontSize: 24,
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
                  LayoutBuilder(
                    builder: (context, constraints) {
                      Widget buildRouteCard(RouteTemplate tpl) => Container(
                            decoration: cockpitCardDecoration(),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  height: 200,
                                  width: double.infinity,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.asset(tpl.imageAsset, fit: BoxFit.cover),
                                      Container(
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.bottomCenter,
                                            end: Alignment.topCenter,
                                            colors: [
                                              Color(0xD800110C),
                                              Colors.transparent,
                                            ],
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        bottom: 12,
                                        left: 14,
                                        right: 14,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(tpl.distance,
                                                style: monoStyle(
                                                    color: CockpitColors.bright)),
                                            Text(tpl.daysLabel,
                                                style: monoStyle(
                                                    color: CockpitColors.cyan)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tpl.title,
                                        style: GoogleFonts.outfit(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w600,
                                          color: CockpitColors.bright,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        tpl.subtitle,
                                        style: const TextStyle(
                                            fontSize: 13,
                                            color: CockpitColors.muted),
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
                          );

                      if (constraints.maxWidth > 900) {
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (int i = 0; i < routeTemplates.length; i++) ...[
                                Expanded(child: buildRouteCard(routeTemplates[i])),
                                if (i < routeTemplates.length - 1)
                                  const SizedBox(width: 18),
                              ],
                            ],
                          ),
                        );
                      }

                      final cols = constraints.maxWidth > 580 ? 2 : 1;
                      final cardW = (constraints.maxWidth - (cols - 1) * 18) / cols;
                      return Wrap(
                        spacing: 18,
                        runSpacing: 18,
                        children: [
                          for (final tpl in routeTemplates)
                            SizedBox(width: cardW, child: buildRouteCard(tpl)),
                        ],
                      );
                    },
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
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: CockpitColors.bright.withValues(alpha: 0.88),
            ),
          ),
        ],
      ),
    );
  }
}
