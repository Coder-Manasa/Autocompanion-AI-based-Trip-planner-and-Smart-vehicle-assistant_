import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models.dart';
import '../services/date_utils.dart';
import '../services/db_service.dart';
import '../theme.dart';

class TripsLibraryScreen extends StatefulWidget {
  const TripsLibraryScreen({
    super.key,
    required this.trips,
    required this.selectedTripId,
    required this.db,
    required this.onSelectTrip,
    required this.onPlanNew,
    required this.onAskAboutTrip,
    required this.onError,
  });

  final List<Trip> trips;
  final String? selectedTripId;
  final DbService db;
  final void Function(String? id) onSelectTrip;
  final VoidCallback onPlanNew;
  final void Function(String prompt) onAskAboutTrip;
  final void Function(String err) onError;

  @override
  State<TripsLibraryScreen> createState() => _TripsLibraryScreenState();
}

class _TripsLibraryScreenState extends State<TripsLibraryScreen> {
  String _statusFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final visibleTrips = widget.trips.where((t) {
      if (_statusFilter == 'all') return true;
      return t.status == _statusFilter;
    }).toList();

    if (widget.trips.isEmpty) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: cockpitCardDecoration(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.luggage_rounded, size: 42, color: CockpitColors.muted),
              const SizedBox(height: 12),
              Text('No saved trips yet',
                  style: GoogleFonts.outfit(fontSize: 18, color: CockpitColors.bright)),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: widget.onPlanNew,
                style: FilledButton.styleFrom(
                  backgroundColor: CockpitColors.mint,
                  foregroundColor: CockpitColors.mintInk,
                  shape: const StadiumBorder(),
                ),
                child: const Text('Plan Your First Trip'),
              ),
            ],
          ),
        ),
      );
    }

    final active = visibleTrips.isNotEmpty
        ? visibleTrips.firstWhere(
            (t) => t.id == widget.selectedTripId,
            orElse: () => visibleTrips.first,
          )
        : widget.trips.first;

    final b = active.budgetBreakdown;
    final maxBudgetPart = [
      b.fuelOrTransit,
      b.stays,
      b.food,
      b.activitiesAndTolls,
      1.0,
    ].reduce(math.max);

    final pad = MediaQuery.of(context).size.width >= 720 ? 28.0 : 16.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(pad),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1260),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
              Text(
                'Trips Library',
                style: GoogleFonts.outfit(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: CockpitColors.bright,
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final (val, label) in const [
                    ('all', 'All'),
                    ('upcoming', 'Upcoming'),
                    ('completed', 'Completed'),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _statusFilter == val,
                      selectedColor: CockpitColors.mint,
                      labelStyle: TextStyle(
                        color: _statusFilter == val
                            ? CockpitColors.mintInk
                            : CockpitColors.bright,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setState(() => _statusFilter = val),
                    ),
                  FilledButton.icon(
                    onPressed: widget.onPlanNew,
                    style: FilledButton.styleFrom(
                      backgroundColor: CockpitColors.mint,
                      foregroundColor: CockpitColors.mintInk,
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('New Trip'),
                  ),
                ],
              ),
                ],
              ),
              ),
              const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final t in visibleTrips)
                ChoiceChip(
                  label: Text(t.title),
                  selected: t.id == active.id,
                  selectedColor: CockpitColors.cyan,
                  labelStyle: TextStyle(
                    color: t.id == active.id ? CockpitColors.cyanInk : CockpitColors.bright,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => widget.onSelectTrip(t.id),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: cockpitCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(active.title,
                            style: GoogleFonts.outfit(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: CockpitColors.bright)),
                        Text(
                          '${active.origin} → ${active.destination} · ${active.days}d · ${active.vehicleMode} · ${active.status.toUpperCase()}',
                          style: const TextStyle(color: CockpitColors.muted, fontSize: 13),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => widget.onAskAboutTrip(
                              'Review my "${active.title}" trip and suggest any missing EV charging stops or document checks.'),
                          icon: const Icon(Icons.chat_rounded, size: 16),
                          label: const Text('Ask AI'),
                        ),
                        if (active.status != 'completed')
                          OutlinedButton(
                            onPressed: () => widget.db
                                .markTripCompleted(active.id)
                                .catchError((Object e) => widget.onError(e.toString())),
                            child: const Text('Mark Completed'),
                          ),
                        IconButton(
                          tooltip: 'Delete trip',
                          onPressed: () => widget.db
                              .removeTrip(active.id)
                              .catchError((Object e) => widget.onError(e.toString())),
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: CockpitColors.rose),
                        ),
                      ],
                    ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(active.summary, style: const TextStyle(color: CockpitColors.softText)),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 18,
                  runSpacing: 8,
                  children: [
                    Text('Distance: ${active.totalDistance}',
                        style: monoStyle(color: CockpitColors.cyan)),
                    Text('Duration: ${active.estimatedDuration}',
                        style: monoStyle(color: CockpitColors.cyan)),
                    Text('Budget: ${formatCurrency(active.estimatedBudget, active.currency)}',
                        style: monoStyle(color: CockpitColors.mint)),
                  ],
                ),
                const Divider(height: 28, color: CockpitColors.border),
                Text('Budget Breakdown',
                    style: GoogleFonts.outfit(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: CockpitColors.bright)),
                const SizedBox(height: 10),
                for (final (label, amount, color) in [
                  ('Fuel / Charging / Transit', b.fuelOrTransit, CockpitColors.mint),
                  ('Stays', b.stays, CockpitColors.cyan),
                  ('Food', b.food, CockpitColors.emerald),
                  ('Activities & Tolls', b.activitiesAndTolls, CockpitColors.rose),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(label,
                                style: const TextStyle(
                                    fontSize: 12.5, color: CockpitColors.text)),
                            Text(formatCurrency(amount, active.currency),
                                style: monoStyle(size: 12, color: CockpitColors.bright)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: (amount / maxBudgetPart).clamp(0.0, 1.0),
                          color: color,
                          backgroundColor: CockpitColors.surfaceLow,
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 28, color: CockpitColors.border),
                Text('Checklist',
                    style: GoogleFonts.outfit(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: CockpitColors.bright)),
                const SizedBox(height: 8),
                for (int i = 0; i < active.checklist.length; i++)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: CockpitColors.mint,
                    checkColor: CockpitColors.mintInk,
                    value: active.checklist[i].done,
                    title: Text(
                      '${active.checklist[i].label} (${active.checklist[i].category})',
                      style: TextStyle(
                        decoration: active.checklist[i].done
                            ? TextDecoration.lineThrough
                            : null,
                        color: active.checklist[i].done
                            ? CockpitColors.muted
                            : CockpitColors.text,
                      ),
                    ),
                    onChanged: (val) {
                      final updated = [...active.checklist];
                      updated[i] = updated[i].copyWith(done: val ?? false);
                      widget.db
                          .updateTripProgress(active.id, updated, active.itineraryDays)
                          .catchError((Object e) => widget.onError(e.toString()));
                    },
                  ),
                const Divider(height: 28, color: CockpitColors.border),
                Text('Itinerary',
                    style: GoogleFonts.outfit(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: CockpitColors.bright)),
                const SizedBox(height: 10),
                for (int di = 0; di < active.itineraryDays.length; di++) ...[
                  Text(
                    'Day ${active.itineraryDays[di].day}: ${active.itineraryDays[di].theme}',
                    style: GoogleFonts.outfit(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: CockpitColors.mint,
                    ),
                  ),
                  for (int si = 0; si < active.itineraryDays[di].stops.length; si++)
                    CheckboxListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.only(left: 8),
                      activeColor: CockpitColors.cyan,
                      checkColor: CockpitColors.cyanInk,
                      value: active.itineraryDays[di].stops[si].completed,
                      title: Text(
                        '${active.itineraryDays[di].stops[si].time} · ${active.itineraryDays[di].stops[si].name}',
                        style: const TextStyle(color: CockpitColors.bright, fontSize: 13.5),
                      ),
                      subtitle: Text(
                        active.itineraryDays[di].stops[si].description,
                        style: const TextStyle(color: CockpitColors.muted, fontSize: 12.5),
                      ),
                      onChanged: (val) {
                        final days = [...active.itineraryDays];
                        final stops = [...days[di].stops];
                        stops[si] = stops[si].copyWith(completed: val ?? false);
                        days[di] = days[di].copyWith(stops: stops);
                        widget.db
                            .updateTripProgress(active.id, active.checklist, days)
                            .catchError((Object e) => widget.onError(e.toString()));
                      },
                    ),
                  const SizedBox(height: 8),
                ],
                if (active.safetyTips.isNotEmpty) ...[
                  const Divider(height: 28, color: CockpitColors.border),
                  Text('Safety & Road Tips',
                      style: GoogleFonts.outfit(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: CockpitColors.bright)),
                  const SizedBox(height: 8),
                  for (final tip in active.safetyTips)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.shield_rounded,
                              size: 16, color: CockpitColors.mint),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(tip,
                                  style: const TextStyle(
                                      fontSize: 13, color: CockpitColors.softText))),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
            ],
          ),
        ),
      ),
    );
  }
}
