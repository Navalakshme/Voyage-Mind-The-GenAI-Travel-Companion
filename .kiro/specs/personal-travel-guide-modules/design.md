# Design Document — Personal Travel Guide Modules

## Overview

This document describes the architecture and module design for the Personal Travel Guide Flutter application. It covers the seven functional modules defined in the requirements, with clean separation of concerns across Presentation, Business Logic, and Data layers. All third-party API keys are protected behind a Proxy Server; Supabase handles auth and persistence; Riverpod manages all application state.

---

## Architecture

```
┌──────────────────────────────────────────────────────────────────┐
│                    Flutter Mobile App                            │
│                                                                  │
│  ┌────────────────┐  ┌────────────────┐  ┌────────────────────┐  │
│  │  Presentation  │  │ Business Logic │  │   Data Layer       │  │
│  │  (Screens /    │◄─┤  (Notifiers /  │◄─┤  (Repos / Cache /  │  │
│  │   Widgets)     │  │  Use Cases)    │  │   Supabase Client) │  │
│  └────────────────┘  └────────────────┘  └────────────────────┘  │
└────────────────────────────┬─────────────────────────────────────┘
                             │ dio (HTTPS)
                             ▼
┌──────────────────────────────────────────────────────────────────┐
│                    Proxy Server (FastAPI / Node.js)               │
│  Routes: /ai  /places  /directions  /translate                   │
│  Holds all third-party API keys; validates auth tokens           │
└──────┬──────────────┬──────────────┬──────────────┬─────────────┘
       │              │              │              │
       ▼              ▼              ▼              ▼
  Gemini API    Google Places   Google Directions  Google Translate /
  (multimodal)  API             API               LibreTranslate
```

**Supabase** is called directly from the Flutter app for Auth and DB operations (it provides its own SDK with row-level security). The Proxy Server is not in the Supabase data path.

### Package Responsibilities

| Package | Role |
|---|---|
| `flutter_riverpod` | State management — all module state |
| `supabase_flutter` | Auth sessions + PostgreSQL CRUD |
| `dio` | HTTP client for Proxy Server requests |
| `google_maps_flutter` | Map rendering (nearby places, trip routes) |
| `geolocator` | Device GPS coordinates |
| `speech_to_text` | Voice input for AI queries |
| `flutter_secure_storage` | Keychain/keystore for session tokens + cache key |

---

## Module Breakdown

The application is composed of seven modules. Each module owns its own directory under `lib/modules/<module_name>/` with three sub-layers:

```
lib/
├── modules/
│   ├── auth/
│   │   ├── presentation/      # screens, widgets
│   │   ├── application/       # Riverpod notifiers, use-case logic
│   │   └── data/              # repository impl, Supabase calls
│   ├── ai_assistant/
│   ├── nearby/
│   ├── trip_planner/
│   ├── translation/
│   ├── offline_cache/
│   └── saved_content/
├── core/
│   ├── network/               # ProxyApiClient (dio wrapper)
│   ├── cache/                 # CacheManager (AES-256 local storage)
│   ├── connectivity/          # ConnectivityService
│   └── models/                # Shared value types (LatLng, etc.)
└── main.dart
```

Each module exports only its **public API**: repository interfaces, state classes, and Riverpod providers. Internal use-case classes are package-private.

---

## Data Models

### 3.1 Auth Module

```dart
class UserProfile {
  final String uid;           // Supabase Auth UID
  final String email;
  final String displayName;
  final DateTime createdAt;
}

class AuthState {
  final UserProfile? user;    // null = unauthenticated
  final int failedAttempts;
  final DateTime? lockoutUntil;
  final bool isLoading;
  final String? errorMessage;
}
```

### 3.2 AI Assistant Module

