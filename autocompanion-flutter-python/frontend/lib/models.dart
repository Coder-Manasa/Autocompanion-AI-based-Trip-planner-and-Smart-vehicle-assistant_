enum ActiveView {
  dashboard,
  planner,
  trips,
  documents,
  services,
  maps,
  notifications,
  assistant,
}

enum ExpiryStatusType { valid, expiring, expired, none }

class ExpiryInfo {
  final ExpiryStatusType status;
  final int? daysLeft;
  final String label;

  const ExpiryInfo({
    required this.status,
    required this.daysLeft,
    required this.label,
  });
}

class UserProfile {
  final String uid;
  final String displayName;
  final String email;
  final String photoURL;
  final String defaultVehicle;
  final String defaultCurrency;

  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.photoURL,
    required this.defaultVehicle,
    required this.defaultCurrency,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      uid: (map['uid'] ?? '').toString(),
      displayName: (map['displayName'] ?? 'Traveler').toString(),
      email: (map['email'] ?? '').toString(),
      photoURL: (map['photoURL'] ?? '').toString(),
      defaultVehicle: (map['defaultVehicle'] ?? 'EV').toString(),
      defaultCurrency: (map['defaultCurrency'] ?? 'INR').toString(),
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'photoURL': photoURL,
        'defaultVehicle': defaultVehicle,
        'defaultCurrency': defaultCurrency,
      };
}

class ItineraryStop {
  final String time;
  final String name;
  final String description;
  final String category;
  final double estimatedCost;
  final bool completed;

  const ItineraryStop({
    required this.time,
    required this.name,
    required this.description,
    required this.category,
    required this.estimatedCost,
    this.completed = false,
  });

  ItineraryStop copyWith({bool? completed}) => ItineraryStop(
        time: time,
        name: name,
        description: description,
        category: category,
        estimatedCost: estimatedCost,
        completed: completed ?? this.completed,
      );

  factory ItineraryStop.fromMap(Map<String, dynamic> map) => ItineraryStop(
        time: (map['time'] ?? '').toString(),
        name: (map['name'] ?? 'Stop').toString(),
        description: (map['description'] ?? '').toString(),
        category: (map['category'] ?? 'Landmark').toString(),
        estimatedCost: (map['estimatedCost'] is num) ? (map['estimatedCost'] as num).toDouble() : 0,
        completed: map['completed'] == true,
      );

  Map<String, dynamic> toMap() => {
        'time': time,
        'name': name,
        'description': description,
        'category': category,
        'estimatedCost': estimatedCost,
        'completed': completed,
      };
}

class ItineraryDay {
  final int day;
  final String theme;
  final List<ItineraryStop> stops;

  const ItineraryDay({
    required this.day,
    required this.theme,
    required this.stops,
  });

  ItineraryDay copyWith({List<ItineraryStop>? stops}) =>
      ItineraryDay(day: day, theme: theme, stops: stops ?? this.stops);

  factory ItineraryDay.fromMap(Map<String, dynamic> map) => ItineraryDay(
        day: (map['day'] is num) ? (map['day'] as num).toInt() : 1,
        theme: (map['theme'] ?? '').toString(),
        stops: (map['stops'] as List? ?? [])
            .whereType<Map>()
            .map((s) => ItineraryStop.fromMap(Map<String, dynamic>.from(s)))
            .toList(),
      );

  Map<String, dynamic> toMap() => {
        'day': day,
        'theme': theme,
        'stops': stops.map((s) => s.toMap()).toList(),
      };
}

class ChecklistItem {
  final String id;
  final String label;
  final String category;
  final bool done;

  const ChecklistItem({
    required this.id,
    required this.label,
    required this.category,
    this.done = false,
  });

  ChecklistItem copyWith({bool? done}) =>
      ChecklistItem(id: id, label: label, category: category, done: done ?? this.done);

  factory ChecklistItem.fromMap(Map<String, dynamic> map, int index) => ChecklistItem(
        id: (map['id'] ?? 'item_$index').toString(),
        label: (map['label'] ?? 'Checklist item').toString(),
        category: (map['category'] ?? 'Packing').toString(),
        done: map['done'] == true,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'category': category,
        'done': done,
      };
}

class BudgetBreakdown {
  final double fuelOrTransit;
  final double stays;
  final double food;
  final double activitiesAndTolls;

