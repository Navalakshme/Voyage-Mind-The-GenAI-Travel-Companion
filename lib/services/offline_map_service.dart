import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Offline corridor map tile downloader, cache, and TileProvider for flutter_map.
class OfflineMapService {
  static const String _prefix = 'voyagemind_offline_map_';
  static final Map<String, Map<String, Uint8List>> _memCache = {};

  static List<int> _latLngToTile(double lat, double lng, int zoom) {
    final n = math.pow(2, zoom).toDouble();
    final x = ((lng + 180.0) / 360.0 * n).floor().clamp(0, n.toInt() - 1);
    final latRad = lat * math.pi / 180.0;
    final y = ((1.0 -
                math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi) /
            2.0 *
            n)
        .floor()
        .clamp(0, n.toInt() - 1);
    return [x, y];
  }

  /// Computes a bounded list of corridor tiles `(z, x, y)` along route waypoints.
  static List<List<int>> computeCorridorTiles(List<LatLng> routePoints,
      {int maxTiles = 90}) {
    if (routePoints.isEmpty) return [];
    final Set<String> seen = {};
    final List<List<int>> tiles = [];

    // Sample up to 12 evenly spaced points along the route
    final step = math.max(1, (routePoints.length / 12).floor());
    final samples = <LatLng>[];
    for (int i = 0; i < routePoints.length; i += step) {
      samples.add(routePoints[i]);
    }
    if (samples.last != routePoints.last) samples.add(routePoints.last);

    for (final z in [8, 10, 12]) {
      final pad = z <= 10 ? 1 : 0;
      for (final pt in samples) {
        final xy = _latLngToTile(pt.latitude, pt.longitude, z);
        for (int dx = -pad; dx <= pad; dx++) {
          for (int dy = -pad; dy <= pad; dy++) {
            final tx = xy[0] + dx;
            final ty = xy[1] + dy;
            if (tx < 0 || ty < 0) continue;
            final key = '$z/$tx/$ty';
            if (seen.add(key)) {
              tiles.add([z, tx, ty]);
              if (tiles.length >= maxTiles) return tiles;
            }
          }
        }
      }
    }
    return tiles;
  }

  static Future<Map<String, dynamic>> getMapStats(String tripId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefix$tripId');
      if (raw == null || raw.isEmpty) {
        return {'downloaded': false, 'tileCount': 0, 'bytes': 0};
      }
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final tiles = decoded['tiles'] as Map<String, dynamic>? ?? {};
      return {
        'downloaded': tiles.isNotEmpty,
        'tileCount': tiles.length,
        'bytes': utf8.encode(raw).length,
        'zooms': decoded['zooms'] ?? 'z8–z12',
      };
    } catch (_) {
      return {'downloaded': false, 'tileCount': 0, 'bytes': 0};
    }
  }

  static Future<void> loadTilesIntoMemory(String tripId) async {
    if (_memCache.containsKey(tripId)) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefix$tripId');
      if (raw == null || raw.isEmpty) {
        _memCache[tripId] = {};
        return;
      }
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final tiles = decoded['tiles'] as Map<String, dynamic>? ?? {};
      final Map<String, Uint8List> map = {};
      for (final e in tiles.entries) {
        try {
          map[e.key] = base64Decode(e.value.toString());
        } catch (_) {}
      }
      _memCache[tripId] = map;
    } catch (_) {
      _memCache[tripId] = {};
    }
  }

  static Uint8List? getCachedTile(String tripId, int z, int x, int y) {
    return _memCache[tripId]?['$z/$x/$y'];
  }

  static Future<bool> downloadCorridorMap({
    required String tripId,
    required List<LatLng> routePoints,
    void Function(int done, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final tileCoords = computeCorridorTiles(routePoints);
    if (tileCoords.isEmpty) return false;

    final Map<String, String> encodedTiles = {};
    final Map<String, Uint8List> memTiles = {};
    int done = 0;

    for (final t in tileCoords) {
      if (isCancelled != null && isCancelled()) return false;
      final z = t[0], x = t[1], y = t[2];
      final key = '$z/$x/$y';
      try {
        final url = Uri.parse('https://tile.openstreetmap.org/$z/$x/$y.png');
        final res = await http
            .get(url, headers: {'User-Agent': 'VoyageMindTravelApp/2.0'})
            .timeout(const Duration(seconds: 6));
        if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
          encodedTiles[key] = base64Encode(res.bodyBytes);
          memTiles[key] = res.bodyBytes;
        }
      } catch (_) {}
      done++;
      onProgress?.call(done, tileCoords.length);
    }

    if (encodedTiles.isEmpty) return false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_prefix$tripId',
      jsonEncode({
        'zooms': 'z8, z10, z12',
        'downloadedAt': DateTime.now().toIso8601String(),
        'tiles': encodedTiles,
      }),
    );
    _memCache[tripId] = memTiles;
    return true;
  }

  static Future<void> deleteOfflineMap(String tripId) async {
    _memCache.remove(tripId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefix$tripId');
  }
}

/// Custom flutter_map TileProvider that serves downloaded offline tiles first.
class OfflineCachedTileProvider extends TileProvider {
  final String tripId;
  final bool offlineOnly;

  // 1x1 neutral light gray PNG fallback when offline outside downloaded coverage
  static final Uint8List _offlinePlaceholderPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=',
  );

  OfflineCachedTileProvider({
    required this.tripId,
    this.offlineOnly = false,
  });

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    final cached = OfflineMapService.getCachedTile(
      tripId,
      coordinates.z,
      coordinates.x,
      coordinates.y,
    );
    if (cached != null && cached.isNotEmpty) {
      return MemoryImage(cached);
    }
    if (offlineOnly) {
      return MemoryImage(_offlinePlaceholderPng);
    }
    return NetworkImage(getTileUrl(coordinates, options));
  }
}
