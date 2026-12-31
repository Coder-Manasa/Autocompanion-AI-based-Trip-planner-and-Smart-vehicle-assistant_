import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';
import '../services/api_service.dart';
import '../services/date_utils.dart';
import '../services/db_service.dart';
import '../theme.dart';
import '../widgets/cockpit_graphics.dart';
import 'assistant_screen.dart';
import 'dashboard_screen.dart';
import 'documents_screen.dart';
import 'maps_screen.dart';
import 'notifications_screen.dart';
import 'services_screen.dart';
import 'trip_planner_screen.dart';
import 'trips_library_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.uid,
    required this.profile,
    required this.db,
    required this.onSignOut,
  });

  final String uid;
  final UserProfile profile;
  final DbService db;
  final VoidCallback onSignOut;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final ApiService _api = ApiService();
  ActiveView _activeView = ActiveView.dashboard;

  List<Trip> _trips = [];
  List<TravelDocument> _documents = [];
  List<VehicleService> _services = [];
  List<SavedMap> _savedMaps = [];
  Set<String> _dismissedAlerts = {};

  String? _selectedTripId;
  TripPlannerDraft? _plannerDraft;
  String? _queuedPrompt;
  String? _bannerError;

  final List<StreamSubscription<dynamic>> _subs = [];

  @override
  void initState() {
    super.initState();
    _loadDismissed();
    _subs.add(widget.db.watchTrips(widget.uid).listen(
      (rows) => setState(() => _trips = rows),
      onError: (Object e) => setState(() => _bannerError = e.toString()),
    ));
    _subs.add(widget.db.watchDocuments(widget.uid).listen(
      (rows) => setState(() => _documents = rows),
      onError: (Object e) => setState(() => _bannerError = e.toString()),
    ));
    _subs.add(widget.db.watchServices(widget.uid).listen(
      (rows) => setState(() => _services = rows),
      onError: (Object e) => setState(() => _bannerError = e.toString()),
    ));
    _subs.add(widget.db.watchSavedMaps(widget.uid).listen(
      (rows) => setState(() => _savedMaps = rows),
      onError: (Object e) => setState(() => _bannerError = e.toString()),
    ));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  Future<void> _loadDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('dismissed_alerts') ?? [];
    if (mounted) setState(() => _dismissedAlerts = saved.toSet());
  }

  Future<void> _saveDismissed(Set<String> next) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('dismissed_alerts', next.toList());
  }

  List<AppNotification> _computeNotifications() {
    final list = <AppNotification>[];
    for (final s in _services) {
      final info = getExpiryStatus(s.expiryDate);
      if (info.status == ExpiryStatusType.expired || info.status == ExpiryStatusType.expiring) {
        list.add(AppNotification(
          id: 'svc_${s.id}_${s.expiryDate}',
          type: 'service',
          severity: info.status == ExpiryStatusType.expired ? 'expired' : 'expiring',
          title: info.status == ExpiryStatusType.expired ? 'Service Expired' : 'Service Expiring Soon',
          subtitle: '${s.vehicleName} · ${s.serviceName}',
          daysLabel: info.label,
          targetView: ActiveView.services,
          targetId: s.id,
        ));
      }
    }
    for (final d in _documents) {
      final info = getExpiryStatus(d.expiryDate);
      if (info.status == ExpiryStatusType.expired || info.status == ExpiryStatusType.expiring) {
        list.add(AppNotification(
          id: 'doc_${d.id}_${d.expiryDate}',
          type: 'document',
          severity: info.status == ExpiryStatusType.expired ? 'expired' : 'expiring',
          title: info.status == ExpiryStatusType.expired ? 'Document Expired' : 'Document Expiring Soon',
          subtitle: '${d.title} (${d.category})',
          daysLabel: info.label,
          targetView: ActiveView.documents,
          targetId: d.id,
        ));
      }
    }
    for (final t in _trips) {
      if (t.status != 'upcoming' || t.startDate.isEmpty) continue;
      final daysUntil = getDaysUntilExpiry(t.startDate);
      if (daysUntil != null && daysUntil >= 0 && daysUntil <= 7) {
        list.add(AppNotification(
          id: 'trip_${t.id}_${t.startDate}',
          type: 'trip',
          severity: 'upcoming',
          title: 'Upcoming Trip: ${t.title}',
          subtitle: '${t.origin} → ${t.destination} · ${t.vehicleMode}',
          daysLabel: daysUntil == 0 ? 'Starts today' : 'In ${daysUntil}d',
          targetView: ActiveView.trips,
          targetId: t.id,
        ));
      }
    }
    const order = {'expired': 0, 'expiring': 1, 'upcoming': 2};
    list.sort((a, b) => (order[a.severity] ?? 3).compareTo(order[b.severity] ?? 3));
    return list;
  }

  void _navigate(ActiveView view, [String? targetId]) {
    setState(() {
      if (view == ActiveView.trips && targetId != null) {
        _selectedTripId = targetId;
      }
      _activeView = view;
    });
  }

  void _startPlanning([TripPlannerDraft? draft]) {
    setState(() {
      _plannerDraft = draft;
      _activeView = ActiveView.planner;
    });
  }

  void _askAssistant(String prompt) {
    setState(() {
      _queuedPrompt = prompt;
      _activeView = ActiveView.assistant;
    });
  }

  @override
  Widget build(BuildContext context) {
    final notifications = _computeNotifications();
    final activeAlerts = notifications.where((n) => !_dismissedAlerts.contains(n.id)).toList();
    final isWide = MediaQuery.of(context).size.width >= 960;

    final navItems = [
      (ActiveView.dashboard, 'Dashboard', Icons.dashboard_rounded),
      (ActiveView.planner, 'Trip Planner', Icons.route_rounded),
      (ActiveView.trips, 'Trips Library', Icons.luggage_rounded),
      (ActiveView.documents, 'Documents', Icons.folder_shared_rounded),
      (ActiveView.services, 'Service Log', Icons.build_rounded),
      (ActiveView.maps, 'Saved Maps', Icons.map_rounded),
      (ActiveView.notifications, 'Alerts', Icons.notifications_rounded),
      (ActiveView.assistant, 'AI Assistant', Icons.chat_bubble_rounded),
    ];

    Widget sidebarContent(bool closeDrawer) => Container(
          width: 264,
          decoration: const BoxDecoration(
            gradient: CockpitColors.sidebarGradient,
            border: Border(right: BorderSide(color: CockpitColors.border)),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: CockpitColors.mint,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.directions_car_rounded,
                            color: CockpitColors.mintInk, size: 18),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'AutoCompanion',
                        style: GoogleFonts.outfit(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: CockpitColors.bright,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        if (closeDrawer) Navigator.of(context).pop();
                        _startPlanning();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: CockpitColors.mint,
                        foregroundColor: CockpitColors.mintInk,
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('New Trip', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    children: [
                      for (final (view, label, icon) in navItems)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: ListTile(
                            dense: true,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            selected: _activeView == view,
                            selectedTileColor: CockpitColors.mint.withValues(alpha: 0.14),
                            leading: Icon(
                              icon,
                              size: 19,
                              color: _activeView == view
                                  ? CockpitColors.mint
                                  : CockpitColors.muted,
                            ),
                            title: Text(
                              label,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: _activeView == view ? FontWeight.w600 : FontWeight.w500,
                                color: _activeView == view
                                    ? CockpitColors.bright
                                    : CockpitColors.softText,
                              ),
                            ),
                            trailing: view == ActiveView.notifications && activeAlerts.isNotEmpty
                                ? Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: const BoxDecoration(
                                      color: CockpitColors.roseBtn,
                                      shape: BoxShape.rectangle,
                                      borderRadius: BorderRadius.all(Radius.circular(99)),
                                    ),
                                    child: Text(
                                      '${activeAlerts.length}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: CockpitColors.roseText,
                                      ),
                                    ),
                                  )
                                : null,
                            onTap: () {
                              if (closeDrawer) Navigator.of(context).pop();
                              _navigate(view);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: CockpitColors.border),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: CockpitColors.surfaceLow,
                        child: Text(
                          widget.profile.displayName.isNotEmpty
                              ? widget.profile.displayName[0].toUpperCase()
                              : 'T',
                          style: const TextStyle(
                            color: CockpitColors.mint,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.profile.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: CockpitColors.bright,
                              ),
                            ),
                            Tooltip(
                              message: widget.profile.email,
                              child: Text(
                                widget.profile.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11, color: CockpitColors.muted),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Sign out',
                        onPressed: widget.onSignOut,
                        icon: const Icon(Icons.logout_rounded, size: 18, color: CockpitColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

    Widget activeBody() {
      switch (_activeView) {
        case ActiveView.dashboard:
          return DashboardScreen(
            trips: _trips,
            documents: _documents,
            services: _services,
            savedMaps: _savedMaps,
            notifications: activeAlerts,
            onNavigate: _navigate,
            onStartPlanning: _startPlanning,
            onOpenTrip: (t) => _navigate(ActiveView.trips, t.id),
          );
        case ActiveView.planner:
          return TripPlannerScreen(
            uid: widget.uid,
            db: widget.db,
            api: _api,
            initialDraft: _plannerDraft,
            documents: _documents,
            onSaved: (id) => _navigate(ActiveView.trips, id),
          );
        case ActiveView.trips:
          return TripsLibraryScreen(
            trips: _trips,
            selectedTripId: _selectedTripId,
            db: widget.db,
            onSelectTrip: (id) => setState(() => _selectedTripId = id),
            onPlanNew: () => _startPlanning(),
            onAskAboutTrip: _askAssistant,
            onError: (e) => setState(() => _bannerError = e),
          );
        case ActiveView.documents:
          return DocumentsScreen(
            uid: widget.uid,
            documents: _documents,
            db: widget.db,
            api: _api,
            onAskAboutDocument: _askAssistant,
            onError: (e) => setState(() => _bannerError = e),
          );
        case ActiveView.services:
          return ServicesScreen(
            uid: widget.uid,
            services: _services,
            defaultCurrency: widget.profile.defaultCurrency,
            db: widget.db,
            onAskAboutService: _askAssistant,
            onError: (e) => setState(() => _bannerError = e),
          );
        case ActiveView.maps:
          return MapsScreen(
            uid: widget.uid,
            trips: _trips,
            savedMaps: _savedMaps,
            db: widget.db,
            onError: (e) => setState(() => _bannerError = e),
          );
        case ActiveView.notifications:
          return NotificationsScreen(
            notifications: notifications,
            dismissedIds: _dismissedAlerts,
            onDismiss: (id) {
              final next = {..._dismissedAlerts, id};
              setState(() => _dismissedAlerts = next);
              _saveDismissed(next);
            },
            onDismissAll: () {
              final next = {..._dismissedAlerts, ...notifications.map((n) => n.id)};
              setState(() => _dismissedAlerts = next);
              _saveDismissed(next);
            },
            onRestoreAll: () {
              setState(() => _dismissedAlerts = {});
              _saveDismissed({});
            },
            onNavigate: _navigate,
            onAskAssistant: _askAssistant,
          );
        case ActiveView.assistant:
          return AssistantScreen(
            api: _api,
            trips: _trips,
            documents: _documents,
            services: _services,
            savedMaps: _savedMaps,
            queuedPrompt: _queuedPrompt,
            onConsumeQueuedPrompt: () => setState(() => _queuedPrompt = null),
          );
      }
    }

    return MovingAmbientBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        drawer: isWide ? null : Drawer(child: sidebarContent(true)),
        appBar: isWide
            ? null
            : AppBar(
                backgroundColor: CockpitColors.bgHeader,
                title: Text(
                  'AutoCompanion',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: CockpitColors.bright),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.notifications_rounded, color: CockpitColors.bright),
                    onPressed: () => _navigate(ActiveView.notifications),
                  ),
                ],
              ),
        body: Row(
          children: [
            if (isWide) sidebarContent(false),
            Expanded(
              child: Column(
                children: [
                  if (_bannerError != null)
                    Container(
                      margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: cockpitGradientDecoration(
                        CockpitColors.gradRose,
                        borderColor: CockpitColors.rose.withValues(alpha: 0.4),
                        radius: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _bannerError!,
                              style: const TextStyle(color: CockpitColors.roseText, fontSize: 12.5),
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(() => _bannerError = null),
                            icon: const Icon(Icons.close_rounded,
                                size: 16, color: CockpitColors.roseText),
                          ),
                        ],
                      ),
                    ),
                  Expanded(child: activeBody()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