  const BudgetBreakdown({
    required this.fuelOrTransit,
    required this.stays,
    required this.food,
    required this.activitiesAndTolls,
  });

  factory BudgetBreakdown.fromMap(Map<String, dynamic>? map) {
    double numVal(String k) => (map?[k] is num) ? (map![k] as num).toDouble() : 0;
    return BudgetBreakdown(
      fuelOrTransit: numVal('fuelOrTransit'),
      stays: numVal('stays'),
      food: numVal('food'),
      activitiesAndTolls: numVal('activitiesAndTolls'),
    );
  }

  Map<String, dynamic> toMap() => {
        'fuelOrTransit': fuelOrTransit,
        'stays': stays,
        'food': food,
        'activitiesAndTolls': activitiesAndTolls,
      };
}

class Trip {
  final String id;
  final String ownerId;
  final String title;
  final String origin;
  final String destination;
  final String startDate;
  final int days;
  final int travelers;
  final String vehicleMode;
  final String budgetTier;
  final String currency;
  final String status;
  final String summary;
  final String totalDistance;
  final String estimatedDuration;
  final double estimatedBudget;
  final BudgetBreakdown budgetBreakdown;
  final List<ItineraryDay> itineraryDays;
  final List<ChecklistItem> checklist;
  final List<String> safetyTips;
  final int createdAtSeconds;

  const Trip({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.origin,
    required this.destination,
    required this.startDate,
    required this.days,
    required this.travelers,
    required this.vehicleMode,
    required this.budgetTier,
    required this.currency,
    required this.status,
    required this.summary,
    required this.totalDistance,
    required this.estimatedDuration,
    required this.estimatedBudget,
    required this.budgetBreakdown,
    required this.itineraryDays,
    required this.checklist,
    required this.safetyTips,
    this.createdAtSeconds = 0,
  });

