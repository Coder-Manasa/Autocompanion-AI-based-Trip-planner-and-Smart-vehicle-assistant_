import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models.dart';
import '../services/api_service.dart';
import '../services/date_utils.dart';
import '../services/db_service.dart';
import '../services/templates.dart';
import '../theme.dart';
import '../widgets/cockpit_graphics.dart';

class TripPlannerScreen extends StatefulWidget {
  const TripPlannerScreen({
    super.key,
    required this.uid,
    required this.db,
    required this.api,
    this.initialDraft,
    required this.documents,
    required this.onSaved,
  });

  final String uid;
  final DbService db;
  final ApiService api;
  final TripPlannerDraft? initialDraft;
  final List<TravelDocument> documents;
  final void Function(String tripId) onSaved;

  @override
  State<TripPlannerScreen> createState() => _TripPlannerScreenState();
}

class _TripPlannerScreenState extends State<TripPlannerScreen> {
  final _originCtrl = TextEditingController();
  final _destCtrl = TextEditingController();
  final _startDateCtrl = TextEditingController(text: getTodayIso());
  final _interestsCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  int _days = 3;
  int _travelers = 2;
  String _vehicleMode = 'EV';
  String _budgetTier = 'Moderate';
  String _currency = 'INR';

  bool _generating = false;
  int _progress = 0;
  String _stageMessage = '';
  String? _error;
  Map<String, dynamic>? _generatedPlan;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _applyDraft(widget.initialDraft);
  }

  @override
  void didUpdateWidget(covariant TripPlannerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDraft != null && widget.initialDraft != oldWidget.initialDraft) {
      setState(() => _applyDraft(widget.initialDraft));
    }
  }

  void _applyDraft(TripPlannerDraft? d) {
    if (d == null) return;
    _originCtrl.text = d.origin;
    _destCtrl.text = d.destination;
    if (d.startDate.isNotEmpty) _startDateCtrl.text = d.startDate;
    _days = d.days.clamp(1, 14);
    _travelers = d.travelers.clamp(1, 10);
    _vehicleMode = d.vehicleMode;
    _budgetTier = d.budgetTier;
    _currency = d.currency;
    _interestsCtrl.text = d.interests;
    _notesCtrl.text = d.notes;
  }

  @override
  void dispose() {
    _originCtrl.dispose();
    _destCtrl.dispose();
    _startDateCtrl.dispose();
    _interestsCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (_originCtrl.text.trim().isEmpty || _destCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Origin and destination are required.');
      return;
    }
    setState(() {
      _generating = true;
      _error = null;
      _progress = 8;
      _stageMessage = 'Connecting to Python AI planner...';
      _generatedPlan = null;
    });

    try {
      final stream = widget.api.streamTripPlan({
        'origin': _originCtrl.text.trim(),
        'destination': _destCtrl.text.trim(),
        'days': _days,
        'travelers': _travelers,
        'vehicleMode': _vehicleMode,
        'budgetTier': _budgetTier,
        'currency': _currency,
        'interests': _interestsCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
        'existingDocuments': widget.documents
            .take(20)
            .map((d) => {
                  'title': d.title,
                  'category': d.category,
                  'expiryDate': d.expiryDate,
                })
            .toList(),
      });

      await for (final evt in stream) {
        if (!mounted) break;
        final type = evt['type'];
        if (type == 'stage') {
          setState(() {
            _progress = (evt['progress'] as num?)?.toInt() ?? _progress;
            _stageMessage = (evt['message'] ?? '').toString();
          });
        } else if (type == 'done') {
          setState(() {
            _generatedPlan = Map<String, dynamic>.from(evt['plan'] as Map);
            _progress = 100;
          });
        } else if (type == 'error') {
          setState(() => _error = (evt['error'] ?? 'Generation failed.').toString());
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _saveTrip() async {
    final plan = _generatedPlan;
    if (plan == null) return;
    setState(() => _saving = true);
    try {
      final rawChecklist = (plan['checklist'] as List? ?? const <dynamic>[]);
      final normalizedChecklist = [
        for (int i = 0; i < rawChecklist.length; i++)
          {
            'id': 'item_$i',
            'label': (rawChecklist[i] as Map)['label'] ?? 'Item',
            'category': (rawChecklist[i] as Map)['category'] ?? 'Packing',
            'done': false,
          },
      ];
      final id = await widget.db.createTrip(widget.uid, {
        ...plan,
        'origin': _originCtrl.text.trim(),
        'destination': _destCtrl.text.trim(),
        'startDate': _startDateCtrl.text.trim(),
        'days': _days,
        'travelers': _travelers,
        'vehicleMode': _vehicleMode,
        'budgetTier': _budgetTier,
        'currency': _currency,
        'checklist': normalizedChecklist,
      });
      widget.onSaved(id);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildBudgetBreakdown(Map<String, dynamic> plan) {
    final raw = plan['budgetBreakdown'];
    if (raw is! Map) return const SizedBox.shrink();
    final fuel = (raw['fuelOrTransit'] as num?)?.toDouble() ?? 0;
    final stays = (raw['stays'] as num?)?.toDouble() ?? 0;
    final food = (raw['food'] as num?)?.toDouble() ?? 0;
    final activities = (raw['activitiesAndTolls'] as num?)?.toDouble() ?? 0;
    final maxVal = [fuel, stays, food, activities, 1.0].reduce((a, b) => a > b ? a : b);

    final rows = [
      ('Fuel / Charging', fuel, CockpitColors.mint),
      ('Stays', stays, CockpitColors.cyan),
      ('Food & Stops', food, CockpitColors.emerald),
      ('Activities & Tolls', activities, CockpitColors.rose),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CockpitColors.surfaceLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CockpitColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Budget Breakdown',
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: CockpitColors.bright,
            ),
          ),
          const SizedBox(height: 12),
          for (final (label, amount, color) in rows) ...[
            Row(
              children: [
                Expanded(
                  child: Text(label,
                      style: const TextStyle(fontSize: 12.5, color: CockpitColors.softText)),
                ),
                Text(formatCurrency(amount, _currency), style: monoStyle(size: 12, color: color)),
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (amount / maxVal).clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: CockpitColors.card,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final checklist = (_generatedPlan?['checklist'] as List? ?? const <dynamic>[]);
    final safetyTips = (_generatedPlan?['safetyTips'] as List? ?? const <dynamic>[]);
    final pad = MediaQuery.of(context).size.width >= 720 ? 28.0 : 16.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(pad),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1260),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gradient cockpit header banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: cockpitGradientDecoration(
                  CockpitColors.gradEmerald,
                  borderColor: CockpitColors.mint.withValues(alpha: 0.35),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.auto_awesome_rounded,
                          color: CockpitColors.mint, size: 24),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI Trip Planner',
                            style: GoogleFonts.outfit(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              color: CockpitColors.bright,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Real-time SSE itinerary planning with EV/fuel legs, budget split, checklists, and road safety tips.',
                            style: TextStyle(fontSize: 13.5, color: Color(0xFFD8FFF0)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Quick-start route template cards with real bundled images
              Text(
                'Quick-Start Routes',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: CockpitColors.bright,
                ),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 780 ? 3 : 1;
                  const gap = 14.0;
                  final cardW = (constraints.maxWidth - gap * (cols - 1)) / cols;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final tpl in routeTemplates)
                        SizedBox(
                          width: cardW,
                          child: InkWell(
                            onTap: () => setState(() => _applyDraft(tpl.draft)),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              height: 108,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: CockpitColors.border),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.asset(tpl.imageAsset, fit: BoxFit.cover),
                                  Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                        colors: [
                                          Colors.black.withValues(alpha: 0.82),
                                          Colors.black.withValues(alpha: 0.32),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          tpl.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.outfit(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w700,
                                            color: CockpitColors.bright,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${tpl.draft.origin} → ${tpl.draft.destination} · ${tpl.draft.days}d · ${tpl.draft.vehicleMode}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: CockpitColors.mint),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          tpl.distance,
                                          style: monoStyle(
                                              size: 11, color: CockpitColors.softText),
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
              const SizedBox(height: 22),

              // Trip Form — strictly left-aligned full-width responsive grid
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: cockpitCardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Trip Parameters',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: CockpitColors.bright,
                      ),
                    ),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth >= 560) {
                          return Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _originCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Origin City',
                                    prefixIcon: Icon(Icons.my_location_rounded,
                                        size: 18, color: CockpitColors.mint),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: TextField(
                                  controller: _destCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Destination',
                                    prefixIcon: Icon(Icons.location_on_rounded,
                                        size: 18, color: CockpitColors.cyan),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                        return Column(
                          children: [
                            TextField(
                              controller: _originCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Origin City',
                                prefixIcon: Icon(Icons.my_location_rounded,
                                    size: 18, color: CockpitColors.mint),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _destCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Destination',
                                prefixIcon: Icon(Icons.location_on_rounded,
                                    size: 18, color: CockpitColors.cyan),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    // Full-width responsive grid for Date / Days / Travelers / Vehicle / Budget / Currency
                    LayoutBuilder(
                      builder: (context, constraints) {
                        const gap = 14.0;
                        final cols = constraints.maxWidth >= 920
                            ? 6
                            : constraints.maxWidth >= 560
                                ? 3
                                : 2;
                        final fieldW = (constraints.maxWidth - gap * (cols - 1)) / cols;
                        return Wrap(
                          spacing: gap,
                          runSpacing: 14,
                          children: [
                            SizedBox(
                              width: fieldW,
                              child: TextField(
                                controller: _startDateCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Start Date',
                                  hintText: 'YYYY-MM-DD',
                                ),
                              ),
                            ),
                            SizedBox(
                              width: fieldW,
                              child: DropdownButtonFormField<int>(
                                value: _days,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Days'),
                                items: [
                                  for (int i = 1; i <= 14; i++)
                                    DropdownMenuItem(value: i, child: Text('$i days'))
                                ],
                                onChanged: (v) => setState(() => _days = v ?? 3),
                              ),
                            ),
                            SizedBox(
                              width: fieldW,
                              child: DropdownButtonFormField<int>(
                                value: _travelers,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Travelers'),
                                items: [
                                  for (int i = 1; i <= 10; i++)
                                    DropdownMenuItem(value: i, child: Text('$i'))
                                ],
                                onChanged: (v) => setState(() => _travelers = v ?? 2),
                              ),
                            ),
                            SizedBox(
                              width: fieldW,
                              child: DropdownButtonFormField<String>(
                                value: _vehicleMode,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Vehicle Mode'),
                                items: const [
                                  'EV',
                                  'Hybrid',
                                  'Petrol/Diesel',
                                  'Motorcycle',
                                  'Transit/Flight'
                                ]
                                    .map((m) => DropdownMenuItem(
                                          value: m,
                                          child: Text(m, overflow: TextOverflow.ellipsis),
                                        ))
                                    .toList(),
                                onChanged: (v) => setState(() => _vehicleMode = v ?? 'EV'),
                              ),
                            ),
                            SizedBox(
                              width: fieldW,
                              child: DropdownButtonFormField<String>(
                                value: _budgetTier,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Budget Tier'),
                                items: const ['Budget', 'Moderate', 'Comfort', 'Luxury']
                                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                                    .toList(),
                                onChanged: (v) => setState(() => _budgetTier = v ?? 'Moderate'),
                              ),
                            ),
                            SizedBox(
                              width: fieldW,
                              child: DropdownButtonFormField<String>(
                                value: _currency,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Currency'),
                                items: const ['INR', 'USD', 'EUR', 'GBP', 'AUD', 'CAD']
                                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                                    .toList(),
                                onChanged: (v) => setState(() => _currency = v ?? 'INR'),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _interestsCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Interests & style',
                        hintText: 'e.g. Scenic viewpoints, cafes, EV fast chargers',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Additional notes',
                        hintText: 'Rest preferences, toll routes, luggage or pet needs...',
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _generating ? null : _generate,
                      style: FilledButton.styleFrom(
                        backgroundColor: CockpitColors.mint,
                        foregroundColor: CockpitColors.mintInk,
                        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: Text(
                        _generating ? 'Generating...' : 'Generate Itinerary',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
              if (_generating) ...[
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: cockpitCardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: CockpitColors.mint),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(_stageMessage,
                                style: const TextStyle(color: CockpitColors.bright)),
                          ),
                          Text('$_progress%',
                              style: monoStyle(size: 12, color: CockpitColors.mint)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: _progress / 100.0,
                          minHeight: 7,
                          color: CockpitColors.mint,
                          backgroundColor: CockpitColors.surfaceLow,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: cockpitGradientDecoration(
                    CockpitColors.gradRose,
                    borderColor: CockpitColors.rose.withValues(alpha: 0.4),
                    radius: 12,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          size: 18, color: CockpitColors.roseText),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(_error!,
                            style: const TextStyle(color: CockpitColors.roseText, fontSize: 13)),
                      ),
                    ],
                  ),
                ),
              ],
              if (_generatedPlan != null) ...[
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: cockpitCardDecoration(
                      borderColor: CockpitColors.mint.withValues(alpha: 0.5)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          spacing: 14,
                          runSpacing: 12,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              (_generatedPlan!['title'] ?? 'Generated Trip').toString(),
                              style: GoogleFonts.outfit(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: CockpitColors.bright,
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: _saving ? null : _saveTrip,
                              style: FilledButton.styleFrom(
                                backgroundColor: CockpitColors.mint,
                                foregroundColor: CockpitColors.mintInk,
                                shape: const StadiumBorder(),
                              ),
                              icon: const Icon(Icons.bookmark_add_rounded, size: 18),
                              label: Text(_saving ? 'Saving...' : 'Save Trip'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text((_generatedPlan!['summary'] ?? '').toString(),
                          style: const TextStyle(color: CockpitColors.softText)),
                      const SizedBox(height: 16),
                      CockpitRouteCanvas(
                        originLabel: _originCtrl.text.trim(),
                        destinationLabel: _destCtrl.text.trim(),
                        height: 165,
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 18,
                        runSpacing: 8,
                        children: [
                          Text('Distance: ${_generatedPlan!['totalDistance']}',
                              style: monoStyle(color: CockpitColors.cyan)),
                          Text('Duration: ${_generatedPlan!['estimatedDuration']}',
                              style: monoStyle(color: CockpitColors.cyan)),
                          Text(
                            'Est. Budget: ${formatCurrency((_generatedPlan!['estimatedBudget'] as num?) ?? 0, _currency)}',
                            style: monoStyle(color: CockpitColors.mint),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _buildBudgetBreakdown(_generatedPlan!),
                      const SizedBox(height: 20),
                      for (final rawDay in (_generatedPlan!['itineraryDays'] as List? ??
                          const <dynamic>[])) ...[
                        Text(
                          'Day ${(rawDay as Map)['day']}: ${rawDay['theme']}',
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: CockpitColors.mint,
                          ),
                        ),
                        const SizedBox(height: 6),
                        for (final rawStop
                            in (rawDay['stops'] as List? ?? const <dynamic>[]))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6, left: 8),
                            child: Text(
                              '• ${(rawStop as Map)['time']} — ${rawStop['name']} (${rawStop['category']}): ${rawStop['description']}',
                              style: const TextStyle(fontSize: 13, color: CockpitColors.text),
                            ),
                          ),
                        const SizedBox(height: 10),
                      ],
                      if (checklist.isNotEmpty) ...[
                        const Divider(color: CockpitColors.border, height: 26),
                        Text(
                          'Pre-Trip Checklist (${checklist.length})',
                          style: GoogleFonts.outfit(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: CockpitColors.bright,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final item in checklist)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: CockpitColors.surfaceLow,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: CockpitColors.border),
                                ),
                                child: Text(
                                  '${(item as Map)['category'] ?? 'Item'}: ${item['label'] ?? ''}',
                                  style: const TextStyle(
                                      fontSize: 12, color: CockpitColors.text),
                                ),
                              ),
                          ],
                        ),
                      ],
                      if (safetyTips.isNotEmpty) ...[
                        const Divider(color: CockpitColors.border, height: 26),
                        Text(
                          'Safety & Road Tips',
                          style: GoogleFonts.outfit(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: CockpitColors.cyan,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final tip in safetyTips)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.shield_outlined,
                                    size: 15, color: CockpitColors.cyan),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    tip.toString(),
                                    style: const TextStyle(
                                        fontSize: 12.5, color: CockpitColors.softText),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
