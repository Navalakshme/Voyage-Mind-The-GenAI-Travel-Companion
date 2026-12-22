import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'supabase_service.dart';

class OfflineService {
  static const String _keyActiveScope = 'voyagemind_active_user_scope';
  static const String _keyLastTripBase = 'voyagemind_last_cached_trip';
  static const String _keyLastTripTimestampBase = 'voyagemind_last_cached_timestamp';
  static const String _keyPlannedTripsListBase = 'voyagemind_saved_planned_trips_list';
  static const String _keySavedResponsesList = 'voyagemind_saved_ai_responses_list';
  static const String _keySavedPlacesList = 'voyagemind_saved_places_list';

  static Future<String> _getUserScope() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final uid = SupabaseService.currentUser?.id;
      if (uid != null && uid.isNotEmpty) {
        await prefs.setString(_keyActiveScope, uid);
        return uid;
      }
      return prefs.getString(_keyActiveScope) ?? 'guest';
    } catch (_) {
      return 'guest';
    }
  }

  static Future<String> _scopedKey(String base) async {
    final scope = await _getUserScope();
    return '${base}_$scope';
  }

  /// Notifier incremented whenever a trip, place, or response is saved/deleted so listeners
  /// (e.g. ProfileScreen, SavedScreen) can react without manual refresh.
  static final ValueNotifier<int> savedTripsNotifier = ValueNotifier<int>(0);

  // ── TRIPS PERSISTENCE ─────────────────────────────────────────────────────

  /// Cache the latest generated itinerary to local storage
  static Future<void> cacheTrip(Map<String, dynamic> itinerary) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final kTrip = await _scopedKey(_keyLastTripBase);
      final kTs = await _scopedKey(_keyLastTripTimestampBase);
      await prefs.setString(kTrip, jsonEncode(itinerary));
      await prefs.setString(kTs, DateTime.now().toIso8601String());
    } catch (_) {}
  }

  /// Retrieve the last cached itinerary from local storage
  static Future<Map<String, dynamic>?> getCachedTrip() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final kTrip = await _scopedKey(_keyLastTripBase);
      final dataStr = prefs.getString(kTrip) ?? prefs.getString(_keyLastTripBase);
      if (dataStr != null && dataStr.isNotEmpty) {
        return jsonDecode(dataStr) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  /// Save a planned trip to the persistent list of trips
  static Future<void> savePlannedTrip(Map<String, dynamic> trip) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final kList = await _scopedKey(_keyPlannedTripsListBase);
      final existingList = await getPlannedTrips();

      final tripId = trip['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString();

      final tripData = {
        'id': tripId,
        'source': trip['source'] ?? '',
        'destination': trip['destination'] ?? '',
        'mode': trip['mode'] ?? 'Car',
        'budget': trip['budget'] ?? 0,
        'title': trip['title'] ?? '${trip['source']} → ${trip['destination']}',
        'itinerary_json': trip['itinerary_json'] ?? trip['itinerary'] ?? trip,
        'download_status': trip['download_status'] ?? 'complete',
        'created_at': trip['created_at'] ?? DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      existingList.removeWhere((t) =>
          t['id']?.toString() == tripId ||
          (t['source'] == tripData['source'] &&
              t['destination'] == tripData['destination'] &&
              t['title'] == tripData['title']));

      existingList.insert(0, tripData);

      final encodedList = existingList.map((t) => jsonEncode(t)).toList();
      await prefs.setStringList(kList, encodedList);

      await cacheTrip(tripData['itinerary_json'] as Map<String, dynamic>);
    } catch (_) {}
  }

  /// Retrieve all locally saved planned trips (migrating legacy unscoped trips if needed)
  static Future<List<Map<String, dynamic>>> getPlannedTrips() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final kList = await _scopedKey(_keyPlannedTripsListBase);
      final stringList = prefs.getStringList(kList);
      if (stringList != null && stringList.isNotEmpty) {
        return stringList
            .map((item) => jsonDecode(item) as Map<String, dynamic>)
            .toList();
      }
      final legacyList = prefs.getStringList(_keyPlannedTripsListBase);
      if (legacyList != null && legacyList.isNotEmpty) {
        await prefs.setStringList(kList, legacyList);
        return legacyList
            .map((item) => jsonDecode(item) as Map<String, dynamic>)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  /// Delete a planned trip from local storage
  static Future<void> deletePlannedTrip(String tripId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final kList = await _scopedKey(_keyPlannedTripsListBase);
      final existingList = await getPlannedTrips();
      existingList.removeWhere((t) => t['id']?.toString() == tripId);
      final encodedList = existingList.map((t) => jsonEncode(t)).toList();
      await prefs.setStringList(kList, encodedList);
      savedTripsNotifier.value++;
    } catch (_) {}
  }

  // ── PLACES / BOOKMARKS PERSISTENCE ────────────────────────────────────────

  /// Save a place to local bookmarks (offline-first)
  static Future<void> savePlace(Map<String, dynamic> place) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existingList = await getSavedPlaces();
      final placeId = place['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString();

      final item = {
        'id': placeId,
        'name': place['name'] ?? '',
        'category': place['category'] ?? 'Attraction',
        'description': place['description'] ?? '',
        'address': place['address'] ?? '',
        'rating': place['rating'] ?? 4.5,
        'lat': place['lat'],
        'lng': place['lng'],
        'created_at': place['created_at'] ?? DateTime.now().toIso8601String(),
      };

      // Remove existing by id or matching place name
      existingList.removeWhere(
          (p) => p['id']?.toString() == placeId || p['name'] == item['name']);
      existingList.insert(0, item);

      final encoded = existingList.map((p) => jsonEncode(p)).toList();
      await prefs.setStringList(_keySavedPlacesList, encoded);
      savedTripsNotifier.value++;
    } catch (_) {}
  }

  /// Retrieve all locally saved places
  static Future<List<Map<String, dynamic>>> getSavedPlaces() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_keySavedPlacesList);
      if (list != null && list.isNotEmpty) {
        return list.map((p) => jsonDecode(p) as Map<String, dynamic>).toList();
      }
    } catch (_) {}
    return [];
  }

  /// Delete a saved place by ID or Place Name
  static Future<void> deleteSavedPlace(String idOrName) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = await getSavedPlaces();
      list.removeWhere((p) =>
          p['id']?.toString() == idOrName ||
          p['name']?.toString().toLowerCase() == idOrName.toLowerCase());
      await prefs.setStringList(
          _keySavedPlacesList, list.map((p) => jsonEncode(p)).toList());
      savedTripsNotifier.value++;
    } catch (_) {}
  }

  /// Check if a place name is saved locally
  static Future<bool> isPlaceSaved(String name) async {
    try {
      final list = await getSavedPlaces();
      return list.any(
          (p) => p['name']?.toString().toLowerCase() == name.toLowerCase());
    } catch (_) {
      return false;
    }
  }

  // ── AI RESPONSES PERSISTENCE ──────────────────────────────────────────────

  /// Save an AI Assistant response to local storage
  static Future<void> saveAiResponse(Map<String, dynamic> response) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = await getSavedAiResponses();
      final id = response['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString();

      final item = {
        'id': id,
        'prompt': response['prompt'] ?? 'Travel Query',
        'response': response['response'] ?? '',
        'created_at': response['created_at'] ?? DateTime.now().toIso8601String(),
      };

      list.removeWhere((r) =>
          r['id']?.toString() == id || r['response'] == item['response']);
      list.insert(0, item);

      await prefs.setStringList(
          _keySavedResponsesList, list.map((i) => jsonEncode(i)).toList());
      savedTripsNotifier.value++;
    } catch (_) {}
  }

  /// Get all saved AI responses
  static Future<List<Map<String, dynamic>>> getSavedAiResponses() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stringList = prefs.getStringList(_keySavedResponsesList);
      if (stringList != null && stringList.isNotEmpty) {
        return stringList
            .map((i) => jsonDecode(i) as Map<String, dynamic>)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  /// Delete a saved AI response
  static Future<void> deleteSavedAiResponse(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = await getSavedAiResponses();
      list.removeWhere((r) => r['id']?.toString() == id);
      await prefs.setStringList(
          _keySavedResponsesList, list.map((i) => jsonEncode(i)).toList());
      savedTripsNotifier.value++;
    } catch (_) {}
  }

  /// Get the timestamp of when the trip was saved locally
  static Future<String?> getCachedTripTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final kTs = await _scopedKey(_keyLastTripTimestampBase);
      return prefs.getString(kTs);
    } catch (_) {}
    return null;
  }

  /// Clear all local cached trip data
  static Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(await _scopedKey(_keyLastTripBase));
      await prefs.remove(await _scopedKey(_keyLastTripTimestampBase));
      await prefs.remove(await _scopedKey(_keyPlannedTripsListBase));
      await prefs.remove(_keySavedResponsesList);
      await prefs.remove(_keySavedPlacesList);
    } catch (_) {}
  }
}
