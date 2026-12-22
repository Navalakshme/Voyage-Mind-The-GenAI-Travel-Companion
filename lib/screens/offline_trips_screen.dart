import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/offline_map_service.dart';
import '../services/offline_service.dart';
import '../utils/app_colors.dart';
import 'trip_result_screen.dart';

class OfflineTripsScreen extends StatefulWidget {
  const OfflineTripsScreen({super.key});

  @override
  State<OfflineTripsScreen> createState() => _OfflineTripsScreenState();
}

class _OfflineTripsScreenState extends State<OfflineTripsScreen> {
  List<Map<String, dynamic>> _trips = [];
  Map<String, Map<String, dynamic>> _mapStats = {};
  final Map<String, double> _downloadProgress = {};
  final Set<String> _cancelledDownloads = {};
  bool _loading = true;
  int _storageBytes = 0;

  @override
  void initState() {
    super.initState();
    _loadTrips();
    OfflineService.savedTripsNotifier.addListener(_loadTrips);
  }

  @override
  void dispose() {
    OfflineService.savedTripsNotifier.removeListener(_loadTrips);
    super.dispose();
  }

  Future<void> _loadTrips() async {
    setState(() => _loading = true);
    final trips = await OfflineService.getPlannedTrips();
    int totalBytes = 0;
    final Map<String, Map<String, dynamic>> stats = {};
    for (final t in trips) {
      totalBytes += utf8.encode(jsonEncode(t)).length;
      final id = t['id']?.toString() ?? '';
      if (id.isNotEmpty) {
        final s = await OfflineMapService.getMapStats(id);
        stats[id] = s;
        totalBytes += (s['bytes'] as int? ?? 0);
      }
    }
    if (mounted) {
      setState(() {
        _trips = trips;
        _mapStats = stats;
        _storageBytes = totalBytes;
        _loading = false;
      });
    }
  }

