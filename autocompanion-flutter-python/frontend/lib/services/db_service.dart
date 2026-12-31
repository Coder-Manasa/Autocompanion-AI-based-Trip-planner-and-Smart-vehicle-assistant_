import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import '../models.dart';

/// Mirrors src/lib/db.ts collection paths and field validation exactly.
class DbService {
  DbService()
      : _firestore = FirebaseFirestore.instanceFor(
          app: Firebase.app(),
          databaseId: DefaultFirebaseOptions.firestoreDatabaseId,
        );

  final FirebaseFirestore _firestore;
  final Random _random = Random();

  static const _vehicles = ['EV', 'Hybrid', 'Petrol/Diesel', 'Motorcycle', 'Transit/Flight'];
  static const _currencies = ['USD', 'EUR', 'GBP', 'INR', 'AUD', 'CAD'];
  static const _budgets = ['Budget', 'Moderate', 'Comfort', 'Luxury'];
  static const _docCategories = ['Vehicle', 'Personal ID', 'Insurance', 'Travel Booking', 'Other'];

  String _clip(Object? value, int maxLen) {
    final s = (value ?? '').toString().trim();
    return s.length > maxLen ? s.substring(0, maxLen) : s;
  }

  double _clamp(num value, num minVal, num maxVal) =>
      value.clamp(minVal, maxVal).toDouble();

  String _safeId(String prefix) {
    final ms = DateTime.now().millisecondsSinceEpoch;
    final rand = _random.nextInt(0xFFFFFF).toRadixString(36);
    return '${prefix}_${ms}_$rand';
  }

