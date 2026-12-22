import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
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
    for (final t in trips) {
      totalBytes += utf8.encode(jsonEncode(t)).length;
    }
    if (mounted) {
      setState(() {
        _trips = trips;
        _storageBytes = totalBytes;
        _loading = false;
      });
    }
  }

  Future<void> _deleteTrip(String id) async {
    await OfflineService.deletePlannedTrip(id);
    await _loadTrips();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Offline trip deleted')),
      );
    }
  }

  void _openRouteMap(Map<String, dynamic> trip) {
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
                            ? 'Web notice: Offline trips use browser storage, which can be cleared or evicted by your browser.'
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
                                      '$src → $dst • $mode • ${isAi ? 'AI-Verified' : 'Saved Sample'}',
                                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                    ),
                                    if (updated.isNotEmpty)
                                      Text(
                                        'Last updated: $updated',
                                        style: const TextStyle(fontSize: 11, color: AppColors.textHint),
                                      ),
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
                                          icon: const Icon(Icons.map_outlined, size: 16),
                                          label: const Text('Route & GPS'),
                                          onPressed: () => _openRouteMap(t),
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

/// Stage A: Saved Route Display + Live GPS Location inside VoyageMind
class _SavedRouteMapScreen extends StatefulWidget {
  final Map<String, dynamic> trip;
  const _SavedRouteMapScreen({required this.trip});

  @override
  State<_SavedRouteMapScreen> createState() => _SavedRouteMapScreenState();
}

class _SavedRouteMapScreenState extends State<_SavedRouteMapScreen> {
  final MapController _mapController = MapController();
  LatLng? _currentGps;
  double? _accuracyMeters;
  String _gpsStatus = 'Checking GPS...';

  @override
  void initState() {
    super.initState();
    _initGps();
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
      if (mounted) {
        setState(() {
          _currentGps = LatLng(pos.latitude, pos.longitude);
          _accuracyMeters = pos.accuracy;
          _gpsStatus = 'GPS active (±${pos.accuracy.round()} m)';
        });
      }
    } catch (_) {
      if (mounted) setState(() => _gpsStatus = 'Weak/unavailable GPS signal');
    }
  }

  @override
  Widget build(BuildContext context) {
    final itin = (widget.trip['itinerary_json'] as Map<String, dynamic>?) ?? {};
    final routeCtx = itin['route_context'] as Map<String, dynamic>?;
    final srcGeo = routeCtx?['source'] as Map<String, dynamic>?;
    final dstGeo = routeCtx?['destination'] as Map<String, dynamic>?;
    final routeMap = routeCtx?['route'] as Map<String, dynamic>?;
    final rawCoords = (routeMap?['coordinates'] as List<dynamic>?) ?? [];

    final List<LatLng> polyPoints = [];
    for (final c in rawCoords) {
      if (c is List && c.length >= 2) {
        polyPoints.add(LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()));
      }
    }

    final LatLng srcPt = srcGeo != null
        ? LatLng((srcGeo['lat'] as num).toDouble(), (srcGeo['lng'] as num).toDouble())
        : const LatLng(12.9716, 77.5946);
    final LatLng dstPt = dstGeo != null
        ? LatLng((dstGeo['lat'] as num).toDouble(), (dstGeo['lng'] as num).toDouble())
        : srcPt;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Route Display (Stage A)'),
        actions: [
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
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: const Color(0xFFFFF8E1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Route Display Only • $_gpsStatus',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: Color(0xFFE65100)),
                ),
                const Text(
                  'Offline mode cannot show live traffic or road closures. For turn-by-turn offline navigation on Android, download regional areas manually in Google Maps.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF5D4037)),
                ),
              ],
            ),
          ),
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: polyPoints.isNotEmpty ? polyPoints[polyPoints.length ~/ 2] : srcPt,
                initialZoom: 7.5,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.travelguide.travel_guide_app',
                ),
                if (polyPoints.isNotEmpty)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: polyPoints,
                        strokeWidth: 4.5,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: srcPt,
                      width: 36,
                      height: 36,
                      child: const Icon(Icons.trip_origin_rounded, color: Colors.green, size: 28),
                    ),
                    Marker(
                      point: dstPt,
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
            child: OutlinedButton.icon(
              icon: const Icon(Icons.map_rounded),
              label: const Text('Open in Google Maps'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
              onPressed: () {
                final src = Uri.encodeComponent(widget.trip['source']?.toString() ?? '');
                final dst = Uri.encodeComponent(widget.trip['destination']?.toString() ?? '');
                launchUrl(
                  Uri.parse('https://www.google.com/maps/dir/?api=1&origin=$src&destination=$dst'),
                  mode: LaunchMode.externalApplication,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
