import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models.dart';
import '../services/api_service.dart';
import '../services/date_utils.dart';
import '../services/db_service.dart';
import '../theme.dart';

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

  void _applyDraft(TripPlannerDraft? d) {
    if (d == null) return;
    _originCtrl.text = d.origin;
    _destCtrl.text = d.destination;
    if (d.startDate.isNotEmpty) _startDateCtrl.text = d.startDate;
    _days = d.days;
    _travelers = d.travelers;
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
      final rawChecklist = (plan['checklist'] as List? ?? []);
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

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AI Trip Planner',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: CockpitColors.bright,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Powered by the Python FastAPI backend with live SSE itinerary streaming.',
            style: TextStyle(fontSize: 13.5, color: CockpitColors.muted),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: cockpitCardDecoration(),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _originCtrl,
                        decoration: const InputDecoration(labelText: 'Origin City'),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: TextField(
                        controller: _destCtrl,
                        decoration: const InputDecoration(labelText: 'Destination'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    SizedBox(
                      width: 160,
                      child: TextField(
                        controller: _startDateCtrl,
                        decoration: const InputDecoration(labelText: 'Start Date (YYYY-MM-DD)'),
                      ),
                    ),
                    SizedBox(
                      width: 120,
                      child: DropdownButtonFormField<int>(
                        value: _days,
                        decoration: const InputDecoration(labelText: 'Days'),
                        items: [
                          for (int i = 1; i <= 14; i++) DropdownMenuItem(value: i, child: Text('$i'))
                        ],
                        onChanged: (v) => setState(() => _days = v ?? 3),
                      ),
                    ),
                    SizedBox(
                      width: 120,
                      child: DropdownButtonFormField<int>(
                        value: _travelers,
                        decoration: const InputDecoration(labelText: 'Travelers'),
                        items: [
                          for (int i = 1; i <= 10; i++) DropdownMenuItem(value: i, child: Text('$i'))
                        ],
                        onChanged: (v) => setState(() => _travelers = v ?? 2),
                      ),
                    ),
                    SizedBox(
                      width: 165,
                      child: DropdownButtonFormField<String>(
                        value: _vehicleMode,
                        decoration: const InputDecoration(labelText: 'Vehicle Mode'),
                        items: const ['EV', 'Hybrid', 'Petrol/Diesel', 'Motorcycle', 'Transit/Flight']
                            .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                            .toList(),
                        onChanged: (v) => setState(() => _vehicleMode = v ?? 'EV'),
                      ),
                    ),
                    SizedBox(
                      width: 145,
                      child: DropdownButtonFormField<String>(
                        value: _budgetTier,
                        decoration: const InputDecoration(labelText: 'Budget Tier'),
                        items: const ['Budget', 'Moderate', 'Comfort', 'Luxury']
                            .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                            .toList(),
                        onChanged: (v) => setState(() => _budgetTier = v ?? 'Moderate'),
                      ),
                    ),
                    SizedBox(
                      width: 120,
                      child: DropdownButtonFormField<String>(
                        value: _currency,
                        decoration: const InputDecoration(labelText: 'Currency'),
                        items: const ['INR', 'USD', 'EUR', 'GBP', 'AUD', 'CAD']
                            .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                            .toList(),
                        onChanged: (v) => setState(() => _currency = v ?? 'INR'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _interestsCtrl,
                  decoration: const InputDecoration(labelText: 'Interests & style'),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Additional notes'),
                ),
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: _generating ? null : _generate,
                    style: FilledButton.styleFrom(
                      backgroundColor: CockpitColors.mint,
                      foregroundColor: CockpitColors.mintInk,
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: Text(_generating ? 'Generating...' : 'Generate Itinerary'),
                  ),
                ),
              ],
            ),
          ),
          if (_generating) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: cockpitCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_stageMessage, style: const TextStyle(color: CockpitColors.bright)),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: _progress / 100.0,
                    color: CockpitColors.mint,
                    backgroundColor: CockpitColors.surfaceLow,
                  ),
                ],
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: cockpitGradientDecoration(CockpitColors.gradRose),
              child: Text(_error!, style: const TextStyle(color: CockpitColors.roseText)),
            ),
          ],
          if (_generatedPlan != null) ...[
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: cockpitCardDecoration(borderColor: CockpitColors.mint.withOpacity(0.5)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          (_generatedPlan!['title'] ?? 'Generated Trip').toString(),
                          style: GoogleFonts.outfit(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: CockpitColors.bright,
                          ),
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
                  const SizedBox(height: 8),
                  Text((_generatedPlan!['summary'] ?? '').toString(),
                      style: const TextStyle(color: CockpitColors.softText)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 16,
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
                  const SizedBox(height: 16),
                  for (final rawDay in (_generatedPlan!['itineraryDays'] as List? ?? [])) ...[
                    Text(
                      'Day ${(rawDay as Map)['day']}: ${rawDay['theme']}',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: CockpitColors.mint,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final rawStop in (rawDay['stops'] as List? ?? []))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6, left: 8),
                        child: Text(
                          '• ${(rawStop as Map)['time']} — ${rawStop['name']} (${rawStop['category']}): ${rawStop['description']}',
                          style: const TextStyle(fontSize: 13, color: CockpitColors.text),
                        ),
                      ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
