import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/cockpit_graphics.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({
    super.key,
    required this.api,
    required this.trips,
    required this.documents,
    required this.services,
    required this.savedMaps,
    this.queuedPrompt,
    required this.onConsumeQueuedPrompt,
  });

  final ApiService api;
  final List<Trip> trips;
  final List<TravelDocument> documents;
  final List<VehicleService> services;
  final List<SavedMap> savedMaps;
  final String? queuedPrompt;
  final VoidCallback onConsumeQueuedPrompt;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<ChatMessage> _messages = [
    const ChatMessage(
      id: 'welcome',
      role: 'assistant',
      content:
          'Ask me anything about your saved trips, EV charging legs, document expiries, or vehicle maintenance schedules.',
    ),
  ];
  bool _sending = false;

  static const _starterPrompts = [
    'Check my expiring documents',
    'Plan EV charging stops for my next trip',
    'Give me a pre-trip safety checklist',
    'Summarize upcoming service reminders',
  ];

  @override
  void initState() {
    super.initState();
    _consumeQueuedIfAny();
  }

  @override
  void didUpdateWidget(covariant AssistantScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.queuedPrompt != null && widget.queuedPrompt != oldWidget.queuedPrompt) {
      _consumeQueuedIfAny();
    }
  }

  void _consumeQueuedIfAny() {
    final prompt = widget.queuedPrompt?.trim();
    if (prompt != null && prompt.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onConsumeQueuedPrompt();
        _send(prompt);
      });
    }
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  String _buildContextSummary() {
    final tripLines = widget.trips
        .take(8)
        .map((t) => '- Trip: ${t.title} (${t.origin} → ${t.destination}, ${t.vehicleMode}, ${t.days}d)')
        .join('\n');
    final docLines = widget.documents
        .take(10)
        .map((d) => '- Doc: ${d.title} (${d.category}, exp: ${d.expiryDate.isEmpty ? 'none' : d.expiryDate})')
        .join('\n');
    final svcLines = widget.services
        .take(8)
        .map((s) => '- Service: ${s.vehicleName} / ${s.serviceName} (due: ${s.expiryDate.isEmpty ? 'none' : s.expiryDate})')
        .join('\n');
    return [tripLines, docLines, svcLines].where((s) => s.isNotEmpty).join('\n');
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _sending) return;
    _inputCtrl.clear();

    final userMsg = ChatMessage(
      id: 'u_${DateTime.now().millisecondsSinceEpoch}',
      role: 'user',
      content: trimmed,
    );
    final botId = 'a_${DateTime.now().millisecondsSinceEpoch + 1}';

    setState(() {
      _messages.add(userMsg);
      _messages.add(ChatMessage(id: botId, role: 'assistant', content: ''));
      _sending = true;
    });

    try {
      String buffer = '';
      final stream = widget.api.streamAssistantChat(
        messages: _messages
            .where((m) => m.id != botId)
            .map((m) => {'role': m.role, 'content': m.content})
            .toList(),
        contextSummary: _buildContextSummary(),
      );

      await for (final evt in stream) {
        if (!mounted) break;
        if (evt['type'] == 'delta') {
          buffer += (evt['text'] ?? '').toString();
          final idx = _messages.indexWhere((m) => m.id == botId);
          if (idx >= 0) {
            setState(() => _messages[idx] = ChatMessage(id: botId, role: 'assistant', content: buffer));
          }
        } else if (evt['type'] == 'done') {
          final idx = _messages.indexWhere((m) => m.id == botId);
          if (idx >= 0) {
            setState(() => _messages[idx] =
                ChatMessage(id: botId, role: 'assistant', content: (evt['reply'] ?? buffer).toString()));
          }
        } else if (evt['type'] == 'error') {
          final idx = _messages.indexWhere((m) => m.id == botId);
          if (idx >= 0) {
            setState(() => _messages[idx] = ChatMessage(
                id: botId, role: 'assistant', content: 'Error: ${evt['error']}'));
          }
        }
      }
    } catch (e) {
      final idx = _messages.indexWhere((m) => m.id == botId);
      if (idx >= 0 && mounted) {
        setState(() => _messages[idx] =
            ChatMessage(id: botId, role: 'assistant', content: 'Connection error: $e'));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).size.width >= 720 ? 28.0 : 16.0;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1260),
        child: Padding(
          padding: EdgeInsets.all(pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          // Gradient header banner with animated AI waveform
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: cockpitGradientDecoration(
              CockpitColors.gradCyan,
              borderColor: CockpitColors.cyan.withValues(alpha: 0.35),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Travel Assistant',
                        style: GoogleFonts.outfit(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: CockpitColors.bright,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Context-aware co-pilot synced with ${widget.trips.length} trips, ${widget.documents.length} documents, and ${widget.services.length} services.',
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFFD6F4FF)),
                      ),
                    ],
                  ),
                ),
                if (MediaQuery.of(context).size.width >= 680) ...[
                  const SizedBox(width: 16),
                  const SizedBox(width: 180, child: AiWaveformBar()),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Quick-prompt starter chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final prompt in _starterPrompts)
                ActionChip(
                  onPressed: _sending ? null : () => _send(prompt),
                  backgroundColor: CockpitColors.surfaceLow,
                  side: const BorderSide(color: CockpitColors.border),
                  avatar: const Icon(Icons.bolt_rounded, size: 15, color: CockpitColors.mint),
                  label: Text(
                    prompt,
                    style: const TextStyle(fontSize: 12, color: CockpitColors.text),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: cockpitCardDecoration(),
              child: ListView.builder(
                controller: _scrollCtrl,
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  final isUser = msg.role == 'user';
                  return Align(
                    alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      constraints: const BoxConstraints(maxWidth: 640),
                      decoration: BoxDecoration(
                        color: isUser
                            ? CockpitColors.mint.withValues(alpha: 0.16)
                            : CockpitColors.surfaceLow,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isUser
                              ? CockpitColors.mint.withValues(alpha: 0.5)
                              : CockpitColors.border,
                        ),
                      ),
                      child: isUser
                          ? Text(msg.content, style: const TextStyle(color: CockpitColors.bright))
                          : msg.content.isEmpty
                              ? const Text('Thinking...', style: TextStyle(color: CockpitColors.muted))
                              : MarkdownBody(
                                  data: msg.content,
                                  styleSheet: MarkdownStyleSheet(
                                    p: const TextStyle(color: CockpitColors.text, fontSize: 13.5),
                                    strong: const TextStyle(
                                        color: CockpitColors.bright, fontWeight: FontWeight.w700),
                                    listBullet: const TextStyle(color: CockpitColors.mint),
                                  ),
                                ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _inputCtrl,
                  onSubmitted: _send,
                  decoration: const InputDecoration(
                    hintText: 'Ask about your trips, charging stops, or document renewals...',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: _sending ? null : () => _send(_inputCtrl.text),
                style: FilledButton.styleFrom(
                  backgroundColor: CockpitColors.mint,
                  foregroundColor: CockpitColors.mintInk,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.send_rounded, size: 17),
                label: const Text('Send'),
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
