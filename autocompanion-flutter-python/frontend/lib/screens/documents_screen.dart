import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models.dart';
import '../services/api_service.dart';
import '../services/date_utils.dart';
import '../services/db_service.dart';
import '../theme.dart';

const _docCategories = ['Vehicle', 'Personal ID', 'Insurance', 'Travel Booking', 'Other'];

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({
    super.key,
    required this.uid,
    required this.documents,
    required this.db,
    required this.api,
    required this.onAskAboutDocument,
    required this.onError,
  });

  final String uid;
  final List<TravelDocument> documents;
  final DbService db;
  final ApiService api;
  final void Function(String prompt) onAskAboutDocument;
  final void Function(String err) onError;

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  String _search = '';
  String _catFilter = 'All';
  String _statusFilter = 'all';

  Future<void> _openDocModal([TravelDocument? existing]) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => _DocEditorDialog(
        uid: widget.uid,
        db: widget.db,
        api: widget.api,
        existing: existing,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.trim().toLowerCase();
    final filtered = widget.documents.where((doc) {
      final info = getExpiryStatus(doc.expiryDate);
      if (_catFilter != 'All' && doc.category != _catFilter) return false;
      if (_statusFilter != 'all' && info.status.name != _statusFilter) return false;
      if (q.isEmpty) return true;
      return doc.title.toLowerCase().contains(q) ||
          doc.docNumber.toLowerCase().contains(q) ||
          doc.holderName.toLowerCase().contains(q) ||
          doc.issuer.toLowerCase().contains(q);
    }).toList();

    int countFolder(String match, {bool insuranceCat = false}) => widget.documents
        .where((d) =>
            d.title.toLowerCase().contains(match) ||
            (match == 'license' && d.title.toLowerCase().contains('dl')) ||
            (insuranceCat && d.category == 'Insurance'))
        .length;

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
                    Text('Smart Document Vault',
                        style: GoogleFonts.outfit(
                            fontSize: 23,
                            fontWeight: FontWeight.w700,
                            color: CockpitColors.bright)),
                    const SizedBox(height: 4),
                    const Text(
                      'Scan photos or PDFs to extract dates and policy details automatically.',
                      style: TextStyle(fontSize: 13.5, color: Color(0xFFE2F6FF)),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: () => _openDocModal(),
                  style: FilledButton.styleFrom(
                    backgroundColor: CockpitColors.mint,
                    foregroundColor: CockpitColors.mintInk,
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add / Scan Document',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 4 Quick Folders (RC, Insurance, PUC, DL)
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth > 760 ? 4 : 2;
              final w = (constraints.maxWidth - (cols - 1) * 14) / cols;
              final folders = [
                ('RC Book', countFolder('rc'), 'Vehicle', 'rc', CockpitColors.gradEmerald),
                ('Insurance', countFolder('insurance', insuranceCat: true), 'Insurance', '',
                    CockpitColors.gradCyan),
                ('PUC Certificate', countFolder('puc'), 'Vehicle', 'puc',
                    CockpitColors.gradObsidian),
                ('Driving License (DL)', countFolder('license'), 'Personal ID', '',
                    CockpitColors.gradRose),
              ];
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final (label, count, cat, searchVal, grad) in folders)
                    SizedBox(
                      width: w,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() {
                          _catFilter = cat;
                          _search = searchVal;
                        }),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: cockpitGradientDecoration(grad, radius: 14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13.5,
                                            color: CockpitColors.bright)),
                                    Text('$count stored',
                                        style: monoStyle(
                                            size: 11.5, color: CockpitColors.bright)),
                                  ],
                                ),
                              ),
                              const Icon(Icons.document_scanner_rounded,
                                  color: CockpitColors.bright, size: 19),
                            ],
                          ),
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
                runSpacing: 6,
                children: [
                  for (final cat in ['All', ..._docCategories])
                    ChoiceChip(
                      label: Text(cat),
                      selected: _catFilter == cat,
                      selectedColor: CockpitColors.mint,
                      labelStyle: TextStyle(
                        color: _catFilter == cat
                            ? CockpitColors.mintInk
                            : CockpitColors.bright,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _catFilter = cat),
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
                      value: _statusFilter,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: const [
                        DropdownMenuItem(value: 'all', child: Text('All statuses')),
                        DropdownMenuItem(value: 'expired', child: Text('Expired')),
                        DropdownMenuItem(value: 'expiring', child: Text('Expiring (30d)')),
                        DropdownMenuItem(value: 'valid', child: Text('Valid')),
                        DropdownMenuItem(value: 'none', child: Text('No expiry')),
                      ],
                      onChanged: (v) => setState(() => _statusFilter = v ?? 'all'),
                    ),
                  ),
                  SizedBox(
                    width: 240,
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: const InputDecoration(
                        hintText: 'Search title, number, issuer...',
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

          // Document List
          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(34),
              decoration: cockpitCardDecoration(),
              child: Center(
                child: Column(
                  children: [
                    const Icon(Icons.folder_open_rounded,
                        size: 40, color: CockpitColors.muted),
                    const SizedBox(height: 10),
                    Text(
                      widget.documents.isEmpty
                          ? 'Your vault is empty'
                          : 'No documents match the current filters.',
                      style: const TextStyle(color: CockpitColors.muted),
                    ),
                  ],
                ),
              ),
            )
          else
            for (final d in filtered)
              Builder(
                builder: (context) {
                  final info = getExpiryStatus(d.expiryDate);
                  final color = info.status == ExpiryStatusType.expired
                      ? CockpitColors.rose
                      : info.status == ExpiryStatusType.expiring
                          ? CockpitColors.cyan
                          : info.status == ExpiryStatusType.valid
                              ? CockpitColors.mint
                              : CockpitColors.muted;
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
                              Text(d.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                      color: CockpitColors.bright)),
                              Text(
                                '${d.category}${d.docNumber.isNotEmpty ? ' · #${d.docNumber}' : ''}${d.issuer.isNotEmpty ? ' · ${d.issuer}' : ''}${d.expiryDate.isNotEmpty ? ' · Exp ${formatShortDate(d.expiryDate)}' : ''}',
                                style: const TextStyle(
                                    fontSize: 12.5, color: CockpitColors.muted),
                              ),
                              if (d.keyDetails.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(d.keyDetails.join(' · '),
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: CockpitColors.softText)),
                                ),
                            ],
                          ),
                        ),
                        Text(info.label, style: monoStyle(size: 11.5, color: color)),
                        IconButton(
                          tooltip: 'Ask AI',
                          onPressed: () => widget.onAskAboutDocument(
                              'What renewal steps should I check for "${d.title}" (${d.category}, expires ${d.expiryDate.isEmpty ? 'unspecified' : d.expiryDate})?'),
                          icon: const Icon(Icons.chat_bubble_outline_rounded,
                              size: 18, color: CockpitColors.cyan),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          onPressed: () => _openDocModal(d),
                          icon: const Icon(Icons.edit_outlined,
                              size: 18, color: CockpitColors.text),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          onPressed: () => widget.db
                              .removeDocument(d.id)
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
        ),
      ),
    );
  }
}

