import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models.dart';
import '../services/date_utils.dart';
import '../services/templates.dart';
import '../theme.dart';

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
    final upcomingCount = trips.where((t) => t.status == 'upcoming').length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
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
                      'Dashboard',
                      style: GoogleFonts.outfit(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: CockpitColors.bright,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Overview of your road trips, vehicle maintenance, documents, and route maps.',
                      style: TextStyle(fontSize: 13.5, color: CockpitColors.muted),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => onStartPlanning(),
                style: FilledButton.styleFrom(
                  backgroundColor: CockpitColors.mint,
                  foregroundColor: CockpitColors.mintInk,
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                label: const Text('Plan AI Trip', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              _StatCard(
                label: 'Upcoming Trips',
                value: '$upcomingCount',
                gradient: CockpitColors.gradEmerald,
                onTap: () => onNavigate(ActiveView.trips),
              ),
              _StatCard(
                label: 'Vault Documents',
                value: '${documents.length}',
                gradient: CockpitColors.gradCyan,
                onTap: () => onNavigate(ActiveView.documents),
              ),
              _StatCard(
                label: 'Active Alerts',
                value: '${notifications.length}',
                gradient: notifications.isEmpty ? CockpitColors.gradObsidian : CockpitColors.gradRose,
                onTap: () => onNavigate(ActiveView.notifications),
              ),
              _StatCard(
                label: 'Saved Maps',
                value: '${savedMaps.length}',
                gradient: CockpitColors.gradObsidian,
                onTap: () => onNavigate(ActiveView.maps),
              ),
            ],
          ),
          const SizedBox(height: 26),
          if (trips.isNotEmpty) ...[
            Text(
              'Recent Trips',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: CockpitColors.bright,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final t in trips.take(4))
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => onOpenTrip(t),
                    child: Container(
                      width: 300,
                      padding: const EdgeInsets.all(18),
                      decoration: cockpitCardDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              color: CockpitColors.bright,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${t.origin} → ${t.destination} · ${t.vehicleMode}',
                            style: const TextStyle(fontSize: 12.5, color: CockpitColors.muted),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${t.days} days · ${t.totalDistance}',
                                  style: monoStyle(size: 11.5, color: CockpitColors.cyan)),
                              Text(formatCurrency(t.estimatedBudget, t.currency),
                                  style: monoStyle(size: 12, color: CockpitColors.mint)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 26),
          ],
          Text(
            'Quick-Launch Route Templates',
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: CockpitColors.bright,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final tpl in routeTemplates)
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onStartPlanning(tpl.draft),
                  child: Container(
                    width: 300,
                    padding: const EdgeInsets.all(18),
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
                        const SizedBox(height: 8),
                        Text(
                          tpl.title,
                          style: GoogleFonts.outfit(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: CockpitColors.bright,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tpl.subtitle,
                          style: const TextStyle(fontSize: 12.5, color: CockpitColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (notifications.isNotEmpty) ...[
            const SizedBox(height: 26),
            Text(
              'Priority Alerts',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: CockpitColors.bright,
              ),
            ),
            const SizedBox(height: 10),
            for (final alert in notifications.take(4))
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: cockpitCardDecoration(
                  borderColor: alert.severity == 'expired'
                      ? CockpitColors.rose.withOpacity(0.5)
                      : CockpitColors.border,
                ),
                child: Row(
                  children: [
                    Icon(
                      alert.severity == 'expired'
                          ? Icons.error_rounded
                          : Icons.notifications_active_rounded,
                      color: alert.severity == 'expired'
                          ? CockpitColors.rose
                          : CockpitColors.cyan,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(alert.title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, color: CockpitColors.bright)),
                          Text(alert.subtitle,
                              style: const TextStyle(fontSize: 12, color: CockpitColors.muted)),
                        ],
                      ),
                    ),
                    Text(alert.daysLabel, style: monoStyle(size: 11.5, color: CockpitColors.mint)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.gradient,
    required this.onTap,
  });

  final String label;
  final String value;
  final Gradient gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        width: 210,
        padding: const EdgeInsets.all(18),
        decoration: cockpitGradientDecoration(gradient),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 12.5, color: CockpitColors.bright.withOpacity(0.85))),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: CockpitColors.bright,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
