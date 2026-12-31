import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models.dart';
import '../services/db_service.dart';
import '../services/dijkstra.dart';
import '../theme.dart';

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
  String _origin = 'Bengaluru';
  String _destination = 'Goa';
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

  Future<void> _saveCurrentRoute() async {
    final res = _result;
    if (res == null) return;
    setState(() => _saving = true);
    try {
      await widget.db.createSavedMap(widget.uid, {
        'title': '$_origin → $_destination Shortest Path',
        'origin': _origin,
        'destination': _destination,
        'distanceText': '${res.distanceKm} km',
        'durationText': formatDurationMinutes(res.durationMinutes),
        'waypoints': res.path,
        'routeNotes': res.legs
            .map((l) => '${l.from} → ${l.to} (${l.distanceKm} km via ${l.highway})')
            .join('\n'),
        'sourceTripId': '',
      });
    } catch (e) {
      widget.onError(e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cityNames = roadNetworkNodes.map((n) => n.id).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Offline Maps & Dijkstra Route Finder',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: CockpitColors.bright,
            ),
          ),
          const SizedBox(height: 18),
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
                        decoration: const InputDecoration(labelText: 'Origin City'),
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
                        decoration: const InputDecoration(labelText: 'Destination City'),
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
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: Text(_saving ? 'Saving...' : 'Save Offline Route'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (_result != null) ...[
                  Row(
                    children: [
                      Text('Total: ${_result!.distanceKm} km',
                          style: monoStyle(size: 13.5, color: CockpitColors.mint)),
                      const SizedBox(width: 20),
                      Text('ETA: ${formatDurationMinutes(_result!.durationMinutes)}',
                          style: monoStyle(size: 13.5, color: CockpitColors.cyan)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _result!.path.join('  →  '),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: CockpitColors.bright,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final leg in _result!.legs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• ${leg.from} → ${leg.to}: ${leg.distanceKm} km · ${formatDurationMinutes(leg.minutes)} (${leg.highway})',
                        style: const TextStyle(fontSize: 13, color: CockpitColors.softText),
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Saved Offline Maps (${widget.savedMaps.length})',
              style: GoogleFonts.outfit(
                  fontSize: 18, fontWeight: FontWeight.w600, color: CockpitColors.bright)),
          const SizedBox(height: 12),
          for (final m in widget.savedMaps)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: cockpitCardDecoration(),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.title,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: CockpitColors.bright)),
                        Text(
                          '${m.distanceText} · ${m.durationText} · ${m.waypoints.join(' → ')}',
                          style: const TextStyle(fontSize: 12.5, color: CockpitColors.muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete saved map',
                    onPressed: () => widget.db
                        .removeSavedMap(m.id)
                        .catchError((Object e) => widget.onError(e.toString())),
                    icon: const Icon(Icons.delete_outline_rounded,
                        size: 18, color: CockpitColors.rose),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
