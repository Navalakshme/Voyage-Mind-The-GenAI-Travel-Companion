import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/app_colors.dart';
import '../services/supabase_service.dart';
import '../services/offline_service.dart';
import 'place_details_screen.dart';
import 'trip_result_screen.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', width: 24, height: 24, errorBuilder: (_, __, ___) => const Icon(Icons.travel_explore_rounded, size: 24)),
            const SizedBox(width: 8),
            const Text('Saved'),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textHint,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Places'),
            Tab(text: 'Trips'),
            Tab(text: 'Responses'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _SavedPlacesTab(),
          _SavedTripsTab(),
          _SavedResponsesTab(),
        ],
      ),
    );
  }
}

class _SavedPlacesTab extends StatefulWidget {
  @override
  State<_SavedPlacesTab> createState() => _SavedPlacesTabState();
}

class _SavedPlacesTabState extends State<_SavedPlacesTab> {
  List<Map<String, dynamic>> _places = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSavedPlaces();
    OfflineService.savedTripsNotifier.addListener(_loadSavedPlaces);
  }

  @override
  void dispose() {
    OfflineService.savedTripsNotifier.removeListener(_loadSavedPlaces);
    super.dispose();
  }

  Future<void> _loadSavedPlaces() async {
    setState(() => _isLoading = true);
    try {
      final localPlaces = await OfflineService.getSavedPlaces();
      List<Map<String, dynamic>> cloudPlaces = [];
      if (SupabaseService.isLoggedIn) {
        try {
          cloudPlaces = await SupabaseService.getSavedPlaces();
        } catch (_) {}
      }

      final placeMap = <String, Map<String, dynamic>>{};
      for (final p in localPlaces) {
        placeMap[p['name'].toString().toLowerCase()] = p;
      }
      for (final p in cloudPlaces) {
        placeMap[p['name'].toString().toLowerCase()] = p;
      }

      if (mounted) {
        setState(() {
          _places = placeMap.values.toList();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deletePlace(String idOrName) async {
    try {
      await OfflineService.deleteSavedPlace(idOrName);
      if (SupabaseService.isLoggedIn) {
        try {
          await SupabaseService.deleteSavedPlace(idOrName);
        } catch (_) {}
      }
      setState(() => _places.removeWhere(
          (p) => p['id']?.toString() == idOrName || p['name'] == idOrName));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Place removed from bookmarks')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete place')),
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_places.isEmpty) {
      return const _EmptyState(message: 'No saved places yet. Explore and tap bookmark!');
    }

    return RefreshIndicator(
      onRefresh: _loadSavedPlaces,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _places.length,
        itemBuilder: (_, i) {
          final place = _places[i];
          final category = place['category'] as String? ?? 'Attraction';
          final name = place['name'] as String? ?? 'Place';
          final rating = (place['rating'] as num?)?.toDouble() ?? 4.5;
          final lat = (place['lat'] as num?)?.toDouble();
          final lng = (place['lng'] as num?)?.toDouble();

          return Dismissible(
            key: Key(place['id'].toString()),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: AppColors.error,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.delete_rounded, color: Colors.white, size: 24),
            ),
            onDismissed: (_) => _deletePlace(place['id'].toString()),
            child: GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlaceDetailsScreen(
                    name: name,
                    category: category,
                    description: place['description'],
                    rating: rating,
                    lat: lat,
                    lng: lng,
                    address: place['address'],
                  ),
                ),
              ),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.place_rounded,
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Text(
                                category,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textHint,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.star_rounded, size: 14, color: AppColors.warning),
                              const SizedBox(width: 2),
                              Text(
                                rating.toStringAsFixed(1),
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                      onPressed: () => _deletePlace(place['id'].toString()),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SavedTripsTab extends StatefulWidget {
  @override
  State<_SavedTripsTab> createState() => _SavedTripsTabState();
}

class _SavedTripsTabState extends State<_SavedTripsTab> {
  List<Map<String, dynamic>> _trips = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  Future<void> _loadTrips() async {
    setState(() => _isLoading = true);
    try {
      final supabaseTrips = await SupabaseService.getSavedTrips();
      final localTrips = await OfflineService.getPlannedTrips();

      final allTripsMap = <String, Map<String, dynamic>>{};
      for (final t in localTrips) {
        final key = '${t['source']}_${t['destination']}_${t['title']}';
        allTripsMap[key] = t;
      }
      for (final t in supabaseTrips) {
        final key = '${t['source']}_${t['destination']}_${t['title']}';
        allTripsMap[key] = t;
      }

      if (mounted) {
        setState(() {
          _trips = allTripsMap.values.toList();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteTrip(String id) async {
    try {
      await OfflineService.deletePlannedTrip(id);
      if (SupabaseService.isLoggedIn) {
        await SupabaseService.deleteTrip(id);
      }
      setState(() => _trips.removeWhere((t) => t['id']?.toString() == id));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete trip')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_trips.isEmpty) {
      return _EmptyState(message: 'No saved trips yet');
    }
    return RefreshIndicator(
      onRefresh: _loadTrips,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _trips.length,
        itemBuilder: (_, i) {
          final trip = _trips[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(color: AppColors.shadow, blurRadius: 6, offset: Offset(0, 2)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.trip_origin_rounded, color: AppColors.primary, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${trip['source'] ?? ''} → ${trip['destination'] ?? ''}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.directions_car_rounded, size: 13, color: AppColors.textHint),
                    const SizedBox(width: 5),
                    Text(trip['mode'] ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
                    const SizedBox(width: 12),
                    const Icon(Icons.currency_rupee_rounded, size: 13, color: AppColors.textHint),
                    Text('${trip['budget']?.toStringAsFixed(0) ?? ''}', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          final itJson = trip['itinerary_json'];
                          final Map<String, dynamic> itMap = itJson is Map<String, dynamic>
                              ? itJson
                              : {
                                  'title': '${trip['source'] ?? ''} to ${trip['destination'] ?? ''}',
                                  'mode': trip['mode'] ?? 'Car',
                                  'budget': '₹${(trip['budget'] as num?)?.toInt() ?? 0}',
                                  'days': [],
                                };
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TripResultScreen(
                                source: trip['source'] ?? '',
                                destination: trip['destination'] ?? '',
                                itinerary: itMap,
                                isAlreadySaved: true,
                              ),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          side: const BorderSide(color: AppColors.primary),
                          foregroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('View'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _deleteTrip(trip['id'].toString()),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          side: const BorderSide(color: AppColors.error),
                          foregroundColor: AppColors.error,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Delete'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SavedResponsesTab extends StatefulWidget {
  @override
  State<_SavedResponsesTab> createState() => _SavedResponsesTabState();
}

class _SavedResponsesTabState extends State<_SavedResponsesTab> {
  List<Map<String, dynamic>> _responses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadResponses();
    OfflineService.savedTripsNotifier.addListener(_loadResponses);
  }

  @override
  void dispose() {
    OfflineService.savedTripsNotifier.removeListener(_loadResponses);
    super.dispose();
  }

  Future<void> _loadResponses() async {
    final list = await OfflineService.getSavedAiResponses();
    if (mounted) {
      setState(() {
        _responses = list;
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteResponse(String id) async {
    await OfflineService.deleteSavedAiResponse(id);
    _loadResponses();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_responses.isEmpty) {
      return const _EmptyState(message: 'No saved AI responses yet. Tap the bookmark icon in AI Chat to save any response!');
    }
    return RefreshIndicator(
      onRefresh: _loadResponses,
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _responses.length,
        itemBuilder: (_, i) {
          final item = _responses[i];
          final prompt = item['prompt'] ?? 'Travel Query';
          final response = item['response'] ?? '';
          final id = item['id']?.toString() ?? '';

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.smart_toy_rounded, color: AppColors.primary, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        prompt,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.textHint),
                      tooltip: 'Copy',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: response));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Response copied to clipboard')),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                      tooltip: 'Delete',
                      onPressed: () => _deleteResponse(id),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  response,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String message;

  const _EmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bookmark_border_rounded,
                size: 64, color: AppColors.textHint.withOpacity(0.5)),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textHint,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

