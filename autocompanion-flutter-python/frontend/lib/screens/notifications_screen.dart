import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models.dart';
import '../theme.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({
    super.key,
    required this.notifications,
    required this.dismissedIds,
    required this.onDismiss,
    required this.onDismissAll,
    required this.onRestoreAll,
    required this.onNavigate,
    required this.onAskAssistant,
  });

  final List<AppNotification> notifications;
  final Set<String> dismissedIds;
  final void Function(String id) onDismiss;
  final VoidCallback onDismissAll;
  final VoidCallback onRestoreAll;
  final void Function(ActiveView view, [String? targetId]) onNavigate;
  final void Function(String prompt) onAskAssistant;

  @override
  Widget build(BuildContext context) {
    final visible = notifications.where((n) => !dismissedIds.contains(n.id)).toList();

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
                'Expiry & Trip Alerts',
                style: GoogleFonts.outfit(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: CockpitColors.bright,
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  if (visible.isNotEmpty)
                    OutlinedButton(onPressed: onDismissAll, child: const Text('Dismiss All')),
                  if (dismissedIds.isNotEmpty)
                    OutlinedButton(onPressed: onRestoreAll, child: const Text('Restore Dismissed')),
                ],
              ),
              ],
                ),
              ),
              const SizedBox(height: 18),
          if (visible.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: cockpitCardDecoration(),
              child: const Center(
                child: Text(
                  'All clear — no active document, service, or upcoming trip alerts.',
                  style: TextStyle(color: CockpitColors.muted),
                ),
              ),
            )
          else
            for (final n in visible)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: cockpitCardDecoration(
                  borderColor: n.severity == 'expired'
                      ? CockpitColors.rose.withValues(alpha: 0.55)
                      : CockpitColors.border,
                ),
                child: Row(
                  children: [
                    Icon(
                      n.severity == 'expired'
                          ? Icons.error_rounded
                          : n.severity == 'expiring'
                              ? Icons.warning_amber_rounded
                              : Icons.event_available_rounded,
                      color: n.severity == 'expired'
                          ? CockpitColors.rose
                          : n.severity == 'expiring'
                              ? CockpitColors.cyan
                              : CockpitColors.mint,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(n.title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, color: CockpitColors.bright)),
                          Text('${n.subtitle} · ${n.daysLabel}',
                              style: const TextStyle(fontSize: 12.5, color: CockpitColors.muted)),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => onNavigate(n.targetView, n.targetId),
                      child: const Text('Open'),
                    ),
                    IconButton(
                      tooltip: 'Ask AI',
                      onPressed: () => onAskAssistant('Help me resolve this alert: ${n.title} — ${n.subtitle} (${n.daysLabel}).'),
                      icon: const Icon(Icons.chat_bubble_outline_rounded,
                          size: 18, color: CockpitColors.cyan),
                    ),
                    IconButton(
                      tooltip: 'Dismiss',
                      onPressed: () => onDismiss(n.id),
                      icon: const Icon(Icons.close_rounded, size: 18, color: CockpitColors.muted),
                    ),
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
