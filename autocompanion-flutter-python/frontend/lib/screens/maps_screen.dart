import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models.dart';
import '../services/db_service.dart';
import '../services/dijkstra.dart';
import '../theme.dart';
import '../widgets/cockpit_graphics.dart';

class MapsScreen extends StatefulWidget {
  const MapsScreen({
    super.key,
    required this.uid,
    required this.trips,
    required this.savedMaps,
    required this.db,
    required this.onError,
  });

  final String uid;
  final List<Trip> trips;
  final List<SavedMap> savedMaps;
  final DbService db;
  final void Function(String err) onError;

  @override
  State<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends State<MapsScreen> {
  String _origin = 'Mysuru';
  String _destination = 'Gokarna';
  String _search = '';
  String? _expandedMapId;
  String? _notice;
  RouteResult? _result;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _result = findShortestPathDijkstra(_origin, _destination);
  }

  void _compute() {
    setState(() {
      _result = findShortestPathDijkstra(_origin, _destination);
    });
  }

  void _showNotice(String msg) {
    setState(() => _notice = msg);
    Future<void>.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  Future<void> _saveCurrentRoute() async {
    final res = _result;
    if (res == null || res.path.length < 2) return;
    setState(() => _saving = true);
    try {
      final notes = [
        for (int i = 0; i < res.legs.length; i++)
          '${i + 1}. ${res.legs[i].from} to ${res.legs[i].to} via ${res.legs[i].highway} (${res.legs[i].distanceKm} km, ~${formatDurationMinutes(res.legs[i].minutes)})',
      ].join('\n');

      await widget.db.createSavedMap(widget.uid, {
        'title': '$_origin to $_destination (Optimal Route)',
        'origin': _origin,
        'destination': _destination,
        'distanceText': '${res.distanceKm} km',
        'durationText': formatDurationMinutes(res.durationMinutes),
        'waypoints': res.path,
        'routeNotes': notes,
        'sourceTripId': '',
      });
      _showNotice('Route saved and cached for offline viewing.');
    } catch (e) {
      widget.onError(e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveTripOffline(Trip trip) async {
    setState(() => _saving = true);
    try {
      final waypoints = <String>{
        trip.origin,
        for (final d in trip.itineraryDays)
          for (final s in d.stops) s.name,
        trip.destination,
      }.take(20).toList();

      final notes = [
        trip.summary,
        for (final tip in trip.safetyTips) '• $tip',
      ].where((s) => s.isNotEmpty).join('\n');

      await widget.db.createSavedMap(widget.uid, {
        'title': trip.title,
        'origin': trip.origin,
        'destination': trip.destination,
        'distanceText': trip.totalDistance.isEmpty ? '—' : trip.totalDistance,
        'durationText': trip.estimatedDuration.isEmpty ? '—' : trip.estimatedDuration,
        'waypoints': waypoints,
        'routeNotes': notes,
        'sourceTripId': trip.id,
      });
      _showNotice('"${trip.title}" downloaded for offline access.');
    } catch (e) {
      widget.onError(e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _copyOfflinePack(SavedMap m) async {
    final text = [
      'AutoCompanion Offline Route Pack',
      'Title: ${m.title}',
      'Corridor: ${m.origin} -> ${m.destination}',
      'Distance: ${m.distanceText} | Duration: ${m.durationText}',
      'Waypoints: ${m.waypoints.join(' -> ')}',
      if (m.routeNotes.isNotEmpty) '\nNotes:\n${m.routeNotes}',
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    _showNotice('Offline route pack copied to clipboard.');
  }

  @override
  Widget build(BuildContext context) {
    final cityNames = roadNetworkNodes.map((n) => n.id).toList();
    final q = _search.trim().toLowerCase();
    final filtered = widget.savedMaps.where((m) {
      if (q.isEmpty) return true;
      return m.title.toLowerCase().contains(q) ||
          m.origin.toLowerCase().contains(q) ||
          m.destination.toLowerCase().contains(q) ||
          m.waypoints.any((w) => w.toLowerCase().contains(q));
    }).toList();

    final pad = MediaQuery.of(context).size.width >= 720 ? 28.0 : 16.0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(pad),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gradient Header Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: cockpitGradientDecoration(
                  CockpitColors.gradCyan,
                  borderColor: CockpitColors.cyan.withValues(alpha: 0.3),
                ),
                child: Wrap(
              spacing: 14,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Downloaded Maps & Route Optimizer',
                      style: GoogleFonts.outfit(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: CockpitColors.bright,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "Compute the shortest route with Dijkstra's algorithm and click any city node on the animated network.",
                      style: TextStyle(fontSize: 13.5, color: Color(0xFFE2F6FF)),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: CockpitColors.mint,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${widget.savedMaps.length} offline packs',
                    style: monoStyle(size: 12, color: CockpitColors.mintInk),
                  ),
                ),
              ],
            ),
          ),
          if (_notice != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: CockpitColors.mint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _notice!,
                style: const TextStyle(
                  color: CockpitColors.mintInk,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),

          // Interactive Dijkstra Graph Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: cockpitCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 210,
                      child: DropdownButtonFormField<String>(
                        value: _origin,
                        decoration: const InputDecoration(labelText: 'Origin city'),
                        items: cityNames
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          _origin = v;
                          _compute();
                        },
                      ),
                    ),
                    SizedBox(
                      width: 210,
                      child: DropdownButtonFormField<String>(
                        value: _destination,
                        decoration: const InputDecoration(labelText: 'Destination city'),
                        items: cityNames
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          _destination = v;
                          _compute();
                        },
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _saving || _result == null ? null : _saveCurrentRoute,
                      style: FilledButton.styleFrom(
                        backgroundColor: CockpitColors.mint,
                        foregroundColor: CockpitColors.mintInk,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.save_rounded, size: 18),
                      label: Text(_saving ? 'Saving...' : 'Save Route Offline'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DijkstraMapCanvas(
                  origin: _origin,
                  destination: _destination,
                  route: _result,
                  onSelectCity: (cityId) {
                    if (cityId != _origin && cityId != _destination) {
                      _destination = cityId;
                      _compute();
                    }
                  },
                ),
                if (_result != null) ...[
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: CockpitColors.border),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 24,
                    runSpacing: 12,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Shortest path (Dijkstra)',
                              style: TextStyle(fontSize: 12, color: CockpitColors.muted)),
                          const SizedBox(height: 4),
                          Text(
                            _result!.path.join(' → '),
                            style: GoogleFonts.outfit(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: CockpitColors.bright,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_result!.distanceKm} km · ~${formatDurationMinutes(_result!.durationMinutes)} · ${_result!.legs.length} legs',
                            style: monoStyle(size: 12, color: CockpitColors.mint),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 16,
                        runSpacing: 6,
                        children: [
                          for (final leg in _result!.legs)
                            Text(
                              '• ${leg.from} → ${leg.to} (${leg.highway} · ${leg.distanceKm} km)',
                              style: const TextStyle(
                                  fontSize: 12.5, color: CockpitColors.softText),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          if (widget.trips.isNotEmpty) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: cockpitCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Download from Saved Trips',
                      style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: CockpitColors.bright)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final t in widget.trips.take(6))
                        ActionChip(
                          avatar: Icon(
                            widget.savedMaps.any((m) => m.sourceTripId == t.id)
                                ? Icons.check_circle_rounded
                                : Icons.add_rounded,
                            size: 16,
                            color: CockpitColors.mint,
                          ),
                          label: Text(t.title),
                          onPressed: _saving ||
                                  widget.savedMaps.any((m) => m.sourceTripId == t.id)
                              ? null
                              : () => _saveTripOffline(t),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),
          Wrap(
            spacing: 14,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Offline Route Library',
                  style: GoogleFonts.outfit(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: CockpitColors.bright)),
              SizedBox(
                width: 260,
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  decoration: const InputDecoration(
                    hintText: 'Search offline maps...',
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: cockpitCardDecoration(),
              child: const Center(
                child: Text(
                  'No downloaded maps yet. Select cities above and click "Save Route Offline".',
                  style: TextStyle(color: CockpitColors.muted),
                ),
              ),
            )
          else
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final m in filtered)
                  Container(
                    width: 420,
                    padding: const EdgeInsets.all(18),
                    decoration: cockpitCardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => setState(() => _expandedMapId =
                                    _expandedMapId == m.id ? null : m.id),
                                child: Text(
                                  m.title,
                                  style: GoogleFonts.outfit(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: CockpitColors.bright,
                                  ),
                                ),
                              ),
                            ),
                            const Text('Offline ready',
                                style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: CockpitColors.mint)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${m.origin} → ${m.destination} · ${m.distanceText} · ${m.durationText}',
                          style: monoStyle(size: 11.5, color: CockpitColors.muted),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _expandedMapId == m.id
                              ? '${m.waypoints.join(' → ')}\n\n${m.routeNotes}'
                              : 'Stops: ${m.waypoints.join(' · ')}',
                          maxLines: _expandedMapId == m.id ? null : 1,
                          overflow: _expandedMapId == m.id
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12.5, color: CockpitColors.softText),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            FilledButton.icon(
                              onPressed: () => _copyOfflinePack(m),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF006780),
                                foregroundColor: const Color(0xFFE2F6FF),
                                shape: const StadiumBorder(),
                              ),
                              icon: const Icon(Icons.download_rounded, size: 16),
                              label: const Text('Copy Offline File',
                                  style: TextStyle(fontSize: 12)),
                            ),
                            IconButton(
                              onPressed: () => widget.db
                                  .removeSavedMap(m.id)
                                  .catchError((Object e) => widget.onError(e.toString())),
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: CockpitColors.rose),
                            ),
                          ],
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
    );
  }
}
