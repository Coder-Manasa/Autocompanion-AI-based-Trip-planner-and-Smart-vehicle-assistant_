import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models.dart';
import '../services/date_utils.dart';
import '../services/db_service.dart';
import '../theme.dart';

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({
    super.key,
    required this.uid,
    required this.services,
    required this.defaultCurrency,
    required this.db,
    required this.onAskAboutService,
    required this.onError,
  });

  final String uid;
  final List<VehicleService> services;
  final String defaultCurrency;
  final DbService db;
  final void Function(String prompt) onAskAboutService;
  final void Function(String err) onError;

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  final _vehicleCtrl = TextEditingController();
  final _serviceCtrl = TextEditingController();
  final _dateCtrl = TextEditingController(text: getTodayIso());
  final _expiryCtrl = TextEditingController();
  final _odometerCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _vehicleCtrl.dispose();
    _serviceCtrl.dispose();
    _dateCtrl.dispose();
    _expiryCtrl.dispose();
    _odometerCtrl.dispose();
    _costCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _addService() async {
    if (_vehicleCtrl.text.trim().isEmpty || _serviceCtrl.text.trim().isEmpty) {
      widget.onError('Vehicle name and service name are required.');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.db.createService(widget.uid, {
        'vehicleName': _vehicleCtrl.text.trim(),
        'serviceName': _serviceCtrl.text.trim(),
        'serviceDate': _dateCtrl.text.trim(),
        'expiryDate': _expiryCtrl.text.trim(),
        'odometerKm': double.tryParse(_odometerCtrl.text.trim()) ?? 0,
        'cost': double.tryParse(_costCtrl.text.trim()) ?? 0,
        'notes': _notesCtrl.text.trim(),
      });
      _serviceCtrl.clear();
      _expiryCtrl.clear();
      _odometerCtrl.clear();
      _costCtrl.clear();
      _notesCtrl.clear();
    } catch (e) {
      widget.onError(e.toString());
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
            'Vehicle Service & Maintenance',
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
                  children: [
                    SizedBox(
                      width: 200,
                      child: TextField(
                        controller: _vehicleCtrl,
                        decoration: const InputDecoration(labelText: 'Vehicle Name'),
                      ),
                    ),
                    SizedBox(
                      width: 220,
                      child: TextField(
                        controller: _serviceCtrl,
                        decoration: const InputDecoration(labelText: 'Service Type'),
                      ),
                    ),
                    SizedBox(
                      width: 160,
                      child: TextField(
                        controller: _dateCtrl,
                        decoration: const InputDecoration(labelText: 'Service Date'),
                      ),
                    ),
                    SizedBox(
                      width: 160,
                      child: TextField(
                        controller: _expiryCtrl,
                        decoration: const InputDecoration(labelText: 'Next Due (YYYY-MM-DD)'),
                      ),
                    ),
                    SizedBox(
                      width: 140,
                      child: TextField(
                        controller: _odometerCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Odometer (km)'),
                      ),
                    ),
                    SizedBox(
                      width: 140,
                      child: TextField(
                        controller: _costCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: 'Cost (${widget.defaultCurrency})'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _saving ? null : _addService,
                  style: FilledButton.styleFrom(
                    backgroundColor: CockpitColors.mint,
                    foregroundColor: CockpitColors.mintInk,
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(_saving ? 'Saving...' : 'Log Service'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          for (final s in widget.services)
            Builder(
              builder: (context) {
                final info = getExpiryStatus(s.expiryDate);
                final color = info.status == ExpiryStatusType.expired
                    ? CockpitColors.rose
                    : info.status == ExpiryStatusType.expiring
                        ? CockpitColors.cyan
                        : CockpitColors.emerald;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: cockpitCardDecoration(),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${s.vehicleName} · ${s.serviceName}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                    color: CockpitColors.bright)),
                            Text(
                              '${s.odometerKm.round()} km · ${formatCurrency(s.cost, widget.defaultCurrency)} · Serviced ${formatShortDate(s.serviceDate)}',
                              style: const TextStyle(fontSize: 12.5, color: CockpitColors.muted),
                            ),
                          ],
                        ),
                      ),
                      Text(info.label, style: monoStyle(size: 11.5, color: color)),
                      IconButton(
                        tooltip: 'Ask AI about service',
                        onPressed: () => widget.onAskAboutService(
                            'Check maintenance advice for my ${s.vehicleName} "${s.serviceName}" due ${s.expiryDate.isEmpty ? 'soon' : s.expiryDate}.'),
                        icon: const Icon(Icons.chat_bubble_outline_rounded,
                            size: 18, color: CockpitColors.cyan),
                      ),
                      IconButton(
                        tooltip: 'Delete record',
                        onPressed: () => widget.db
                            .removeService(s.id)
                            .catchError((Object e) => widget.onError(e.toString())),
                        icon: const Icon(Icons.delete_outline_rounded,
                            size: 18, color: CockpitColors.rose),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
