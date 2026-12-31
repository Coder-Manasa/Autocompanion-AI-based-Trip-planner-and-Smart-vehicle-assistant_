import '../models.dart';

const String heroImageAsset = 'assets/images/hero_roadtrip_scenic.jpg';

class RouteTemplate {
  final String id;
  final String title;
  final String subtitle;
  final String distance;
  final String daysLabel;
  final String imageAsset;
  final TripPlannerDraft draft;

  const RouteTemplate({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.distance,
    required this.daysLabel,
    required this.imageAsset,
    required this.draft,
  });
}

const List<RouteTemplate> routeTemplates = [
  RouteTemplate(
    id: 'coastal-loop',
    title: 'Pacific Coast Cliff Drive',
    subtitle: 'Ocean overlooks, coastal towns, and fast-charge stops.',
    distance: '720 km',
    daysLabel: '4 days',
    imageAsset: 'assets/images/dest_coastal_highway.jpg',
    draft: TripPlannerDraft(
      origin: 'San Francisco',
      destination: 'Santa Barbara',
      days: 4,
      travelers: 2,
      vehicleMode: 'EV',
      budgetTier: 'Comfort',
      interests: 'Scenic coastal viewpoints, boutique cafes, beach sunsets, reliable DC fast chargers',
    ),
  ),
  RouteTemplate(
    id: 'alpine-pass',
    title: 'Alpine High Pass Circuit',
    subtitle: 'Mountain hairpins, glacial valleys, and border compliance.',
    distance: '540 km',
    daysLabel: '3 days',
    imageAsset: 'assets/images/dest_alpine_pass.jpg',
    draft: TripPlannerDraft(
      origin: 'Zurich',
      destination: 'Innsbruck',
      days: 3,
      travelers: 2,
      vehicleMode: 'Hybrid',
      budgetTier: 'Moderate',
      interests: 'Mountain passes, hiking trailheads, alpine lakes, toll vignette requirements',
    ),
  ),
  RouteTemplate(
    id: 'ev-corridor',
    title: 'Northern EV City Corridor',
    subtitle: 'Low-emission urban stops, hub charging, and rail backups.',
    distance: '480 km',
    daysLabel: '3 days',
    imageAsset: 'assets/images/dest_city_ev_stop.jpg',
    draft: TripPlannerDraft(
      origin: 'Amsterdam',
      destination: 'Hamburg',
      days: 3,
      travelers: 2,
      vehicleMode: 'EV',
      budgetTier: 'Comfort',
      interests: 'Clean architecture, EV charging plazas, historic waterfronts, low-emission zones',
    ),
  ),
];