```dart
class AiQuery {
  final String id;
  final String? textInput;
  final String? imageBase64;   // null for text-only queries
  final DateTime timestamp;
}

class AiResponse {
  final String id;
  final String queryId;
  final String markdownContent;
  final DateTime timestamp;
  final bool isCached;
}

class AiAssistantState {
  final List<AiQueryResponsePair> sessionHistory; // max 20
  final bool isLoading;
  final String? errorMessage;
}

class AiQueryResponsePair {
  final AiQuery query;
  final AiResponse response;
}
```

### 3.3 Nearby Recommendations Module

```dart
enum PlaceCategory { restaurant, hotel, attraction, transport }

class Place {
  final String placeId;        // Google Places ID
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double? rating;
  final String? openingHours;
  final PlaceCategory category;
  final double distanceMeters;
}

class NearbyState {
  final Map<PlaceCategory, List<Place>> placesByCategory; // max 20 each
  final double radiusMeters;   // 500–10000
  final LatLng? searchCenter;
  final bool isLoading;
  final bool isOffline;
  final String? errorMessage;
}
```

### 3.4 Trip Planner Module

```dart
enum TransportMode { walking, cycling, driving, publicTransit }

class TripWaypoint {
  final String name;
  final LatLng coordinates;
}

class TripStop {
  final String name;
  final LatLng coordinates;
  final DateTime estimatedArrival;
}

class CostEstimate {
  final double? amountUsd;     // null for "Varies" case
  final String displayString;  // e.g. "USD 4.50" or "Varies — check local transit fares"
}

class Trip {
  final String id;
  final TripWaypoint source;
  final TripWaypoint destination;
  final List<TripWaypoint> waypoints;   // max 10
  final TransportMode transportMode;
  final List<TripStop> stops;
  final List<LatLng> polylinePoints;
  final double totalDistanceKm;
  final Duration estimatedDuration;
  final CostEstimate costEstimate;
  final DateTime createdAt;
}

class TripPlannerState {
  final Trip? currentTrip;
  final bool isLoading;
  final String? errorMessage;
  final double fuelPricePerLiter; // default 1.50
}
```

### 3.5 Translation Module

```dart
class SupportedLanguage {
  final String code;      // BCP-47, e.g. "en", "zh-Hans"
  final String displayName;
}

class TranslationRequest {
  final String sourceText;
  final String sourceLangCode;  // "auto" for detection
  final String targetLangCode;
}

class TranslationResult {
  final String sourceText;
  final String translatedText;
  final String sourceLangCode;   // resolved even for "auto"
  final String targetLangCode;
  final DateTime timestamp;
}

class TranslationState {
  final SupportedLanguage? sourceLang;
  final SupportedLanguage? targetLang;
  final String sourceText;
  final TranslationResult? result;
  final List<TranslationResult> sessionHistory; // max 50
  final bool isLoading;
  final bool isOffline;
  final String? errorMessage;
}
```

### 3.6 Offline Cache Module

```dart
class CacheEntry {
  final String key;
  final Uint8List encryptedData; // AES-256
  final DateTime cachedAt;
  final int sizeBytes;
}

class CacheManifest {
  final String userUid;
  final int totalSizeBytes;        // tracked sum
  final List<CacheEntry> entries;  // ordered by cachedAt ascending for LRU
}
```

### 3.7 Saved Content Module

```dart
class SavedPlace {
  final String id;
  final String userId;
  final Place place;
  final DateTime savedAt;
}

class SavedTrip {
  final String id;
  final String userId;
  final Trip trip;
  final DateTime savedAt;
}

class SavedAiResponse {
  final String id;
  final String userId;
  final AiQuery query;
  final AiResponse response;
  final DateTime savedAt;
}

class SavedContentState {
  final List<SavedPlace> savedPlaces;
  final List<SavedTrip> savedTrips;
  final List<SavedAiResponse> savedAiResponses;
  final bool isLoading;
  final bool isFromCache;
  final String? errorMessage;
}
```

---

## 4. Service Interfaces and Repository Contracts

### 4.1 Auth Repository