class _DocEditorDialog extends StatefulWidget {
  const _DocEditorDialog({
    required this.uid,
    required this.db,
    required this.api,
    this.existing,
  });

  final String uid;
  final DbService db;
  final ApiService api;
  final TravelDocument? existing;

  @override
  State<_DocEditorDialog> createState() => _DocEditorDialogState();
}

class _DocEditorDialogState extends State<_DocEditorDialog> {
  late final TextEditingController _titleCtrl =
      TextEditingController(text: widget.existing?.title ?? '');
  late final TextEditingController _numberCtrl =
      TextEditingController(text: widget.existing?.docNumber ?? '');
  late final TextEditingController _holderCtrl =
      TextEditingController(text: widget.existing?.holderName ?? '');
  late final TextEditingController _issuerCtrl =
      TextEditingController(text: widget.existing?.issuer ?? '');
  late final TextEditingController _issueCtrl =
      TextEditingController(text: widget.existing?.issueDate ?? '');
  late final TextEditingController _expiryCtrl =
      TextEditingController(text: widget.existing?.expiryDate ?? '');
  late final TextEditingController _detailsCtrl =
      TextEditingController(text: (widget.existing?.keyDetails ?? []).join('\n'));
  late final TextEditingController _notesCtrl =
      TextEditingController(text: widget.existing?.notes ?? '');
  final _rawTextCtrl = TextEditingController();

