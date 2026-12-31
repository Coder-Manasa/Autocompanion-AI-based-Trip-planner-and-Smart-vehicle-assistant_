import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models.dart';
import '../services/date_utils.dart';
import '../services/db_service.dart';
import '../theme.dart';

const _servicePresets = [
  'Engine Oil Change',
  'Oil Filter',
  'Fuel Filter',
  'Brake Disc & Pads',
  'Tire Rotation & Alignment',
  'Battery Health Check',
  'Coolant Flush',
  'General Periodic Service',
];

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
  String _search = '';
  String _vehicleFilter = 'All';
  String _statusFilter = 'all';

  Future<void> _openServiceModal([VehicleService? existing]) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ServiceEditorDialog(
        uid: widget.uid,
        defaultCurrency: widget.defaultCurrency,
        db: widget.db,
        existing: existing,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    int expired = 0;
    int expiring = 0;
    int active = 0;
    double totalSpend = 0;
    final vehicleSet = <String>{};

    for (final s in widget.services) {
      totalSpend += s.cost;
      if (s.vehicleName.isNotEmpty) vehicleSet.add(s.vehicleName);
      final info = getExpiryStatus(s.expiryDate);
      if (info.status == ExpiryStatusType.expired) expired++;
      if (info.status == ExpiryStatusType.expiring) expiring++;
      if (info.status == ExpiryStatusType.valid) active++;
    }

    final vehicles = ['All', ...vehicleSet.toList()..sort()];
    final q = _search.trim().toLowerCase();
    final filtered = widget.services.where((s) {
      final info = getExpiryStatus(s.expiryDate);
      if (_vehicleFilter != 'All' && s.vehicleName != _vehicleFilter) return false;
      if (_statusFilter != 'all' && info.status.name != _statusFilter) return false;
      if (q.isEmpty) return true;
      return s.vehicleName.toLowerCase().contains(q) ||
          s.serviceName.toLowerCase().contains(q) ||
          s.notes.toLowerCase().contains(q);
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
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: cockpitGradientDecoration(
                  CockpitColors.gradEmerald,
                  borderColor: CockpitColors.emerald.withValues(alpha: 0.3),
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
                    Text('Service & Maintenance',
                        style: GoogleFonts.outfit(
                            fontSize: 23,
                            fontWeight: FontWeight.w700,
                            color: CockpitColors.bright)),
                    const SizedBox(height: 4),
                    const Text(
                      'Track oil changes, brakes, filters, and upcoming due dates with automatic alerts.',
                      style: TextStyle(fontSize: 13.5, color: Color(0xFFC8FFE1)),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: () => _openServiceModal(),
                  style: FilledButton.styleFrom(
                    backgroundColor: CockpitColors.mint,
                    foregroundColor: CockpitColors.mintInk,
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Log Service',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 4 Gradient KPI Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth > 760 ? 4 : 2;
              final w = (constraints.maxWidth - (cols - 1) * 14) / cols;
              final stats = [
                ('Overdue / Expired', '$expired', CockpitColors.gradRose),
                ('Due within 30 days', '$expiring', CockpitColors.gradCyan),
                ('Active records', '$active', CockpitColors.gradEmerald),
                (
                  'Total service spend',
                  formatCurrency(totalSpend, widget.defaultCurrency),
                  CockpitColors.gradObsidian
                ),
              ];
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final (label, val, grad) in stats)
                    SizedBox(
                      width: w,
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: cockpitGradientDecoration(grad),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label,
                                style: const TextStyle(
                                    fontSize: 12, color: Color(0xFFE2F6FF))),
                            const SizedBox(height: 6),
                            Text(val,
                                style: monoStyle(
                                    size: 24,
                                    color: CockpitColors.bright,
                                    weight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),

          // Filters
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
              Wrap(
                spacing: 6,
                children: [
                  for (final (val, label) in const [
                    ('all', 'All'),
                    ('expired', 'Expired'),
                    ('expiring', 'Due Soon'),
                    ('valid', 'Active'),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _statusFilter == val,
                      selectedColor: CockpitColors.mint,
                      labelStyle: TextStyle(
                        color: _statusFilter == val
                            ? CockpitColors.mintInk
                            : CockpitColors.bright,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _statusFilter = val),
                    ),
                ],
              ),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(
                    width: 170,
                    child: DropdownButtonFormField<String>(
                      value: vehicles.contains(_vehicleFilter) ? _vehicleFilter : 'All',
                      decoration: const InputDecoration(labelText: 'Vehicle'),
                      items: vehicles
                          .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                          .toList(),
                      onChanged: (v) => setState(() => _vehicleFilter = v ?? 'All'),
                    ),
                  ),
                  SizedBox(
                    width: 240,
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: const InputDecoration(
                        hintText: 'Search vehicle or service...',
                        prefixIcon: Icon(Icons.search_rounded, size: 18),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          ),
          const SizedBox(height: 18),

          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(34),
              decoration: cockpitCardDecoration(),
              child: Center(
                child: Text(
                  widget.services.isEmpty
                      ? 'No service logs yet. Click "Log Service" to start tracking maintenance.'
                      : 'No service records match the selected filters.',
                  style: const TextStyle(color: CockpitColors.muted),
                ),
              ),
            )
          else
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final s in filtered)
                  Builder(
                    builder: (context) {
                      final info = getExpiryStatus(s.expiryDate);
                      final bg = info.status == ExpiryStatusType.expired
                          ? const Color(0xFF2A0C16)
                          : info.status == ExpiryStatusType.expiring
                              ? const Color(0xFF032630)
                              : CockpitColors.card;
                      final border = info.status == ExpiryStatusType.expired
                          ? const Color(0xFF7D1D38)
                          : info.status == ExpiryStatusType.expiring
                              ? const Color(0xFF16596E)
                              : CockpitColors.border;
                      final statusColor = info.status == ExpiryStatusType.expired
                          ? CockpitColors.rose
                          : info.status == ExpiryStatusType.expiring
                              ? CockpitColors.cyan
                              : CockpitColors.mint;
                      return Container(
                        width: 420,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(s.vehicleName,
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: CockpitColors.muted)),
                                      Text(s.serviceName,
                                          style: GoogleFonts.outfit(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: CockpitColors.bright)),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => widget.onAskAboutService(
                                      'Check maintenance tips for ${s.vehicleName} "${s.serviceName}" due ${s.expiryDate.isEmpty ? 'soon' : s.expiryDate}.'),
                                  icon: const Icon(Icons.chat_bubble_outline_rounded,
                                      size: 18, color: CockpitColors.cyan),
                                ),
                                IconButton(
                                  onPressed: () => _openServiceModal(s),
                                  icon: const Icon(Icons.edit_outlined,
                                      size: 18, color: CockpitColors.text),
                                ),
                                IconButton(
                                  onPressed: () => widget.db
                                      .removeService(s.id)
                                      .catchError((Object e) => widget.onError(e.toString())),
                                  icon: const Icon(Icons.delete_outline_rounded,
                                      size: 18, color: CockpitColors.rose),
                                ),
                              ],
                            ),
                            const Divider(height: 18, color: CockpitColors.border),
                            Wrap(
                              spacing: 24,
                              runSpacing: 8,
                              children: [
                                Text('Serviced: ${formatShortDate(s.serviceDate)}',
                                    style: monoStyle(size: 11.5, color: CockpitColors.text)),
                                Text('Due: ${formatShortDate(s.expiryDate)}',
                                    style: monoStyle(size: 11.5, color: CockpitColors.text)),
                                if (s.odometerKm > 0)
                                  Text('${s.odometerKm.round()} km',
                                      style: monoStyle(size: 11.5, color: CockpitColors.cyan)),
                                if (s.cost > 0)
                                  Text(formatCurrency(s.cost, widget.defaultCurrency),
                                      style: monoStyle(size: 11.5, color: CockpitColors.mint)),
                              ],
                            ),
                            if (s.notes.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(s.notes,
                                  style: const TextStyle(
                                      fontSize: 12.5, color: CockpitColors.softText)),
                            ],
                            const SizedBox(height: 10),
                            Text(info.label,
                                style: monoStyle(size: 12, color: statusColor)),
                          ],
                        ),
                      );
                    },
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

class _ServiceEditorDialog extends StatefulWidget {
  const _ServiceEditorDialog({
    required this.uid,
    required this.defaultCurrency,
    required this.db,
    this.existing,
  });

  final String uid;
  final String defaultCurrency;
  final DbService db;
  final VehicleService? existing;

  @override
  State<_ServiceEditorDialog> createState() => _ServiceEditorDialogState();
}

class _ServiceEditorDialogState extends State<_ServiceEditorDialog> {
  late final _vehicleCtrl = TextEditingController(text: widget.existing?.vehicleName ?? '');
  late final _serviceCtrl = TextEditingController(text: widget.existing?.serviceName ?? '');
  late final _dateCtrl =
      TextEditingController(text: widget.existing?.serviceDate ?? getTodayIso());
  late final _expiryCtrl = TextEditingController(text: widget.existing?.expiryDate ?? '');
  late final _odoCtrl = TextEditingController(
      text: (widget.existing?.odometerKm ?? 0) > 0
          ? widget.existing!.odometerKm.round().toString()
          : '');
  late final _costCtrl = TextEditingController(
      text: (widget.existing?.cost ?? 0) > 0 ? widget.existing!.cost.toString() : '');
  late final _notesCtrl = TextEditingController(text: widget.existing?.notes ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _vehicleCtrl.dispose();
    _serviceCtrl.dispose();
    _dateCtrl.dispose();
    _expiryCtrl.dispose();
    _odoCtrl.dispose();
    _costCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_vehicleCtrl.text.trim().isEmpty || _serviceCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Vehicle name and service type are required.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final payload = {
        'vehicleName': _vehicleCtrl.text.trim(),
        'serviceName': _serviceCtrl.text.trim(),
        'serviceDate': _dateCtrl.text.trim(),
        'expiryDate': _expiryCtrl.text.trim(),
        'odometerKm': double.tryParse(_odoCtrl.text.trim()) ?? 0,
        'cost': double.tryParse(_costCtrl.text.trim()) ?? 0,
        'notes': _notesCtrl.text.trim(),
      };
      if (widget.existing != null) {
        await widget.db.updateService(widget.existing!.id, payload);
      } else {
        await widget.db.createService(widget.uid, payload);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: CockpitColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: CockpitColors.border),
      ),
      title: Text(
        widget.existing != null ? 'Edit service record' : 'Log vehicle service',
        style: GoogleFonts.outfit(color: CockpitColors.bright, fontWeight: FontWeight.w600),
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _vehicleCtrl,
                decoration: const InputDecoration(labelText: 'Vehicle name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _serviceCtrl,
                decoration: const InputDecoration(labelText: 'Service type'),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final preset in _servicePresets)
                    ActionChip(
                      label: Text(preset, style: const TextStyle(fontSize: 11)),
                      onPressed: () => setState(() => _serviceCtrl.text = preset),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                        controller: _dateCtrl,
                        decoration: const InputDecoration(labelText: 'Service date')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                        controller: _expiryCtrl,
                        decoration: const InputDecoration(labelText: 'Next due (YYYY-MM-DD)')),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                        controller: _odoCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Odometer (km)')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                        controller: _costCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: 'Cost (${widget.defaultCurrency})')),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Workshop notes'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(color: CockpitColors.rose, fontSize: 12.5)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(
            backgroundColor: CockpitColors.mint,
            foregroundColor: CockpitColors.mintInk,
            shape: const StadiumBorder(),
          ),
          child: Text(_saving
              ? 'Saving...'
              : widget.existing != null
                  ? 'Save Changes'
                  : 'Save Service'),
        ),
      ],
    );
  }
}
