import 'package:supabase_flutter/supabase_flutter.dart';

/// Central access point for Supabase client.
/// Usage: SupabaseService.client
class SupabaseService {
  static SupabaseClient get client => Supabase.instance.client;

  // ── AUTH ──────────────────────────────────────────────────────────────────

  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    String? fullName,
  }) async {
    return await client.auth.signUp(
      email: email,
      password: password,
      data: fullName != null ? {'full_name': fullName} : null,
    );
  }

  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  static Future<void> signOut() async {
    await client.auth.signOut();
  }

  static User? get currentUser => client.auth.currentUser;

  static bool get isLoggedIn => currentUser != null;

  // ── TRIPS ─────────────────────────────────────────────────────────────────

  /// Save a generated trip to the database.
  static Future<void> saveTrip({
    required String source,
    required String destination,
    required String mode,
    required double budget,
    required Map<String, dynamic> itineraryJson,
  }) async {
    final userId = currentUser?.id;
    if (userId == null) throw Exception('Not logged in');

    await client.from('trips').insert({
      'user_id': userId,
      'source': source,
      'destination': destination,
      'mode': mode,
      'budget': budget,
      'title': itineraryJson['title'] ?? '$source → $destination',
      'itinerary_json': itineraryJson,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Fetch all saved trips for the current user.
  static Future<List<Map<String, dynamic>>> getSavedTrips() async {
    final userId = currentUser?.id;
    if (userId == null) return [];

    final response = await client
        .from('trips')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Delete a trip by its ID.
  static Future<void> deleteTrip(String tripId) async {
    await client.from('trips').delete().eq('id', tripId);
  }

  // ── SAVED PLACES ──────────────────────────────────────────────────────────

  /// Save a place (bookmark) to the database.
  static Future<void> savePlace({
    required String name,
    required String category,
    String? description,
    String? address,
    double? rating,
    double? lat,
    double? lng,
  }) async {
    final userId = currentUser?.id;
    if (userId == null) throw Exception('Not logged in');

    await client.from('saved_places').insert({
      'user_id': userId,
      'name': name,
      'category': category,
      'description': description ?? '',
      'address': address ?? '',
      'rating': rating ?? 4.5,
      'lat': lat,
      'lng': lng,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Fetch all saved places for the current user.
  static Future<List<Map<String, dynamic>>> getSavedPlaces() async {
    final userId = currentUser?.id;
    if (userId == null) return [];

    final response = await client
        .from('saved_places')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  /// Delete a saved place by its ID.
  static Future<void> deleteSavedPlace(String placeId) async {
    await client.from('saved_places').delete().eq('id', placeId);
  }

  /// Check if a place with given name is saved.
  static Future<bool> isPlaceSaved(String name) async {
    final userId = currentUser?.id;
    if (userId == null) return false;

    final response = await client
        .from('saved_places')
        .select('id')
        .eq('user_id', userId)
        .eq('name', name)
        .limit(1);

    return (response as List).isNotEmpty;
  }
}