```dart
abstract class AuthRepository {
  Future<UserProfile> register({required String email, required String password});
  Future<UserProfile> login({required String email, required String password});
  Future<void> logout();
  Future<void> sendPasswordReset(String email);
  Future<UserProfile?> restoreSession();
  Future<UserProfile> updateDisplayName(String uid, String displayName);
  Stream<UserProfile?> get authStateChanges;
}
```

### 4.2 AI Assistant Repository

```dart
abstract class AiAssistantRepository {
  /// Sends text-only, image-only, or combined queries to the Proxy Server → Gemini.
  Future<AiResponse> query(AiQuery query);
  Future<void> saveResponse(String userId, AiQueryResponsePair pair);
  Future<List<AiQueryResponsePair>> loadCachedHistory();
}
```

### 4.3 Nearby Places Repository

```dart
abstract class NearbyRepository {
  Future<List<Place>> fetchNearby({
    required LatLng center,
    required double radiusMeters,
    required PlaceCategory category,
  });
  Future<void> cacheResults(List<Place> places, LatLng center);
  Future<List<Place>> loadCachedPlaces();
  Future<void> savePlace(String userId, Place place);
}
```

### 4.4 Trip Planner Repository

```dart
abstract class TripPlannerRepository {
  Future<Trip> generateTrip({
    required TripWaypoint source,
    required TripWaypoint destination,
    required List<TripWaypoint> waypoints,
    required TransportMode mode,
    required double fuelPricePerLiter,
  });
  Future<void> saveTrip(String userId, Trip trip);
  Future<List<Trip>> fetchSavedTrips(String userId);
  Future<List<Trip>> loadCachedTrips();
}
```

### 4.5 Translation Repository

```dart
abstract class TranslationRepository {
  Future<TranslationResult> translate(TranslationRequest request);
  List<SupportedLanguage> getSupportedLanguages();
}
```

### 4.6 Cache Manager

```dart
abstract class CacheManager {
  Future<void> write(String key, dynamic data);
  Future<T?> read<T>(String key, T Function(Map<String, dynamic>) fromJson);
  Future<void> delete(String key);
  Future<void> purgeForUser(String userUid);
  Future<void> clearAll(String userUid);
  Future<int> getCurrentSizeBytes();
  Future<void> evictLruUntilBelow(int maxBytes);
}
```

### 4.7 Saved Content Repository

```dart
abstract class SavedContentRepository {
  Future<List<SavedPlace>> fetchSavedPlaces(String userId);
  Future<List<SavedTrip>> fetchSavedTrips(String userId);
  Future<List<SavedAiResponse>> fetchSavedAiResponses(String userId);
  Future<void> deleteItems(String userId, List<String> itemIds);
}
```

### 4.8 Proxy API Client

All calls to third-party APIs go through this single client, which attaches the Supabase JWT as a Bearer token so the Proxy Server can validate the caller.

```dart
abstract class ProxyApiClient {
  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body);
  Future<Map<String, dynamic>> get(String path, Map<String, String> query);
}
```

---

## 5. State Management — Riverpod Providers

Each module exposes a `StateNotifier` provider. Screens read state and call notifier methods via `ref.watch` / `ref.read`.

### 5.1 Auth Module

```dart
// Provider
final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(authRepositoryProvider));
});

// Notifier methods
class AuthNotifier extends StateNotifier<AuthState> {
  Future<void> register(String email, String password);
  Future<void> login(String email, String password);
  Future<void> logout();
  Future<void> sendPasswordReset(String email);
  Future<void> restoreSession();
  Future<void> updateDisplayName(String displayName);
}
```

### 5.2 AI Assistant Module

```dart
final aiAssistantProvider =
    StateNotifierProvider<AiAssistantNotifier, AiAssistantState>((ref) {
  return AiAssistantNotifier(
    ref.read(aiAssistantRepositoryProvider),
    ref.read(connectivityProvider),
  );
});

class AiAssistantNotifier extends StateNotifier<AiAssistantState> {
  Future<void> submitTextQuery(String text);
  Future<void> submitImageQuery(Uint8List imageBytes);
  Future<void> submitCombinedQuery(String text, Uint8List imageBytes);
  Future<void> saveCurrentResponse();
  void clearError();
}
```

