import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models.dart';
import '../services/api_service.dart';
import '../services/date_utils.dart';
import '../services/db_service.dart';
import '../theme.dart';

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
  final _titleCtrl = TextEditingController();
  final _numberCtrl = TextEditingController();
  final _holderCtrl = TextEditingController();
  final _issuerCtrl = TextEditingController();
  final _issueDateCtrl = TextEditingController();
  final _expiryDateCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _rawTextCtrl = TextEditingController();

  String _category = 'Vehicle';
  bool _extracting = false;
  bool _saving = false;
  String? _statusMsg;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _numberCtrl.dispose();
    _holderCtrl.dispose();
    _issuerCtrl.dispose();
    _issueDateCtrl.dispose();
    _expiryDateCtrl.dispose();
    _notesCtrl.dispose();
    _rawTextCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndExtract() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null) return;

    final ext = (file.extension ?? 'jpg').toLowerCase();
    final mime = ext == 'pdf'
        ? 'application/pdf'
        : ext == 'png'
            ? 'image/png'
            : ext == 'webp'
                ? 'image/webp'
                : 'image/jpeg';

    await _runExtract(base64Data: base64Encode(bytes), mimeType: mime);
  }

  Future<void> _runExtract({String? base64Data, String? mimeType}) async {
    setState(() {
      _extracting = true;
      _statusMsg = 'Extracting metadata via Python FastAPI...';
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
        _category = const ['Vehicle', 'Personal ID', 'Insurance', 'Travel Booking', 'Other']
                .contains(cat)
            ? cat
            : 'Other';
        _numberCtrl.text = (data['docNumber'] ?? '').toString();
        _holderCtrl.text = (data['holderName'] ?? '').toString();
        _issuerCtrl.text = (data['issuer'] ?? '').toString();
        _issueDateCtrl.text = (data['issueDate'] ?? '').toString();
        _expiryDateCtrl.text = (data['expiryDate'] ?? '').toString();
        _notesCtrl.text = (data['notes'] ?? '').toString();
        _statusMsg = 'Extraction complete — review and save.';
      });
    } catch (e) {
      setState(() => _statusMsg = null);
      widget.onError(e.toString());
    } finally {
      if (mounted) setState(() => _extracting = false);
    }
  }

  Future<void> _saveDoc() async {
    if (_titleCtrl.text.trim().isEmpty) {
      widget.onError('Document title is required.');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.db.createDocument(widget.uid, {
        'title': _titleCtrl.text.trim(),
        'category': _category,
        'docNumber': _numberCtrl.text.trim(),
        'holderName': _holderCtrl.text.trim(),
        'issuer': _issuerCtrl.text.trim(),
        'issueDate': _issueDateCtrl.text.trim(),
        'expiryDate': _expiryDateCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
        'keyDetails': const <String>[],
      });
      _titleCtrl.clear();
      _numberCtrl.clear();
      _holderCtrl.clear();
      _issuerCtrl.clear();
      _issueDateCtrl.clear();
      _expiryDateCtrl.clear();
      _notesCtrl.clear();
      _rawTextCtrl.clear();
      setState(() => _statusMsg = 'Saved to Firestore vault.');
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
            'Document Vault',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: CockpitColors.bright,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Scan images/PDFs or paste text to auto-extract document numbers and expiry dates.',
            style: TextStyle(fontSize: 13.5, color: CockpitColors.muted),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: cockpitCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: _extracting ? null : _pickAndExtract,
                      style: FilledButton.styleFrom(
                        backgroundColor: CockpitColors.cyan,
                        foregroundColor: CockpitColors.cyanInk,
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.document_scanner_rounded, size: 18),
                      label: const Text('Scan File (JPG/PNG/PDF)'),
                    ),
                    OutlinedButton(
                      onPressed: _extracting || _rawTextCtrl.text.trim().isEmpty
                          ? null
                          : () => _runExtract(),
                      child: const Text('Extract Pasted Text'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _rawTextCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Optional: paste raw policy or ticket text to extract',
                  ),
                ),
                if (_statusMsg != null) ...[
                  const SizedBox(height: 8),
                  Text(_statusMsg!, style: const TextStyle(color: CockpitColors.mint, fontSize: 12.5)),
                ],
                const Divider(height: 28, color: CockpitColors.border),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    SizedBox(
                      width: 240,
                      child: TextField(
                        controller: _titleCtrl,
                        decoration: const InputDecoration(labelText: 'Document Title'),
                      ),
                    ),
                    SizedBox(
                      width: 180,
                      child: DropdownButtonFormField<String>(
                        value: _category,
                        decoration: const InputDecoration(labelText: 'Category'),
                        items: const ['Vehicle', 'Personal ID', 'Insurance', 'Travel Booking', 'Other']
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) => setState(() => _category = v ?? 'Other'),
                      ),
                    ),
                    SizedBox(
                      width: 190,
                      child: TextField(
                        controller: _numberCtrl,
                        decoration: const InputDecoration(labelText: 'Document Number'),
                      ),
                    ),
                    SizedBox(
                      width: 190,
                      child: TextField(
                        controller: _holderCtrl,
                        decoration: const InputDecoration(labelText: 'Holder Name'),
                      ),
                    ),
                    SizedBox(
                      width: 190,
                      child: TextField(
                        controller: _issuerCtrl,
                        decoration: const InputDecoration(labelText: 'Issuer'),
                      ),
                    ),
                    SizedBox(
                      width: 165,
                      child: TextField(
                        controller: _issueDateCtrl,
                        decoration: const InputDecoration(labelText: 'Issue (YYYY-MM-DD)'),
                      ),
                    ),
                    SizedBox(
                      width: 165,
                      child: TextField(
                        controller: _expiryDateCtrl,
                        decoration: const InputDecoration(labelText: 'Expiry (YYYY-MM-DD)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _saving ? null : _saveDoc,
                  style: FilledButton.styleFrom(
                    backgroundColor: CockpitColors.mint,
                    foregroundColor: CockpitColors.mintInk,
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.save_rounded, size: 18),
                  label: Text(_saving ? 'Saving...' : 'Save Document'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Saved Documents (${widget.documents.length})',
              style: GoogleFonts.outfit(
                  fontSize: 18, fontWeight: FontWeight.w600, color: CockpitColors.bright)),
          const SizedBox(height: 12),
          for (final d in widget.documents)
            Builder(
              builder: (context) {
                final info = getExpiryStatus(d.expiryDate);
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
                            Text(d.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                    color: CockpitColors.bright)),
                            Text(
                              '${d.category}${d.docNumber.isNotEmpty ? ' · #${d.docNumber}' : ''}${d.expiryDate.isNotEmpty ? ' · Exp ${formatShortDate(d.expiryDate)}' : ''}',
                              style: const TextStyle(fontSize: 12.5, color: CockpitColors.muted),
                            ),
                          ],
                        ),
                      ),
                      Text(info.label, style: monoStyle(size: 11.5, color: color)),
                      IconButton(
                        tooltip: 'Ask AI about document',
                        onPressed: () => widget.onAskAboutDocument(
                            'What renewal steps or compliance notes should I know for "${d.title}" (${d.category}, expires ${d.expiryDate.isEmpty ? 'unspecified' : d.expiryDate})?'),
                        icon: const Icon(Icons.chat_bubble_outline_rounded,
                            size: 18, color: CockpitColors.cyan),
                      ),
                      IconButton(
                        tooltip: 'Delete document',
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
    );
  }
}