  List<LatLng> _extractRoutePoints(Map<String, dynamic> trip) {
    final itin = (trip['itinerary_json'] as Map<String, dynamic>?) ?? {};
    final routeCtx = itin['route_context'] as Map<String, dynamic>?;
    final rawCoords = (routeCtx?['route']?['coordinates'] as List<dynamic>?) ?? [];
    final pts = <LatLng>[];
    for (final c in rawCoords) {
      if (c is List && c.length >= 2) {
        pts.add(LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()));
      }
    }
    if (pts.isEmpty) {
      final src = routeCtx?['source'];
      final dst = routeCtx?['destination'];
      if (src is Map && src['lat'] != null && src['lng'] != null) {
        pts.add(LatLng((src['lat'] as num).toDouble(), (src['lng'] as num).toDouble()));
      }
      if (dst is Map && dst['lat'] != null && dst['lng'] != null) {
        pts.add(LatLng((dst['lat'] as num).toDouble(), (dst['lng'] as num).toDouble()));
      }
    }
    if (pts.isEmpty) {
      pts.add(const LatLng(12.9716, 77.5946));
    }
    return pts;
  }

  Future<void> _downloadMapForTrip(Map<String, dynamic> trip) async {
    final id = trip['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final pts = _extractRoutePoints(trip);
    _cancelledDownloads.remove(id);
    setState(() => _downloadProgress[id] = 0.02);

    final ok = await OfflineMapService.downloadCorridorMap(
      tripId: id,
      routePoints: pts,
      onProgress: (done, total) {
        if (mounted && total > 0) {
          setState(() => _downloadProgress[id] = done / total);
        }
      },
      isCancelled: () => _cancelledDownloads.contains(id),
    );

    if (mounted) {
      setState(() => _downloadProgress.remove(id));
      await _loadTrips();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok
              ? 'Offline corridor map downloaded & ready for offline use!'
              : 'Map download cancelled or unavailable.'),
        ),
      );
    }
  }

  Future<void> _deleteMapForTrip(String id) async {
    await OfflineMapService.deleteOfflineMap(id);
    await _loadTrips();
  }

  Future<void> _deleteTrip(String id) async {
    await OfflineMapService.deleteOfflineMap(id);
    await OfflineService.deletePlannedTrip(id);
    await _loadTrips();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Offline trip deleted')),
      );
    }
  }

  Future<void> _openRouteMap(Map<String, dynamic> trip) async {
    final id = trip['id']?.toString() ?? '';
    if (id.isNotEmpty) {
      await OfflineMapService.loadTilesIntoMemory(id);
    }
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SavedRouteMapScreen(trip: trip),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kb = (_storageBytes / 1024).toStringAsFixed(1);
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        title: const Text('My Offline Trips'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F2FD),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF90CAF9)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_trips.length} Offline Trip(s) • Storage used: $kb KB',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: Color(0xFF0D47A1),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        kIsWeb
                            ? 'Web notice: Offline trips & maps use browser storage, which can be cleared or evicted by your browser.'
                            : 'Saved locally on device — accessible without internet or fresh login.',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF1565C0)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _trips.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'No offline trips saved yet.\nGenerate an itinerary and tap "Save Trip Offline".',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _trips.length,
                          itemBuilder: (_, i) {
                            final t = _trips[i];
                            final id = t['id']?.toString() ?? '';
                            final src = t['source']?.toString() ?? '';
                            final dst = t['destination']?.toString() ?? '';
                            final title = t['title']?.toString() ?? '$src → $dst';
                            final mode = t['mode']?.toString() ?? 'Car';
                            final status = t['download_status']?.toString() ?? 'complete';
                            final updated = (t['updated_at'] ?? t['created_at'])?.toString().split('T').first ?? '';
                            final itin = (t['itinerary_json'] as Map<String, dynamic>?) ?? {};
                            final isAi = itin['source_type'] == 'ai_verified';
                            final mStat = _mapStats[id] ?? {};
                            final mapReady = mStat['downloaded'] == true;
                            final mapKb = ((mStat['bytes'] as int? ?? 0) / 1024).toStringAsFixed(0);
                            final progress = _downloadProgress[id];

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            title,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: status == 'complete'
                                                ? const Color(0xFFE8F5E9)
                                                : const Color(0xFFFFF3E0),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            status == 'complete' ? 'Offline Ready' : 'Incomplete',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: status == 'complete'
                                                  ? const Color(0xFF2E7D32)
                                                  : const Color(0xFFE65100),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '$src → $dst • $mode • ${isAi ? 'Verified' : 'Saved'}',
                                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                    ),
                                    if (updated.isNotEmpty)
                                      Text(
                                        'Last updated: $updated',
                                        style: const TextStyle(fontSize: 11, color: AppColors.textHint),
                                      ),
                                    if (progress != null) ...[
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: LinearProgressIndicator(value: progress),
                                          ),
                                          const SizedBox(width: 8),
                                          Text('${(progress * 100).round()}%',
                                              style: const TextStyle(fontSize: 11.5)),
                                          TextButton(
                                            onPressed: () => _cancelledDownloads.add(id),
                                            child: const Text('Cancel'),
                                          ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        ElevatedButton.icon(
                                          icon: const Icon(Icons.visibility_rounded, size: 16),
                                          label: const Text('Open Trip'),
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => TripResultScreen(
                                                  source: src,
                                                  destination: dst,
                                                  itinerary: itin,
                                                  isAlreadySaved: true,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                        OutlinedButton.icon(
                                          icon: const Icon(Icons.navigation_rounded, size: 16),
                                          label: const Text('Offline Map & Nav'),
                                          onPressed: () => _openRouteMap(t),
                                        ),
                                        if (progress == null)
                                          OutlinedButton.icon(
                                            icon: Icon(
                                              mapReady ? Icons.offline_pin_rounded : Icons.download_rounded,
                                              size: 16,
                                              color: mapReady ? const Color(0xFF2E7D32) : AppColors.primary,
                                            ),
                                            label: Text(mapReady
                                                ? 'Map Ready ($mapKb KB)'
                                                : 'Download Map'),
                                            onPressed: mapReady
                                                ? () => _deleteMapForTrip(id)
                                                : () => _downloadMapForTrip(t),
                                          ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, color: AppColors.error),
                                          tooltip: 'Delete Offline Trip',
                                          onPressed: () => _deleteTrip(id),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

/// In-App Offline Map & Turn-by-Turn Navigation (Stages A + B + C)
class _SavedRouteMapScreen extends StatefulWidget {
  final Map<String, dynamic> trip;
  const _SavedRouteMapScreen({required this.trip});

  @override
  State<_SavedRouteMapScreen> createState() => _SavedRouteMapScreenState();
}

class _SavedRouteMapScreenState extends State<_SavedRouteMapScreen> {
  final MapController _mapController = MapController();
  final FlutterTts _tts = FlutterTts();
  final Distance _geoDist = const Distance();

  StreamSubscription<Position>? _gpsSub;
  LatLng? _currentGps;
  String _gpsStatus = 'Checking GPS...';
  bool _navigating = false;
  bool _voiceEnabled = true;
  bool _offlineMapOnly = false;
  bool _hasDownloadedMap = false;

  // Stage B & C Navigation state
  String _nextInstruction = 'Tap Start Navigation for turn-by-turn guidance';
  String _nextRoad = '';
  double _distToTurnMeters = 0;
  double _remainingKm = 0;
  int _remainingMinutes = 0;
  bool _isOffRoute = false;
  bool _outsideCoverage = false;
  LatLng? _nearestRoutePoint;
  int _lastSpokenStepIdx = -1;

  late final List<LatLng> _polyPoints;
  late final List<Map<String, dynamic>> _steps;
  late final LatLng _srcPt;
  late final LatLng _dstPt;
  late final String _tripId;

  @override
  void initState() {
    super.initState();
    _tripId = widget.trip['id']?.toString() ?? '';
    _parseRouteData();
    _checkOfflineMap();
    _initGps();
  }

  @override
  void dispose() {
    _gpsSub?.cancel();
    _tts.stop();
    super.dispose();
  }

  void _parseRouteData() {
    final itin = (widget.trip['itinerary_json'] as Map<String, dynamic>?) ?? {};
    final routeCtx = itin['route_context'] as Map<String, dynamic>?;
    final srcGeo = routeCtx?['source'] as Map<String, dynamic>?;
    final dstGeo = routeCtx?['destination'] as Map<String, dynamic>?;
    final routeMap = routeCtx?['route'] as Map<String, dynamic>?;
    final rawCoords = (routeMap?['coordinates'] as List<dynamic>?) ?? [];
    final rawSteps = (routeMap?['steps'] as List<dynamic>?) ?? [];

    _polyPoints = [];
    for (final c in rawCoords) {
      if (c is List && c.length >= 2) {
        _polyPoints.add(LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()));
      }
    }

    _steps = [];
    for (final s in rawSteps) {
      if (s is Map) {
        _steps.add(Map<String, dynamic>.from(s));
      }
    }

    _srcPt = srcGeo != null
        ? LatLng((srcGeo['lat'] as num).toDouble(), (srcGeo['lng'] as num).toDouble())
        : const LatLng(12.9716, 77.5946);
    _dstPt = dstGeo != null
        ? LatLng((dstGeo['lat'] as num).toDouble(), (dstGeo['lng'] as num).toDouble())
        : _srcPt;

    if (_polyPoints.isEmpty) {
      _polyPoints.addAll([_srcPt, _dstPt]);
    }

    _remainingKm = (routeMap?['distanceKm'] as num?)?.toDouble() ??
        (_geoDist.as(LengthUnit.Kilometer, _srcPt, _dstPt));
    _remainingMinutes = (routeMap?['durationMinutes'] as num?)?.toInt() ??
        (_remainingKm * 1.4).round();
  }

  Future<void> _checkOfflineMap() async {
    if (_tripId.isEmpty) return;
    final stats = await OfflineMapService.getMapStats(_tripId);
    if (mounted) {
      setState(() {
        _hasDownloadedMap = stats['downloaded'] == true;
        if (_hasDownloadedMap) _offlineMapOnly = true;
      });
    }
  }

  Future<void> _initGps() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) setState(() => _gpsStatus = 'Location services disabled');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) setState(() => _gpsStatus = 'Location permission denied');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 6),
        ),
      );
      _onGpsUpdate(pos);

      _gpsSub?.cancel();
      _gpsSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen(_onGpsUpdate, onError: (_) {});
    } catch (_) {
      if (mounted) setState(() => _gpsStatus = 'Weak/unavailable GPS signal');
    }
  }

  void _onGpsUpdate(Position pos) {
    final pt = LatLng(pos.latitude, pos.longitude);
    if (!mounted) return;
    setState(() {
      _currentGps = pt;
      _gpsStatus = 'GPS active (±${pos.accuracy.round()} m)';
    });
    if (_navigating) {
      _updateOfflineNavigation(pt);
    }
  }

  void _updateOfflineNavigation(LatLng pos) {
    // Find nearest point on downloaded route polyline
    double minDistM = double.infinity;
    LatLng nearest = _polyPoints.first;
    for (final p in _polyPoints) {
      final d = _geoDist.as(LengthUnit.Meter, pos, p);
      if (d < minDistM) {
        minDistM = d;
        nearest = p;
      }
    }

    final offRoute = minDistM > 80;
    final outCov = minDistM > 20000; // > 20 km outside downloaded corridor
    final remKm = _geoDist.as(LengthUnit.Kilometer, pos, _dstPt);
    final remMins = math.max(1, (remKm * 1.35).round());

    String instr = 'Continue toward ${widget.trip['destination'] ?? 'destination'}';
    String road = '';
    double turnDistM = remKm * 1000;
    int activeIdx = -1;

    if (_steps.isNotEmpty) {
      double bestStepD = double.infinity;
      for (int i = 0; i < _steps.length; i++) {
        final s = _steps[i];
        final sPt = LatLng((s['lat'] as num).toDouble(), (s['lng'] as num).toDouble());
        final d = _geoDist.as(LengthUnit.Meter, pos, sPt);
        if (d < bestStepD) {
          bestStepD = d;
          activeIdx = i;
        }
      }
      final nextIdx = math.min(activeIdx + 1, _steps.length - 1);
      final ns = _steps[nextIdx];
      final nsPt = LatLng((ns['lat'] as num).toDouble(), (ns['lng'] as num).toDouble());
      turnDistM = _geoDist.as(LengthUnit.Meter, pos, nsPt);
      final type = (ns['type'] ?? 'continue').toString();
      final mod = (ns['modifier'] ?? '').toString();
      road = (ns['name'] ?? '').toString();
      instr = _formatManeuver(type, mod, road);

      if (_voiceEnabled && turnDistM <= 250 && nextIdx != _lastSpokenStepIdx) {
        _lastSpokenStepIdx = nextIdx;
        _speak('In ${turnDistM.round()} meters, $instr');
      }
    }

    if (offRoute && _voiceEnabled && _lastSpokenStepIdx != -99) {
      _lastSpokenStepIdx = -99;
      _speak(outCov
          ? 'You are outside downloaded map coverage.'
          : 'Off route. Rerouting locally back to corridor.');
    }

    setState(() {
      _isOffRoute = offRoute;
      _outsideCoverage = outCov;
      _nearestRoutePoint = nearest;
      _nextInstruction = instr;
      _nextRoad = road;
      _distToTurnMeters = turnDistM;
      _remainingKm = double.parse(remKm.toStringAsFixed(1));
      _remainingMinutes = remMins;
    });
  }

  String _formatManeuver(String type, String mod, String road) {
    final onto = road.isNotEmpty ? ' onto $road' : '';
    if (type == 'arrive') return 'Arrive at destination';
    if (type == 'depart') return 'Head out$onto';
    if (type == 'roundabout' || type == 'rotary') return 'Take roundabout$onto';
    if (mod.contains('left')) return 'Turn left$onto';
    if (mod.contains('right')) return 'Turn right$onto';
    return 'Continue straight$onto';
  }

  Future<void> _speak(String text) async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.speak(text);
    } catch (_) {}
  }

  void _toggleNavigation() {
    setState(() {
      _navigating = !_navigating;
      if (_navigating && _currentGps != null) {
        _updateOfflineNavigation(_currentGps!);
        _mapController.move(_currentGps!, 13);
      } else if (_navigating) {
        _nextInstruction = 'Waiting for GPS fix to start guidance...';
      } else {
        _tts.stop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final distText = _distToTurnMeters >= 1000
        ? '${(_distToTurnMeters / 1000).toStringAsFixed(1)} km'
        : '${_distToTurnMeters.round()} m';

    return Scaffold(
      appBar: AppBar(
        title: Text(_navigating ? 'Offline Navigation' : 'Offline Map & Route'),
        actions: [
          IconButton(
            icon: Icon(_voiceEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded),
            tooltip: _voiceEnabled ? 'Mute Voice' : 'Enable Voice',
            onPressed: () => setState(() => _voiceEnabled = !_voiceEnabled),
          ),
          IconButton(
            icon: const Icon(Icons.my_location_rounded),
            tooltip: 'Recenter GPS',
            onPressed: () {
              if (_currentGps != null) {
                _mapController.move(_currentGps!, 13);
              } else {
                _initGps();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Stage B & C Turn-by-Turn / Status Banner
          if (_navigating)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              color: _isOffRoute ? const Color(0xFFB71C1C) : const Color(0xFF0D47A1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _isOffRoute ? Icons.alt_route_rounded : Icons.turn_right_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isOffRoute
                                  ? (_outsideCoverage
                                      ? 'Outside Downloaded Coverage'
                                      : 'Off Route — Rerouting Locally')
                                  : 'In $distText • $_nextInstruction',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            if (_nextRoad.isNotEmpty && !_isOffRoute)
                              Text(
                                _nextRoad,
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Remaining: $_remainingKm km (~$_remainingMinutes min) • $_gpsStatus',
                    style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                  ),
                ],
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              color: const Color(0xFFFFF8E1),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_hasDownloadedMap ? "Offline Map Cached" : "Online Map"} • $_gpsStatus',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 12.5, color: Color(0xFFE65100)),
                        ),
                        const Text(
                          'Offline mode cannot show live traffic or road closures.',
                          style: TextStyle(fontSize: 11, color: Color(0xFF5D4037)),
                        ),
                      ],
                    ),
                  ),
                  if (_hasDownloadedMap)
                    FilterChip(
                      label: const Text('Offline Tiles', style: TextStyle(fontSize: 11)),
                      selected: _offlineMapOnly,
                      onSelected: (v) => setState(() => _offlineMapOnly = v),
                    ),
                ],
              ),
            ),
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _polyPoints[_polyPoints.length ~/ 2],
                initialZoom: 8.5,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.travelguide.travel_guide_app',
                  tileProvider: OfflineCachedTileProvider(
                    tripId: _tripId,
                    offlineOnly: _offlineMapOnly && _hasDownloadedMap,
                  ),
                ),
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _polyPoints,
                      strokeWidth: 4.5,
                      color: AppColors.primary,
                    ),
                    if (_isOffRoute && _currentGps != null && _nearestRoutePoint != null)
                      Polyline(
                        points: [_currentGps!, _nearestRoutePoint!],
                        strokeWidth: 3.5,
                        color: Colors.redAccent,
                      ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _srcPt,
                      width: 36,
                      height: 36,
                      child: const Icon(Icons.trip_origin_rounded, color: Colors.green, size: 28),
                    ),
                    Marker(
                      point: _dstPt,
                      width: 36,
                      height: 36,
                      child: const Icon(Icons.flag_rounded, color: Colors.red, size: 28),
                    ),
                    if (_currentGps != null)
                      Marker(
                        point: _currentGps!,
                        width: 28,
                        height: 28,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _navigating ? AppColors.error : AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 48),
                    ),
                    icon: Icon(_navigating ? Icons.stop_rounded : Icons.navigation_rounded),
                    label: Text(_navigating ? 'Stop Navigation' : 'Start Offline Navigation'),
                    onPressed: _toggleNavigation,
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.map_rounded),
                  label: const Text('GMaps'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () {
                    final src = Uri.encodeComponent(widget.trip['source']?.toString() ?? '');
                    final dst = Uri.encodeComponent(widget.trip['destination']?.toString() ?? '');
                    launchUrl(
                      Uri.parse('https://www.google.com/maps/dir/?api=1&origin=$src&destination=$dst'),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