### 5.3 Nearby Module

```dart
final nearbyProvider =
    StateNotifierProvider<NearbyNotifier, NearbyState>((ref) {
  return NearbyNotifier(
    ref.read(nearbyRepositoryProvider),
    ref.read(geolocatorProvider),
    ref.read(connectivityProvider),
  );
});

class NearbyNotifier extends StateNotifier<NearbyState> {
  Future<void> fetchWithCurrentLocation();
  Future<void> fetchWithManualLocation(LatLng center);
  Future<void> updateRadius(double radiusMeters);
}
```

### 5.4 Trip Planner Module

```dart
final tripPlannerProvider =
    StateNotifierProvider<TripPlannerNotifier, TripPlannerState>((ref) {
  return TripPlannerNotifier(ref.read(tripPlannerRepositoryProvider));
});

class TripPlannerNotifier extends StateNotifier<TripPlannerState> {
  Future<void> generateTrip({
    required TripWaypoint source,
    required TripWaypoint destination,
    required List<TripWaypoint> waypoints,
    required TransportMode mode,
  });
  Future<void> saveCurrentTrip();
  void updateFuelPrice(double pricePerLiter);
}
```

### 5.5 Translation Module

```dart
final translationProvider =
    StateNotifierProvider<TranslationNotifier, TranslationState>((ref) {
  return TranslationNotifier(
    ref.read(translationRepositoryProvider),
    ref.read(connectivityProvider),
  );
});

class TranslationNotifier extends StateNotifier<TranslationState> {
  Future<void> translate(String text);
  void setSourceLanguage(SupportedLanguage lang);
  void setTargetLanguage(SupportedLanguage lang);
  void swapLanguages();
  List<SupportedLanguage> getSupportedLanguages();
}
```

### 5.6 Saved Content Module

```dart
final savedContentProvider =
    StateNotifierProvider<SavedContentNotifier, SavedContentState>((ref) {
  return SavedContentNotifier(ref.read(savedContentRepositoryProvider));
});

class SavedContentNotifier extends StateNotifier<SavedContentState> {
  Future<void> loadAll(String userId);
  Future<void> deleteItems(List<String> ids);
  Future<void> clearCache(String userId);
}
```

### 5.7 Connectivity Provider

```dart
final connectivityProvider =
    StreamProvider<ConnectivityStatus>((ref) {
  return ConnectivityService().statusStream;
});
```

---

## 6. Offline Cache Strategy

### Storage Layer