  factory Trip.fromMap(String id, Map<String, dynamic> map) {
    final rawChecklist = map['checklist'] as List? ?? [];
    final ts = map['createdAt'];
    int secs = 0;
    if (ts != null) {
      try {
        secs = (ts as dynamic).seconds as int? ?? 0;
      } catch (_) {}
    }
    return Trip(
      id: id,
      ownerId: (map['ownerId'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      origin: (map['origin'] ?? '').toString(),
      destination: (map['destination'] ?? '').toString(),
      startDate: (map['startDate'] ?? '').toString(),
      days: (map['days'] is num) ? (map['days'] as num).toInt() : 1,
      travelers: (map['travelers'] is num) ? (map['travelers'] as num).toInt() : 1,
      vehicleMode: (map['vehicleMode'] ?? 'EV').toString(),
      budgetTier: (map['budgetTier'] ?? 'Moderate').toString(),
      currency: (map['currency'] ?? 'INR').toString(),
      status: (map['status'] ?? 'upcoming').toString(),
      summary: (map['summary'] ?? '').toString(),
      totalDistance: (map['totalDistance'] ?? '').toString(),
      estimatedDuration: (map['estimatedDuration'] ?? '').toString(),
      estimatedBudget: (map['estimatedBudget'] is num) ? (map['estimatedBudget'] as num).toDouble() : 0,
      budgetBreakdown: BudgetBreakdown.fromMap(
        map['budgetBreakdown'] is Map ? Map<String, dynamic>.from(map['budgetBreakdown'] as Map) : null,
      ),
      itineraryDays: (map['itineraryDays'] as List? ?? [])
          .whereType<Map>()
          .map((d) => ItineraryDay.fromMap(Map<String, dynamic>.from(d)))
          .toList(),
      checklist: [
        for (int i = 0; i < rawChecklist.length; i++)
          if (rawChecklist[i] is Map)
            ChecklistItem.fromMap(Map<String, dynamic>.from(rawChecklist[i] as Map), i),
      ],
      safetyTips: (map['safetyTips'] as List? ?? []).map((t) => t.toString()).toList(),
      createdAtSeconds: secs,
    );
  }
}

class TravelDocument {
  final String id;
  final String ownerId;
  final String title;
  final String category;
  final String docNumber;
  final String holderName;
  final String issuer;
  final String issueDate;
  final String expiryDate;
  final String notes;
  final List<String> keyDetails;

  const TravelDocument({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.category,
    required this.docNumber,
    required this.holderName,
    required this.issuer,
    required this.issueDate,
    required this.expiryDate,
    required this.notes,
    required this.keyDetails,
  });

  factory TravelDocument.fromMap(String id, Map<String, dynamic> map) => TravelDocument(
        id: id,
        ownerId: (map['ownerId'] ?? '').toString(),
        title: (map['title'] ?? 'Untitled Document').toString(),
        category: (map['category'] ?? 'Other').toString(),
        docNumber: (map['docNumber'] ?? '').toString(),
        holderName: (map['holderName'] ?? '').toString(),
        issuer: (map['issuer'] ?? '').toString(),
        issueDate: (map['issueDate'] ?? '').toString(),
        expiryDate: (map['expiryDate'] ?? '').toString(),
        notes: (map['notes'] ?? '').toString(),
        keyDetails: (map['keyDetails'] as List? ?? []).map((k) => k.toString()).toList(),
      );
}

class VehicleService {
  final String id;
  final String ownerId;
  final String vehicleName;
  final String serviceName;
  final String serviceDate;
  final String expiryDate;
  final double odometerKm;
  final double cost;
  final String notes;

  const VehicleService({
    required this.id,
    required this.ownerId,
    required this.vehicleName,
    required this.serviceName,
    required this.serviceDate,
    required this.expiryDate,
    required this.odometerKm,
    required this.cost,
    required this.notes,
  });

  factory VehicleService.fromMap(String id, Map<String, dynamic> map) => VehicleService(
        id: id,
        ownerId: (map['ownerId'] ?? '').toString(),
        vehicleName: (map['vehicleName'] ?? 'My Vehicle').toString(),
        serviceName: (map['serviceName'] ?? 'General Service').toString(),
        serviceDate: (map['serviceDate'] ?? '').toString(),
        expiryDate: (map['expiryDate'] ?? '').toString(),
        odometerKm: (map['odometerKm'] is num) ? (map['odometerKm'] as num).toDouble() : 0,
        cost: (map['cost'] is num) ? (map['cost'] as num).toDouble() : 0,
        notes: (map['notes'] ?? '').toString(),
      );
}

class SavedMap {
  final String id;
  final String ownerId;
  final String title;
  final String origin;
  final String destination;
  final String distanceText;
  final String durationText;
  final List<String> waypoints;
  final String routeNotes;
  final String sourceTripId;
  final int createdAtSeconds;

  const SavedMap({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.origin,
    required this.destination,
    required this.distanceText,
    required this.durationText,
    required this.waypoints,
    required this.routeNotes,
    required this.sourceTripId,
    this.createdAtSeconds = 0,
  });

  factory SavedMap.fromMap(String id, Map<String, dynamic> map) {
    final ts = map['createdAt'];
    int secs = 0;
    if (ts != null) {
      try {
        secs = (ts as dynamic).seconds as int? ?? 0;
      } catch (_) {}
    }
    return SavedMap(
      id: id,
      ownerId: (map['ownerId'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      origin: (map['origin'] ?? '').toString(),
      destination: (map['destination'] ?? '').toString(),
      distanceText: (map['distanceText'] ?? '').toString(),
      durationText: (map['durationText'] ?? '').toString(),
      waypoints: (map['waypoints'] as List? ?? []).map((w) => w.toString()).toList(),
      routeNotes: (map['routeNotes'] ?? '').toString(),
      sourceTripId: (map['sourceTripId'] ?? '').toString(),
      createdAtSeconds: secs,
    );
  }
}

class AppNotification {
  final String id;
  final String type; // service | document | trip
  final String severity; // expired | expiring | upcoming
  final String title;
  final String subtitle;
  final String daysLabel;
  final ActiveView targetView;
  final String? targetId;

  const AppNotification({
    required this.id,
    required this.type,
    required this.severity,
    required this.title,
    required this.subtitle,
    required this.daysLabel,
    required this.targetView,
    this.targetId,
  });
}

class TripPlannerDraft {
  final String origin;
  final String destination;
  final String startDate;
  final int days;
  final int travelers;
  final String vehicleMode;
  final String budgetTier;
  final String currency;
  final String interests;
  final String notes;

  const TripPlannerDraft({
    this.origin = '',
    this.destination = '',
    this.startDate = '',
    this.days = 3,
    this.travelers = 2,
    this.vehicleMode = 'EV',
    this.budgetTier = 'Moderate',
    this.currency = 'INR',
    this.interests = '',
    this.notes = '',
  });
}

class ChatMessage {
  final String id;
  final String role; // user | assistant
  final String content;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
  });
}