  Future<UserProfile> ensureUserProfile(User user) async {
    final ref = _firestore.collection('users').doc(user.uid);
    final snap = await ref.get();
    if (snap.exists && snap.data() != null) {
      return UserProfile.fromMap(snap.data()!);
    }

    final profile = UserProfile(
      uid: user.uid,
      displayName: _clip(user.displayName ?? user.email?.split('@').first ?? 'Traveler', 120),
      email: _clip(user.email ?? 'user@example.com', 200),
      photoURL: _clip(user.photoURL ?? '', 600),
      defaultVehicle: 'EV',
      defaultCurrency: 'INR',
    );
    await ref.set({
      ...profile.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return profile;
  }

  // --- Trips ---
  Stream<List<Trip>> watchTrips(String uid) {
    return _firestore
        .collection('trips')
        .where('ownerId', isEqualTo: uid)
        .limit(50)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => Trip.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.createdAtSeconds.compareTo(a.createdAtSeconds));
      return list;
    });
  }

  Future<String> createTrip(String uid, Map<String, dynamic> payload) async {
    final id = _safeId('trip');
    final vehicle = _vehicles.contains(payload['vehicleMode']) ? payload['vehicleMode'] : 'EV';
    final budget = _budgets.contains(payload['budgetTier']) ? payload['budgetTier'] : 'Moderate';
    final currency = _currencies.contains(payload['currency']) ? payload['currency'] : 'INR';

    await _firestore.collection('trips').doc(id).set({
      'ownerId': uid,
      'title': _clip(payload['title'] ?? '${payload['origin']} to ${payload['destination']}', 140),
      'origin': _clip(payload['origin'], 120),
      'destination': _clip(payload['destination'], 120),
      'startDate': _clip(payload['startDate'] ?? '', 20),
      'days': _clamp((payload['days'] as num?) ?? 1, 1, 14).round(),
      'travelers': _clamp((payload['travelers'] as num?) ?? 1, 1, 20).round(),
      'vehicleMode': vehicle,
      'budgetTier': budget,
      'currency': currency,
      'status': 'upcoming',
      'summary': _clip(payload['summary'], 1000),
      'totalDistance': _clip(payload['totalDistance'], 60),
      'estimatedDuration': _clip(payload['estimatedDuration'], 60),
      'estimatedBudget': _clamp((payload['estimatedBudget'] as num?) ?? 0, 0, 100000000),
      'budgetBreakdown': payload['budgetBreakdown'] ?? {},
      'itineraryDays': (payload['itineraryDays'] as List? ?? []).take(14).toList(),
      'checklist': (payload['checklist'] as List? ?? []).take(40).toList(),
      'safetyTips': (payload['safetyTips'] as List? ?? []).take(12).toList(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return id;
  }

  Future<void> updateTripProgress(
    String tripId,
    List<ChecklistItem> checklist,
    List<ItineraryDay> days,
  ) {
    return _firestore.collection('trips').doc(tripId).update({
      'checklist': checklist.take(40).map((c) => c.toMap()).toList(),
      'itineraryDays': days.take(14).map((d) => d.toMap()).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markTripCompleted(String tripId) =>
      _firestore.collection('trips').doc(tripId).update({
        'status': 'completed',
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> removeTrip(String tripId) => _firestore.collection('trips').doc(tripId).delete();

  // --- Documents ---
  Stream<List<TravelDocument>> watchDocuments(String uid) {
    return _firestore
        .collection('documents')
        .where('ownerId', isEqualTo: uid)
        .limit(50)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => TravelDocument.fromMap(d.id, d.data())).toList();
      list.sort((a, b) {
        if (a.expiryDate.isNotEmpty && b.expiryDate.isNotEmpty) {
          return a.expiryDate.compareTo(b.expiryDate);
        }
        if (a.expiryDate.isNotEmpty) return -1;
        if (b.expiryDate.isNotEmpty) return 1;
        return a.title.compareTo(b.title);
      });
      return list;
    });
  }

  Future<String> createDocument(String uid, Map<String, dynamic> payload) async {
    final id = _safeId('doc');
    await _firestore.collection('documents').doc(id).set({
      'ownerId': uid,
      ..._cleanDocPayload(payload),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return id;
  }

  Future<void> updateDocument(String docId, Map<String, dynamic> payload) =>
      _firestore.collection('documents').doc(docId).update({
        ..._cleanDocPayload(payload),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Map<String, dynamic> _cleanDocPayload(Map<String, dynamic> p) => {
        'title': _clip(p['title'] ?? 'Untitled Document', 140),
        'category': _docCategories.contains(p['category']) ? p['category'] : 'Other',
        'docNumber': _clip(p['docNumber'], 80),
        'holderName': _clip(p['holderName'], 120),
        'issuer': _clip(p['issuer'], 120),
        'issueDate': _clip(p['issueDate'], 20),
        'expiryDate': _clip(p['expiryDate'], 20),
        'notes': _clip(p['notes'], 1000),
        'keyDetails': (p['keyDetails'] as List? ?? [])
            .take(12)
            .map((k) => _clip(k, 200))
            .where((k) => k.isNotEmpty)
            .toList(),
      };

  Future<void> removeDocument(String docId) => _firestore.collection('documents').doc(docId).delete();

  // --- Vehicle Services ---
  Stream<List<VehicleService>> watchServices(String uid) {
    return _firestore
        .collection('services')
        .where('ownerId', isEqualTo: uid)
        .limit(50)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => VehicleService.fromMap(d.id, d.data())).toList();
      list.sort((a, b) {
        if (a.expiryDate.isNotEmpty && b.expiryDate.isNotEmpty) {
          return a.expiryDate.compareTo(b.expiryDate);
        }
        if (a.expiryDate.isNotEmpty) return -1;
        if (b.expiryDate.isNotEmpty) return 1;
        return a.serviceName.compareTo(b.serviceName);
      });
      return list;
    });
  }

  Future<String> createService(String uid, Map<String, dynamic> p) async {
    final id = _safeId('svc');
    await _firestore.collection('services').doc(id).set({
      'ownerId': uid,
      'vehicleName': _clip(p['vehicleName'] ?? 'My Vehicle', 100),
      'serviceName': _clip(p['serviceName'] ?? 'General Service', 120),
      'serviceDate': _clip(p['serviceDate'], 20),
      'expiryDate': _clip(p['expiryDate'], 20),
      'odometerKm': _clamp((p['odometerKm'] as num?) ?? 0, 0, 5000000),
      'cost': _clamp((p['cost'] as num?) ?? 0, 0, 10000000),
      'notes': _clip(p['notes'], 600),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return id;
  }

  Future<void> updateService(String serviceId, Map<String, dynamic> p) =>
      _firestore.collection('services').doc(serviceId).update({
        'vehicleName': _clip(p['vehicleName'] ?? 'My Vehicle', 100),
        'serviceName': _clip(p['serviceName'] ?? 'General Service', 120),
        'serviceDate': _clip(p['serviceDate'], 20),
        'expiryDate': _clip(p['expiryDate'], 20),
        'odometerKm': _clamp((p['odometerKm'] as num?) ?? 0, 0, 5000000),
        'cost': _clamp((p['cost'] as num?) ?? 0, 0, 10000000),
        'notes': _clip(p['notes'], 600),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> removeService(String serviceId) =>
      _firestore.collection('services').doc(serviceId).delete();

  // --- Saved Maps ---
  Stream<List<SavedMap>> watchSavedMaps(String uid) {
    return _firestore
        .collection('savedMaps')
        .where('ownerId', isEqualTo: uid)
        .limit(50)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => SavedMap.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.createdAtSeconds.compareTo(a.createdAtSeconds));
      return list;
    });
  }

  Future<String> createSavedMap(String uid, Map<String, dynamic> p) async {
    final id = _safeId('map');
    await _firestore.collection('savedMaps').doc(id).set({
      'ownerId': uid,
      'title': _clip(p['title'] ?? '${p['origin']} to ${p['destination']}', 140),
      'origin': _clip(p['origin'], 120),
      'destination': _clip(p['destination'], 120),
      'distanceText': _clip(p['distanceText'], 60),
      'durationText': _clip(p['durationText'], 60),
      'waypoints': (p['waypoints'] as List? ?? [])
          .take(20)
          .map((w) => _clip(w, 80))
          .where((w) => w.isNotEmpty)
          .toList(),
      'routeNotes': _clip(p['routeNotes'], 1500),
      'sourceTripId': _clip(p['sourceTripId'], 128),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return id;
  }

  Future<void> removeSavedMap(String mapId) =>
      _firestore.collection('savedMaps').doc(mapId).delete();
}