  late String _category = _docCategories.contains(widget.existing?.category)
      ? widget.existing!.category
      : 'Vehicle';
  bool _extracting = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _numberCtrl.dispose();
    _holderCtrl.dispose();
    _issuerCtrl.dispose();
    _issueCtrl.dispose();
    _expiryCtrl.dispose();
    _detailsCtrl.dispose();
    _notesCtrl.dispose();
    _rawTextCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final bytes = result.files.first.bytes;
    if (bytes == null) return;
    final ext = (result.files.first.extension ?? 'jpg').toLowerCase();
    final mime = ext == 'pdf'
        ? 'application/pdf'
        : ext == 'png'
            ? 'image/png'
            : ext == 'webp'
                ? 'image/webp'
                : 'image/jpeg';
    await _extract(base64Data: base64Encode(bytes), mimeType: mime);
  }

  Future<void> _extract({String? base64Data, String? mimeType}) async {
    setState(() {
      _extracting = true;
      _error = null;
    });
    try {
      final data = await widget.api.extractDocument(
        base64Data: base64Data,
        mimeType: mimeType,
        rawText: _rawTextCtrl.text.trim().isEmpty ? null : _rawTextCtrl.text.trim(),
      );
      setState(() {
        _titleCtrl.text = (data['title'] ?? '').toString();
        final cat = (data['category'] ?? 'Other').toString();
        _category = _docCategories.contains(cat) ? cat : 'Other';
        _numberCtrl.text = (data['docNumber'] ?? '').toString();
        _holderCtrl.text = (data['holderName'] ?? '').toString();
        _issuerCtrl.text = (data['issuer'] ?? '').toString();
        _issueCtrl.text = (data['issueDate'] ?? '').toString();
        _expiryCtrl.text = (data['expiryDate'] ?? '').toString();
        _notesCtrl.text = (data['notes'] ?? '').toString();
        final kd = data['keyDetails'] as List? ?? [];
        _detailsCtrl.text = kd.map((e) => e.toString()).join('\n');
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _extracting = false);
    }
  }

  Future<void> _save() async {
    if (_titleCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Document title is required.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final payload = {
        'title': _titleCtrl.text.trim(),
        'category': _category,
        'docNumber': _numberCtrl.text.trim(),
        'holderName': _holderCtrl.text.trim(),
        'issuer': _issuerCtrl.text.trim(),
        'issueDate': _issueCtrl.text.trim(),
        'expiryDate': _expiryCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
        'keyDetails': _detailsCtrl.text
            .split('\n')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
      };
      if (widget.existing != null) {
        await widget.db.updateDocument(widget.existing!.id, payload);
      } else {
        await widget.db.createDocument(widget.uid, payload);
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
        widget.existing != null ? 'Edit document' : 'Add or scan document',
        style: GoogleFonts.outfit(color: CockpitColors.bright, fontWeight: FontWeight.w600),
      ),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.existing == null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: cockpitCardDecoration(radius: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: _extracting ? null : _scanFile,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF006780),
                              foregroundColor: const Color(0xFFE2F6FF),
                              shape: const StadiumBorder(),
                            ),
                            icon: const Icon(Icons.upload_file_rounded, size: 17),
                            label: Text(_extracting ? 'Scanning...' : 'Upload File'),
                          ),
                          OutlinedButton(
                            onPressed: _extracting || _rawTextCtrl.text.trim().isEmpty
                                ? null
                                : () => _extract(),
                            child: const Text('Extract Text'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _rawTextCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Or paste policy / ticket text',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: _docCategories
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) => setState(() => _category = v ?? 'Other'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                        controller: _numberCtrl,
                        decoration: const InputDecoration(labelText: 'Document Number')),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                        controller: _holderCtrl,
                        decoration: const InputDecoration(labelText: 'Holder / Vehicle')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                        controller: _issuerCtrl,
                        decoration: const InputDecoration(labelText: 'Issuer')),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                        controller: _issueCtrl,
                        decoration: const InputDecoration(labelText: 'Issue (YYYY-MM-DD)')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                        controller: _expiryCtrl,
                        decoration: const InputDecoration(labelText: 'Expiry (YYYY-MM-DD)')),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _detailsCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Key details (one per line)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Notes'),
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
                  : 'Save Document'),
        ),
      ],
    );
  }
}