All persistent local data is written through `CacheManager`, which uses `flutter_secure_storage` for the AES-256 key (bound to the user's Supabase UID) and a JSON file store in the app's private documents directory for the actual cache entries.

```
app_documents/
└── cache/
    └── {userUid}/
        ├── manifest.json.enc    # CacheManifest (encrypted)
        ├── ai_history.json.enc  # last 20 AI query/response pairs
        ├── places_last.json.enc # last nearby places result
        ├── saved_places.json.enc
        ├── saved_trips.json.enc
        └── ai_responses.json.enc
```

### Encryption

```
key  = PBKDF2(userUid, deviceSalt, iterations=100_000) → 256-bit
data = AES-256-GCM(plaintext, key, randomIv)
stored = { iv: base64(iv), ciphertext: base64(data) }
```

The `deviceSalt` is generated once per install and stored in the secure keystore alongside the session token.

### Write-Through Policy

Every successful network response triggers a cache write. The sequence:
1. Network call completes → repository returns data
2. Notifier updates Riverpod state (UI refreshes immediately)
3. Notifier calls `cacheManager.write(key, data)` asynchronously (does not block UI)

### LRU Eviction

`CacheManifest.entries` is maintained in insertion order (oldest first). When `totalSizeBytes >= 50 MB`:
1. Remove entries from the front of the list until `totalSizeBytes < 40 MB`
2. Delete the corresponding encrypted files
3. Persist the updated manifest

### Sync on Reconnect

`ConnectivityService` emits a `ConnectivityStatus.online` event when the device regains internet. The `OfflineSyncService` (singleton, initialised in `main.dart`) listens to this stream and:
1. Reads a pending-writes queue from cache
2. Replays each write to Supabase DB
3. Clears the queue on success
4. Emits a `syncComplete` event so active notifiers can refresh from the network

### Cache Lifecycle Summary

| Event | Action |
|---|---|
| Successful network response | Write to cache (async) |
| Connectivity → offline | Show banner; serve cache |
| Connectivity → online | Remove banner; sync pending writes; refresh screen |
| Logout | `cacheManager.purgeForUser(uid)` |
| "Clear Cache" tapped | `cacheManager.clearAll(uid)` |
| Cache size ≥ 50 MB | LRU eviction to < 40 MB |

---

## 7. API Flow Diagrams

### 7.1 AI Text Query Flow

```
User types query → AiAssistantNotifier.submitTextQuery(text)
  → sets state.isLoading = true, disables submit button
  → ProxyApiClient.post("/ai", { "text": text, "userId": uid })
      → Proxy Server attaches Gemini API key
      → Gemini API returns markdown response
  → AiResponse parsed
  → CacheManager.write("ai_history", updatedHistory)
  → state updated: isLoading = false, sessionHistory prepended
```

### 7.2 AI Image Query Flow

```
User selects photo → image bytes captured
  → AiAssistantNotifier.submitImageQuery(imageBytes)
  → image encoded to base64 string (pure, in-process)
  → ProxyApiClient.post("/ai", { "imageBase64": b64, "prompt": defaultPrompt })
      → Proxy Server relays to Gemini multimodal API
      → Gemini returns markdown
  → same response handling as 7.1
```

### 7.3 Nearby Places Flow

```
NearbyNotifier.fetchWithCurrentLocation()
  → geolocator.getCurrentPosition() → LatLng
  → for each PlaceCategory (parallel with Future.wait):
      ProxyApiClient.get("/places", { "lat":…, "lng":…, "radius":…, "type":… })
          → Proxy Server calls Google Places Nearby Search
          → returns list of place JSON
  → sort each list by distanceMeters ascending, take first 20
  → NearbyState updated with placesByCategory map
  → CacheManager.write("places_last", result) async
```

### 7.4 Generate Trip Flow

```
User taps "Generate Trip"
  → TripPlannerNotifier.generateTrip(source, destination, waypoints, mode)
  → ProxyApiClient.post("/directions", {
        "origin": source.coordinates,
        "destination": destination.coordinates,
        "waypoints": [...],
        "mode": mode.toApiString()
    })
      → Proxy Server calls Google Directions API
      → returns route with legs, polyline, duration, distance
  → TripPlannerRepository computes CostEstimate (pure function)
  → Trip model assembled; state updated with currentTrip
  → Route polyline rendered on google_maps_flutter widget
```

### 7.5 Translation Flow

```
User types text, selects languages
  → TranslationNotifier.translate(text)
  → ProxyApiClient.post("/translate", {
        "text": text,
        "source": sourceLangCode,   // "auto" or BCP-47
        "target": targetLangCode
    })
      → Proxy Server calls Google Translate API / LibreTranslate
      → returns translatedText + detectedLang (if auto)
  → TranslationResult appended to sessionHistory (capped at 50)
  → state.result updated; UI shows translated text
```

### 7.6 Save to Supabase Flow (generic)

```
User taps "Save" on any response / place / trip
  → Notifier calls repository.save*(userId, entity)
      → SupabaseClient.from("saved_*").insert(entity.toJson())
  → CacheManager.write("saved_*", updatedList) async
  → UI feedback: brief SnackBar confirmation
```

---

## 8. Error Handling Strategy

Each module follows a uniform error handling pattern:

1. **Network errors** (`DioException`) — caught in the repository layer; rethrown as typed domain exceptions (e.g., `ProxyServerException`, `TimeoutException`).
2. **Supabase errors** (`PostgrestException`, `AuthException`) — caught in repository implementations; surfaced as domain exceptions.
3. **State propagation** — every notifier sets `state.errorMessage` on failure; screens observe this field and display inline error messages or dialogs.
4. **Retry affordance** — error states expose a `retry()` method on notifiers so screens can wire a retry button without clearing existing input.
5. **Offline guard** — before every network call, notifiers check `connectivityProvider`; if offline, they immediately load from cache or set a descriptive offline error without attempting a network call.

### Timeout Configuration

| API | Client-side timeout |
|---|---|
| Gemini text query | 10 s |
| Gemini image query | 15 s |
| Places API | 5 s |
| Directions API | 8 s |
| Translation API | 5 s |
| Supabase Auth operations | 10 s |
| Supabase DB reads | 5 s |

---

## 9. Supabase Schema

```sql
-- User profiles
create table user_profiles (
  uid        text primary key references auth.users(id) on delete cascade,
  email      text not null,
  display_name text not null default '',
  created_at timestamptz not null default now()
);

-- Saved places
create table saved_places (
  id          uuid primary key default gen_random_uuid(),
  user_id     text not null references user_profiles(uid) on delete cascade,
  place_id    text not null,
  name        text not null,
  address     text not null,
  latitude    float8 not null,
  longitude   float8 not null,
  category    text not null,
  rating      float8,
  saved_at    timestamptz not null default now()
);

-- Saved trips
create table saved_trips (
  id              uuid primary key default gen_random_uuid(),
  user_id         text not null references user_profiles(uid) on delete cascade,
  source_name     text not null,
  destination_name text not null,
  transport_mode  text not null,
  total_distance_km float8 not null,
  estimated_duration_seconds int not null,
  cost_display    text not null,
  polyline_points jsonb not null,  -- [{lat, lng}]
  waypoints       jsonb not null,  -- [{name, lat, lng}]
  stops           jsonb not null,  -- [{name, lat, lng, estimated_arrival}]
  saved_at        timestamptz not null default now()
);

-- Saved AI responses
create table saved_ai_responses (
  id              uuid primary key default gen_random_uuid(),
  user_id         text not null references user_profiles(uid) on delete cascade,
  query_text      text,
  image_ref       text,            -- storage path or null
  response_text   text not null,
  saved_at        timestamptz not null default now()
);
```

Row-level security policies restrict all tables to `auth.uid() = user_id` for SELECT, INSERT, UPDATE, DELETE.

---

## 10. Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system — essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

**Property Reflection:** After reviewing all prework findings, the following properties were consolidated: trip cost calculation (4.4 and 4.6 merged into one comprehensive property); saved list ordering (4.9, 7.2, 7.3 share the same ordering invariant and are merged into one); and translation history / AI session history caps (2.9 and 5.9 are structurally identical and expressed as one parameterised invariant). This leaves 13 distinct properties providing non-redundant coverage.

---

### Property 1: Input Validation Rejects Weak Credentials

*For any* email string that is malformed (does not match RFC 5322 format) or any password string of length less than 8 characters, the registration validation function SHALL return a failure result and SHALL NOT invoke the Supabase Auth API.

**Validates: Requirements 1.1**

---

### Property 2: Login Lockout State Is Monotonically Correct

*For any* sequence of N consecutive failed login attempts, the `AuthState.failedAttempts` counter SHALL equal N; and *for any* N ≥ 5, `AuthState.lockoutUntil` SHALL be set to a `DateTime` approximately 60 seconds after the fifth failed attempt, and the login form SHALL be disabled until that `DateTime` is reached.

**Validates: Requirements 1.5**

---

### Property 3: Image Query Encoding Round-Trip

*For any* image represented as a byte array `bytes`, encoding it to base64 and then decoding the result SHALL produce a byte array equal to `bytes`.

**Validates: Requirements 2.3**

---

### Property 4: AI Session History Bounded at 20

*For any* sequence of M queries submitted in a session where M > 20, the `AiAssistantState.sessionHistory` list SHALL contain exactly 20 entries, and those entries SHALL be the 20 most recently submitted query/response pairs in newest-first order.

**Validates: Requirements 2.9**

---

### Property 5: Translation Session History Bounded at 50

*For any* sequence of M translations performed in a session where M > 50, the `TranslationState.sessionHistory` list SHALL contain exactly 50 entries, and those entries SHALL be the 50 most recent translation results.

**Validates: Requirements 5.9**

---

### Property 6: Nearby Places Sorted and Capped

*For any* collection of places returned by the Places Service for a given category, after applying the display transformation the resulting list SHALL have length ≤ 20, and *for any* two adjacent entries at indices i and i+1, `entries[i].distanceMeters ≤ entries[i+1].distanceMeters` (ascending order by distance).

**Validates: Requirements 3.10**

---

### Property 7: Trip Cost Calculation Correctness

*For any* `(distanceKm, fuelPricePerLiter, transportMode)` triple:
- If `transportMode` is `walking` or `cycling`, the computed cost amount SHALL be 0 and `displayString` SHALL reflect zero cost.
- If `transportMode` is `driving`, the computed cost SHALL equal `(distanceKm / 12.0) × fuelPricePerLiter` rounded to two decimal places.
- If `transportMode` is `publicTransit`, `CostEstimate.amountUsd` SHALL be `null` and `displayString` SHALL equal `"Varies — check local transit fares"`.

**Validates: Requirements 4.6**

---

### Property 8: Saved List Ordering Is Newest-First

*For any* non-empty collection of saved items (places, trips, or AI responses) with varying `savedAt` timestamps, the list returned by the repository and rendered in the UI SHALL be sorted such that *for any* two adjacent entries at indices i and i+1, `entries[i].savedAt >= entries[i+1].savedAt` (descending order by saved date).

**Validates: Requirements 4.9, 7.2, 7.3**

---

### Property 9: Supported Language Set Is Complete

*For any* instance of the `TranslationRepository`, calling `getSupportedLanguages()` SHALL return a list that contains entries for all 15 required languages: English, Spanish, French, German, Italian, Portuguese, Japanese, Chinese (Simplified), Korean, Arabic, Hindi, Russian, Dutch, Turkish, and Thai.

**Validates: Requirements 5.2**

---

### Property 10: Language Swap Is Its Own Inverse

*For any* `TranslationState` with a `sourceLang` of language A and `targetLang` of language B, calling `swapLanguages()` twice SHALL result in `sourceLang == A` and `targetLang == B` (swap is an involution).

**Validates: Requirements 5.5**

---

### Property 11: LRU Cache Eviction Reduces Size Below Threshold

*For any* `CacheManifest` where `totalSizeBytes >= 50_000_000` (50 MB), after `evictLruUntilBelow(40_000_000)` completes, the resulting `totalSizeBytes` SHALL be strictly less than 40_000_000, and the entries removed SHALL be those with the oldest `cachedAt` timestamps (i.e., the first N entries in the manifest's insertion-ordered list necessary to bring size below the threshold).

**Validates: Requirements 6.6**

---

### Property 12: Cache Encryption Round-Trip

*For any* serialisable data object and *for any* valid user UID used as the key derivation input, encrypting the object and then decrypting the result SHALL produce a value equal to the original object.

**Validates: Requirements 6.8**

---

### Property 13: Saved AI Response Preview Is Bounded

*For any* `AiQuery.textInput` string of any length L, the preview string displayed in the Saved AI Responses tab SHALL have character length ≤ 80.

**Validates: Requirements 7.4**

---

### Property 14: Multi-Select Deletion Dialog Shows Exact Count

*For any* selection of N saved content items (N ≥ 2), the confirmation dialog text SHALL contain the exact integer N, and the deletion operation SHALL remove exactly those N items from both Supabase DB and the Offline Cache.

**Validates: Requirements 7.8**
