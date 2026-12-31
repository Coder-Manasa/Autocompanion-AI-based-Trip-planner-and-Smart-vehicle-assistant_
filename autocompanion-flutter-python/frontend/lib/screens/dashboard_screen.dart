import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../services/date_utils.dart';
import '../services/templates.dart';
import '../theme.dart';
import '../widgets/cockpit_graphics.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.trips,
    required this.documents,
    required this.services,
    required this.savedMaps,
    required this.notifications,
    required this.onNavigate,
    required this.onStartPlanning,
    required this.onOpenTrip,
  });

  final List<Trip> trips;
  final List<TravelDocument> documents;
  final List<VehicleService> services;
  final List<SavedMap> savedMaps;
  final List<AppNotification> notifications;
  final void Function(ActiveView view, [String? targetId]) onNavigate;
  final void Function([TripPlannerDraft? draft]) onStartPlanning;
  final void Function(Trip trip) onOpenTrip;

  @override
  Widget build(BuildContext context) {
    final upcoming = trips.where((t) => t.status == 'upcoming').toList();
    final nextTrip = upcoming.isNotEmpty ? upcoming.first : null;
    final totalBudget = upcoming.fold<double>(0, (s, t) => s + t.estimatedBudget);
    final currency = nextTrip?.currency ?? 'INR';

    final totalChecklist = trips.fold<int>(0, (s, t) => s + t.checklist.length);
    final doneChecklist = trips.fold<int>(
      0,
      (s, t) => s + t.checklist.where((c) => c.done).length,
    );
    final readinessPct = totalChecklist > 0
        ? ((doneChecklist / totalChecklist) * 100).round()
        : (notifications.isEmpty && (documents.isNotEmpty || services.isNotEmpty))
            ? 100
            : math.max(0, 100 - notifications.length * 20);

    final maxActivity = [trips.length, documents.length, services.length, savedMaps.length, 1]
        .reduce(math.max);
    final todayLabel = DateFormat('EEEE, MMM d').format(DateTime.now());

    final pad = MediaQuery.of(context).size.width >= 720 ? 28.0 : 16.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(pad),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$todayLabel · AutoCompanion Workspace',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: CockpitColors.emerald,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ready for your next drive',
                    style: GoogleFonts.outfit(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: CockpitColors.bright,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: () => onNavigate(ActiveView.documents),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF006780),
                      foregroundColor: const Color(0xFFE2F6FF),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.document_scanner_rounded, size: 17),
                    label: const Text('Scan Document'),
                  ),
                  FilledButton.icon(
                    onPressed: () => onStartPlanning(),
                    style: FilledButton.styleFrom(
                      backgroundColor: CockpitColors.mint,
                      foregroundColor: CockpitColors.mintInk,
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.navigation_rounded, size: 17),
                    label: const Text('Plan New Trip',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              ],
                ),
              ),
              const SizedBox(height: 22),

          // 4-Column Gradient KPI Ribbon
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth > 760 ? 4 : 2;
              final w = (constraints.maxWidth - (cols - 1) * 14) / cols;
              final cards = [
                _KpiTile(
                  label: 'Saved trips',
                  value: '${trips.length}',
                  icon: Icons.route_rounded,
                  gradient: CockpitColors.gradEmerald,
                  iconBg: CockpitColors.mint,
                  iconInk: CockpitColors.mintInk,
                ),
                _KpiTile(
                  label: 'Docs & services',
                  value: '${documents.length + services.length}',
                  icon: Icons.verified_user_rounded,
                  gradient: CockpitColors.gradCyan,
                  iconBg: CockpitColors.mint,
                  iconInk: CockpitColors.mintInk,
                ),
                _KpiTile(
                  label: 'Pending alerts',
                  value: '${notifications.length}',
                  icon: Icons.notifications_rounded,
                  gradient: CockpitColors.gradRose,
                  iconBg: const Color(0xFF24131C),
                  iconInk: CockpitColors.roseText,
                ),
                _KpiTile(
                  label: 'Planned budget',
                  value: formatCurrency(totalBudget, currency),
                  icon: Icons.account_balance_wallet_rounded,
                  gradient: CockpitColors.gradObsidian,
                  iconBg: const Color(0xFF006780),
                  iconInk: const Color(0xFFE2F6FF),
                ),
              ];
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [for (final c in cards) SizedBox(width: w, child: c)],
              );
            },
          ),
          const SizedBox(height: 24),

          // Asymmetric 7/5 Grid
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 920;

              final leftCol = Column(
                children: [
                  // Animated Route Preview + Quick-start Photo Cards
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: cockpitCardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    nextTrip?.title ?? 'AI Trip & Route Preview',
                                    style: GoogleFonts.outfit(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w600,
                                      color: CockpitColors.bright,
                                    ),
                                  ),
                                  Text(
                                    nextTrip != null
                                        ? '${nextTrip.origin} → ${nextTrip.destination} · ${nextTrip.days} days · ${nextTrip.vehicleMode}'
                                        : 'Pick a scenic route below or open the planner for a custom itinerary.',
                                    style: const TextStyle(
                                        fontSize: 12.5, color: CockpitColors.muted),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton(
                              onPressed: () => nextTrip != null
                                  ? onOpenTrip(nextTrip)
                                  : onStartPlanning(),
                              style: FilledButton.styleFrom(
                                backgroundColor: CockpitColors.mint,
                                foregroundColor: CockpitColors.mintInk,
                                shape: const StadiumBorder(),
                              ),
                              child: Text(nextTrip != null ? 'Open Trip' : 'Start Planning'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: cockpitGradientDecoration(CockpitColors.gradObsidian),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    nextTrip != null
                                        ? '${nextTrip.origin} → ${nextTrip.destination}'
                                        : 'Sample highway corridor',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: CockpitColors.bright,
                                    ),
                                  ),
                                  Text(
                                    nextTrip?.totalDistance ?? '250–600 km',
                                    style: monoStyle(color: CockpitColors.mint),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              CockpitRouteCanvas(
                                originLabel: nextTrip?.origin ?? 'Origin',
                                destinationLabel: nextTrip?.destination ?? 'Destination',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Quick-start itineraries',
                              style: GoogleFonts.outfit(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: CockpitColors.bright,
                              ),
                            ),
                            TextButton(
                              onPressed: () => onNavigate(ActiveView.maps),
                              child: const Text(
                                'Open route optimizer',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: CockpitColors.cyan,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LayoutBuilder(
                          builder: (context, c) {
                            final cols = c.maxWidth > 540 ? 3 : 1;
                            final cw = (c.maxWidth - (cols - 1) * 12) / cols;
                            return Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                for (int i = 0; i < routeTemplates.length; i++)
                                  SizedBox(
                                    width: cw,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () => onStartPlanning(routeTemplates[i].draft),
                                      child: Container(
                                        decoration: cockpitCardDecoration(radius: 14),
                                        clipBehavior: Clip.antiAlias,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            SizedBox(
                                              height: 92,
                                              width: double.infinity,
                                              child: Stack(
                                                fit: StackFit.expand,
                                                children: [
                                                  Image.asset(routeTemplates[i].imageAsset,
                                                      fit: BoxFit.cover),
                                                  Positioned(
                                                    top: 8,
                                                    left: 8,
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(
                                                          horizontal: 8, vertical: 3),
                                                      decoration: BoxDecoration(
                                                        color: i == 0
                                                            ? CockpitColors.roseBtn
                                                            : i == 1
                                                                ? const Color(0xFF006780)
                                                                : CockpitColors.mint,
                                                        borderRadius:
                                                            BorderRadius.circular(99),
                                                      ),
                                                      child: Text(
                                                        routeTemplates[i].daysLabel,
                                                        style: monoStyle(
                                                          size: 10.5,
                                                          color: i == 2
                                                              ? CockpitColors.mintInk
                                                              : CockpitColors.bright,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Padding(
                                              padding: const EdgeInsets.all(10),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    routeTemplates[i].title,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: GoogleFonts.outfit(
                                                      fontSize: 13.5,
                                                      fontWeight: FontWeight.w600,
                                                      color: CockpitColors.bright,
                                                    ),
                                                  ),
                                                  Text(
                                                    '${routeTemplates[i].distance} · ${routeTemplates[i].draft.vehicleMode}',
                                                    style: monoStyle(
                                                        size: 11,
                                                        color: CockpitColors.muted),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  // All Modules 6-Tile Grid
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: cockpitCardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('All Modules',
                            style: GoogleFonts.outfit(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: CockpitColors.bright)),
                        const SizedBox(height: 4),
                        const Text(
                          'Every planning, vault, maintenance, and offline routing tool in one view.',
                          style: TextStyle(fontSize: 12.5, color: CockpitColors.muted),
                        ),
                        const SizedBox(height: 14),
                        LayoutBuilder(
                          builder: (context, mc) {
                            const gap = 12.0;
                            final cols = mc.maxWidth >= 520 ? 3 : 2;
                            final tileW = (mc.maxWidth - gap * (cols - 1)) / cols;
                            final tiles = [
                              _ModuleTile(
                                label: 'AI Trip Planner',
                                detail: 'Day-by-day plans',
                                count: upcoming.length,
                                icon: Icons.explore_rounded,
                                gradient: CockpitColors.gradEmerald,
                                onTap: () => onNavigate(ActiveView.planner),
                              ),
                              _ModuleTile(
                                label: 'Saved Trips',
                                detail: 'Past & upcoming',
                                count: trips.length,
                                icon: Icons.route_rounded,
                                onTap: () => onNavigate(ActiveView.trips),
                              ),
                              _ModuleTile(
                                label: 'Document Vault',
                                detail: 'RC, Insurance, PUC, DL',
                                count: documents.length,
                                icon: Icons.folder_shared_rounded,
                                gradient: CockpitColors.gradCyan,
                                onTap: () => onNavigate(ActiveView.documents),
                              ),
                              _ModuleTile(
                                label: 'Service Logs',
                                detail: 'Due dates & costs',
                                count: services.length,
                                icon: Icons.build_rounded,
                                onTap: () => onNavigate(ActiveView.services),
                              ),
                              _ModuleTile(
                                label: 'Offline Maps',
                                detail: 'Dijkstra & packs',
                                count: savedMaps.length,
                                icon: Icons.map_rounded,
                                onTap: () => onNavigate(ActiveView.maps),
                              ),
                              _ModuleTile(
                                label: 'Alerts',
                                detail: 'Expiry & trip cues',
                                count: notifications.length,
                                icon: Icons.notifications_rounded,
                                gradient: notifications.isNotEmpty
                                    ? CockpitColors.gradRose
                                    : null,
                                onTap: () => onNavigate(ActiveView.notifications),
                              ),
                            ];
                            return Wrap(
                              spacing: gap,
                              runSpacing: gap,
                              children: [
                                for (final t in tiles) SizedBox(width: tileW, child: t),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              );

              final rightCol = Column(
                children: [
                  // Scenic Spotlight + Readiness Gauge Card
                  Container(
                    decoration: cockpitCardDecoration(),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 170,
                          width: double.infinity,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(heroImageAsset, fit: BoxFit.cover),
                              Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [CockpitColors.card, Colors.transparent],
                                  ),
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
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Workspace Readiness',
                                            style: GoogleFonts.outfit(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w600,
                                                color: CockpitColors.bright)),
                                        const Text('Trips, vault records & service logs',
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: CockpitColors.muted)),
                                      ],
                                    ),
                                  ),
                                  FilledButton(
                                    onPressed: () => onNavigate(ActiveView.services),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF006780),
                                      foregroundColor: const Color(0xFFE2F6FF),
                                      shape: const StadiumBorder(),
                                    ),
                                    child: const Text('Service Logs',
                                        style: TextStyle(fontSize: 12)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: cockpitGradientDecoration(
                                          CockpitColors.gradCyan,
                                          radius: 12),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  const Text('Checklist',
                                                      style: TextStyle(
                                                          fontSize: 11,
                                                          color: Color(0xFFE2F6FF))),
                                                  Text('$readinessPct%',
                                                      style: monoStyle(
                                                          size: 19,
                                                          color: CockpitColors.bright)),
                                                ],
                                              ),
                                            ),
                                            ReadinessGauge(
                                                percent: readinessPct, size: 44),
                                          ],
                                        ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: cockpitGradientDecoration(
                                          CockpitColors.gradEmerald,
                                          radius: 12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('Offline Maps',
                                              style: TextStyle(
                                                  fontSize: 11,
                                                  color: Color(0xFFC8FFE1))),
                                          Text('${savedMaps.length} packs',
                                              style: monoStyle(
                                                  size: 17,
                                                  color: CockpitColors.bright)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              for (final (label, val, color) in [
                                ('Trips saved', trips.length, CockpitColors.mint),
                                ('Documents stored', documents.length, CockpitColors.cyan),
                                ('Service logs', services.length, CockpitColors.rose),
                              ])
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(label,
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: CockpitColors.muted)),
                                          Text('$val',
                                              style: monoStyle(
                                                  size: 12,
                                                  color: CockpitColors.bright)),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      LinearProgressIndicator(
                                        value: val == 0 ? 0 : math.max(val / maxActivity, 0.1),
                                        color: color,
                                        backgroundColor: CockpitColors.surfaceLow,
                                        minHeight: 7,
                                        borderRadius: BorderRadius.circular(99),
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
                  const SizedBox(height: 18),
                  // AI Co-pilot Card with Animated Waveform
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: cockpitGradientDecoration(CockpitColors.gradObsidian),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('AI Co-pilot',
                                      style: GoogleFonts.outfit(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                          color: CockpitColors.bright)),
                                  const Text('Reads your trips, docs & service logs',
                                      style: TextStyle(
                                          fontSize: 12, color: CockpitColors.muted)),
                                ],
                              ),
                            ),
                            FilledButton(
                              onPressed: () => onNavigate(ActiveView.assistant),
                              style: FilledButton.styleFrom(
                                backgroundColor: CockpitColors.mint,
                                foregroundColor: CockpitColors.mintInk,
                                shape: const StadiumBorder(),
                              ),
                              child: const Text('Ask AI'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const AiWaveformBar(),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: cockpitCardDecoration(radius: 12),
                          child: const Text(
                            'Ask about expiring RC, Insurance, PUC, or Driving License dates, pre-trip checks, or EV charging stops along your route.',
                            style: TextStyle(fontSize: 12.5, color: CockpitColors.text),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  // Upcoming Reminders
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: cockpitCardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Upcoming Reminders',
                                style: GoogleFonts.outfit(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                    color: CockpitColors.bright)),
                            TextButton(
                              onPressed: () => onNavigate(ActiveView.notifications),
                              child: const Text('Open alerts',
                                  style: TextStyle(color: CockpitColors.rose)),
                            ),
                          ],
                        ),
                        if (notifications.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: cockpitGradientDecoration(
                              CockpitColors.gradEmerald,
                              radius: 12,
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.verified_rounded,
                                    color: CockpitColors.mint, size: 18),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'No overdue services, expiring documents, or urgent trip reminders.',
                                    style: TextStyle(
                                        fontSize: 12.5, color: CockpitColors.bright),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          for (final a in notifications.take(4))
                            Container(
                              margin: const EdgeInsets.only(top: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: cockpitGradientDecoration(
                                a.severity == 'expired'
                                    ? CockpitColors.gradRose
                                    : CockpitColors.gradCyan,
                                radius: 12,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(a.title,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                color: CockpitColors.bright)),
                                        Text(a.subtitle,
                                            style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFFE2F6FF))),
                                      ],
                                    ),
                                  ),
                                  Text(a.daysLabel,
                                      style: monoStyle(
                                          size: 11.5, color: CockpitColors.bright)),
                                ],
                              ),
                            ),
                      ],
                    ),
                  ),
                ],
              );

              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: leftCol),
                    const SizedBox(width: 20),
                    Expanded(flex: 5, child: rightCol),
                  ],
                );
              }
              return Column(
                children: [leftCol, const SizedBox(height: 18), rightCol],
              );
            },
          ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.gradient,
    required this.iconBg,
    required this.iconInk,
  });

  final String label;
  final String value;
  final IconData icon;
  final Gradient gradient;
  final Color iconBg;
  final Color iconInk;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: cockpitGradientDecoration(gradient),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 12,
                        color: CockpitColors.bright.withValues(alpha: 0.85))),
                const SizedBox(height: 6),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: monoStyle(size: 24, color: CockpitColors.bright, weight: FontWeight.w600),
                ),
              ],
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: iconInk, size: 19),
          ),
        ],
      ),
    );
  }
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile({
    required this.label,
    required this.detail,
    required this.count,
    required this.icon,
    this.gradient,
    required this.onTap,
  });

  final String label;
  final String detail;
  final int count;
  final IconData icon;
  final Gradient? gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: gradient != null
            ? cockpitGradientDecoration(gradient!, radius: 14)
            : cockpitCardDecoration(radius: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: CockpitColors.bright, size: 20),
                if (count > 0)
                  Text('$count', style: monoStyle(size: 13, color: CockpitColors.bright)),
              ],
            ),
            const SizedBox(height: 12),
            Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: CockpitColors.bright)),
            Text(detail,
                style: const TextStyle(fontSize: 11.5, color: CockpitColors.text)),
          ],
        ),
      ),
    );
  }
}
