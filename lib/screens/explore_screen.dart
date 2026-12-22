import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../utils/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../services/places_service.dart';
import '../services/ai_planner_service.dart';
import 'place_details_screen.dart';

enum ExploreViewMode { split, map, list }

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String _selectedCategory = 'All';
  ExploreViewMode _viewMode = ExploreViewMode.split;
  bool _isLoading = true;
  bool _isLocating = false;

  LatLng _currentLocation = const LatLng(PlacesService.defaultLat, PlacesService.defaultLng);
  List<Map<String, dynamic>> _places = [];
  Map<String, dynamic>? _selectedPlace;
  final TextEditingController _searchController = TextEditingController();
  final MapController _mapController = MapController();
  String _searchQuery = '';

  final List<Map<String, dynamic>> _categories = [
    {'label': 'All', 'icon': Icons.apps_rounded, 'color': AppColors.primary},
    {'label': 'Restaurants', 'icon': Icons.restaurant_rounded, 'color': AppColors.restaurant},
    {'label': 'Hotels', 'icon': Icons.hotel_rounded, 'color': AppColors.hotel},
    {'label': 'Attractions', 'icon': Icons.museum_rounded, 'color': AppColors.attraction},
    {'label': 'Transport', 'icon': Icons.directions_bus_rounded, 'color': AppColors.transport},
    {'label': 'Fuel', 'icon': Icons.local_gas_station_rounded, 'color': AppColors.fuel},
  ];

  @override
  void initState() {
    super.initState();
    _initLocationAndPlaces();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initLocationAndPlaces() async {
    setState(() => _isLocating = true);
    final pos = await PlacesService.getCurrentLocation();
    if (pos != null && mounted) {
      setState(() {
        _currentLocation = LatLng(pos.latitude, pos.longitude);
        _isLocating = false;
      });
    } else if (mounted) {
      setState(() => _isLocating = false);
    }
    await _loadPlaces();
  }

  Future<void> _loadPlaces() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _selectedPlace = null;
    });

    final results = await PlacesService.fetchNearbyPlaces(
      lat: _currentLocation.latitude,
      lng: _currentLocation.longitude,
      category: _selectedCategory,
    );

    if (mounted) {
      setState(() {
        _places = results;
        _isLoading = false;
      });
    }
  }

  String _resolvePlaceImageUrl(Map<String, dynamic> place) {
    final raw = (place['imageUrl'] ?? place['image']) as String?;
    if (raw != null && raw.trim().isNotEmpty) {
      return AIPlannerService.sanitizeImageUrl(raw.trim());
    }
    return AIPlannerService.getPlaceImage(
      place['name'] as String? ?? '',
      place['address'] as String?,
      place['category'] as String?,
    );
  }

  List<Map<String, dynamic>> get _filteredPlaces {
    if (_searchQuery.trim().isEmpty) return _places;
    final q = _searchQuery.toLowerCase().trim();
    return _places.where((p) {
      final name = (p['name'] as String? ?? '').toLowerCase();
      final cat = (p['category'] as String? ?? '').toLowerCase();
      final desc = (p['desc'] as String? ?? '').toLowerCase();
      return name.contains(q) || cat.contains(q) || desc.contains(q);
    }).toList();
  }

  void _setLocationAndReload(double lat, double lng, String name) {
    setState(() {
      _currentLocation = LatLng(lat, lng);
      PlacesService.currentLat = lat;
      PlacesService.currentLng = lng;
      PlacesService.currentCity = name;
    });
    _mapController.move(_currentLocation, 14.5);
    _loadPlaces();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('📍 Location set to $name. Showing places within 3–4 km'),
        backgroundColor: AppColors.primary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showLocationSelectorSheet() {
    final searchCtrl = TextEditingController();
    List<Map<String, dynamic>> searchResults = [];
    bool isSearching = false;

    final collegePresets = [
      {'name': 'East West Institute of Technology (EWIT)', 'area': 'Anjananagar, Off Magadi Main Road', 'lat': 12.9845, 'lng': 77.4988, 'icon': Icons.school_rounded},
      {'name': 'PES University', 'area': 'Ring Road, Hosakerehalli', 'lat': 12.9342, 'lng': 77.5343, 'icon': Icons.school_rounded},
      {'name': 'RV College of Engineering (RVCE)', 'area': 'Mysore Road', 'lat': 12.9237, 'lng': 77.4987, 'icon': Icons.school_rounded},
      {'name': 'BMS College of Engineering (BMSCE)', 'area': 'Basavanagudi', 'lat': 12.9416, 'lng': 77.5658, 'icon': Icons.school_rounded},
      {'name': 'MS Ramaiah Institute of Tech (MSRIT)', 'area': 'Mathikere', 'lat': 13.0308, 'lng': 77.5649, 'icon': Icons.school_rounded},
      {'name': 'Dayananda Sagar College (DSCE)', 'area': 'Kumaraswamy Layout', 'lat': 12.9081, 'lng': 77.5663, 'icon': Icons.school_rounded},
      {'name': 'Christ University', 'area': 'Hosur Road / Dairy Circle', 'lat': 12.9344, 'lng': 77.6060, 'icon': Icons.school_rounded},
      {'name': 'BMSIT & Management', 'area': 'Yelahanka', 'lat': 13.1332, 'lng': 77.5684, 'icon': Icons.school_rounded},
      {'name': 'Bangalore Institute of Tech (BIT)', 'area': 'VV Puram / City Market', 'lat': 12.9567, 'lng': 77.5753, 'icon': Icons.school_rounded},
    ];

    final cityPresets = [
      {'name': 'Srirampura & Malleshwaram', 'area': 'West-Central Bengaluru', 'lat': 12.9964, 'lng': 77.5629, 'icon': Icons.location_city_rounded},
      {'name': 'KSR Railway Station & Majestic', 'area': 'Central Transit Hub', 'lat': 12.9781, 'lng': 77.5696, 'icon': Icons.train_rounded},
      {'name': 'MG Road & Brigade Road', 'area': 'Central Commercial Core', 'lat': 12.9754, 'lng': 77.6067, 'icon': Icons.storefront_rounded},
      {'name': 'Koramangala & Indiranagar', 'area': 'South-East Tech Hub', 'lat': 12.9352, 'lng': 77.6245, 'icon': Icons.coffee_rounded},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          height: MediaQuery.of(ctx).size.height * 0.85,
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Your Location',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Picks places strictly within 3–4 km radius',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Search Bar
              TextField(
                controller: searchCtrl,
                decoration: InputDecoration(
                  hintText: 'Search college, campus, or landmark...',
                  prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                  suffixIcon: isSearching
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : (searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () {
                                searchCtrl.clear();
                                setSheetState(() => searchResults.clear());
                              },
                            )
                          : null),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (val) async {
                  if (val.trim().length >= 3) {
                    setSheetState(() => isSearching = true);
                    final res = await PlacesService.searchLocation(val.trim());
                    setSheetState(() {
                      searchResults = res;
                      isSearching = false;
                    });
                  } else {
                    setSheetState(() => searchResults.clear());
                  }
                },
              ),
              const SizedBox(height: 14),

              // Live Search Results
              if (searchResults.isNotEmpty) ...[
                const Text(
                  'Search Results',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: ListView.builder(
                    itemCount: searchResults.length,
                    itemBuilder: (_, i) {
                      final item = searchResults[i];
                      return ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.primary,
                          radius: 18,
                          child: Icon(Icons.place_rounded, color: Colors.white, size: 18),
                        ),
                        title: Text(item['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        subtitle: Text(
                          item['fullName'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          _setLocationAndReload(
                            item['lat'] as double,
                            item['lng'] as double,
                            item['name'] as String,
                          );
                        },
                      );
                    },
                  ),
                ),
              ] else ...[
                // Auto Detect Button
                ListTile(
                  tileColor: AppColors.primary.withOpacity(0.08),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.primary,
                    radius: 18,
                    child: Icon(Icons.my_location_rounded, color: Colors.white, size: 18),
                  ),
                  title: const Text('Auto-Detect Current GPS', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  subtitle: const Text('Use live device & browser GPS coordinates', style: TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
                  onTap: () {
                    Navigator.pop(ctx);
                    _initLocationAndPlaces();
                  },
                ),
                const SizedBox(height: 16),

                const Text(
                  '🎓 College & University Campuses',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 8),

                Expanded(
                  child: ListView(
                    children: [
                      ...collegePresets.map((c) => ListTile(
                            dense: true,
                            leading: CircleAvatar(
                              backgroundColor: Colors.blue.shade50,
                              radius: 16,
                              child: Icon(c['icon'] as IconData, color: Colors.blue.shade700, size: 16),
                            ),
                            title: Text(c['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            subtitle: Text(c['area'] as String, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppColors.textHint),
                            onTap: () {
                              Navigator.pop(ctx);
                              _setLocationAndReload(
                                c['lat'] as double,
                                c['lng'] as double,
                                c['name'] as String,
                              );
                            },
                          )),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          '🏙️ Popular City Hubs',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                        ),
                      ),
                      ...cityPresets.map((c) => ListTile(
                            dense: true,
                            leading: CircleAvatar(
                              backgroundColor: Colors.purple.shade50,
                              radius: 16,
                              child: Icon(c['icon'] as IconData, color: Colors.purple.shade700, size: 16),
                            ),
                            title: Text(c['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                            subtitle: Text(c['area'] as String, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppColors.textHint),
                            onTap: () {
                              Navigator.pop(ctx);
                              _setLocationAndReload(
                                c['lat'] as double,
                                c['lng'] as double,
                                c['name'] as String,
                              );
                            },
                          )),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _onCategorySelected(String category) {
    setState(() => _selectedCategory = category);
    _loadPlaces();
  }

  void _recenterMap() {
    _mapController.move(_currentLocation, 14.5);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/images/logo.png',
              width: 24,
              height: 24,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.travel_explore_rounded, size: 24),
            ),
            const SizedBox(width: 8),
            const Text('Explore Nearby'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Choose Location / Campus',
            icon: const Icon(Icons.edit_location_alt_rounded, color: AppColors.primary),
            onPressed: _showLocationSelectorSheet,
          ),
          IconButton(
            tooltip: 'My Location',
            icon: _isLocating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_rounded, color: AppColors.primary),
            onPressed: _initLocationAndPlaces,
          ),
          IconButton(
            tooltip: _viewMode == ExploreViewMode.split
                ? 'Full Map View'
                : (_viewMode == ExploreViewMode.map ? 'List View Only' : 'Split View (Map + List)'),
            icon: Icon(
              _viewMode == ExploreViewMode.split
                  ? Icons.map_rounded
                  : (_viewMode == ExploreViewMode.map ? Icons.list_rounded : Icons.splitscreen_rounded),
              color: AppColors.primary,
            ),
            onPressed: () {
              setState(() {
                if (_viewMode == ExploreViewMode.split) {
                  _viewMode = ExploreViewMode.map;
                } else if (_viewMode == ExploreViewMode.map) {
                  _viewMode = ExploreViewMode.list;
                } else {
                  _viewMode = ExploreViewMode.split;
                }
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search Bar ───────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: AppSearchBar(
              hint: 'Search nearby places...',
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),

          // ── Interactive Location & Campus Banner ─────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: InkWell(
              onTap: _showLocationSelectorSheet,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isLocating ? Icons.gps_not_fixed_rounded : Icons.location_on_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  _isLocating ? 'Detecting location...' : PlacesService.currentCity,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  '3–4 km radius',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Tap to change college or search location • Live OSM',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textSecondary.withOpacity(0.85),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.edit_location_alt_rounded, size: 13, color: AppColors.primary),
                          SizedBox(width: 3),
                          Text(
                            'Change',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Category Tabs ────────────────────────────────────────────────
          SizedBox(
            height: 52,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _categories.length,
              itemBuilder: (_, i) {
                final cat = _categories[i];
                final isSelected = _selectedCategory == cat['label'];
                return GestureDetector(
                  onTap: () => _onCategorySelected(cat['label']),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? (cat['color'] as Color) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? (cat['color'] as Color) : AppColors.divider,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          cat['icon'] as IconData,
                          size: 15,
                          color: isSelected ? Colors.white : (cat['color'] as Color),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          cat['label'] as String,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // ── Location Status Bar ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.location_on_rounded, size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  _isLocating ? 'Locating device...' : 'Showing results near you',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const Spacer(),
                if (_isLoading)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Text(
                    '${_filteredPlaces.length} places',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),

          // ── Content View (Split / Map / List) ────────────────────────────
          if (_viewMode == ExploreViewMode.map) ...[
            Expanded(
              child: _buildMapSection(isExpanded: true),
            ),
          ] else if (_viewMode == ExploreViewMode.list) ...[
            Expanded(
              child: _buildListView(),
            ),
          ] else ...[
            // ── Split View (Interactive Map on Top + Places Listing Below) ───
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 230,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primary.withOpacity(0.25)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0F000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: _buildMapSection(isExpanded: false),
                ),
              ),
            ),
            Expanded(
              child: _buildListView(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildListView() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_filteredPlaces.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.location_searching_rounded,
                  size: 64, color: AppColors.textHint.withOpacity(0.5)),
              const SizedBox(height: 16),
              Text(
                _searchQuery.isNotEmpty ? 'No results for "$_searchQuery"' : 'No places found',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                _selectedCategory != 'All'
                    ? 'No matches in "$_selectedCategory". Tap below to search across all places.'
                    : 'Try refreshing to update your GPS location.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              if (_selectedCategory != 'All') ...[
                ElevatedButton.icon(
                  onPressed: () => _onCategorySelected('All'),
                  icon: const Icon(Icons.explore_rounded, size: 18),
                  label: const Text('Search in All Categories'),
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton.icon(
                onPressed: _loadPlaces,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refresh Places'),
              ),
            ],
          ),
        ),
      );
    }


    return RefreshIndicator(
      onRefresh: _loadPlaces,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _filteredPlaces.length,
        itemBuilder: (_, i) {
          final place = _filteredPlaces[i];
          final isSelected = _selectedPlace != null && _selectedPlace!['id'] == place['id'];
          final placeImg = _resolvePlaceImageUrl(place);
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PlaceDetailsScreen(
                  name: place['name'] ?? '',
                  category: place['category'] ?? 'Attractions',
                  description: place['desc'],
                  distance: place['distance'],
                  rating: place['rating'],
                  lat: place['lat'],
                  lng: place['lng'],
                  address: place['address'],
                  imageUrl: placeImg,
                ),
              ),
            ),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary.withOpacity(0.06) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.divider.withOpacity(0.5),
                  width: isSelected ? 2 : 1,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // 76x76 Place Photo Thumbnail
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 76,
                      height: 76,
                      color: AppColors.primaryLight,
                      child: Image.network(
                        _resolvePlaceImageUrl(place),
                        width: 76,
                        height: 76,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            color: (place['color'] as Color? ?? AppColors.primary).withOpacity(0.12),
                            child: Center(
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  value: progress.expectedTotalBytes != null
                                      ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
                                      : null,
                                  color: place['color'] as Color? ?? AppColors.primary,
                                ),
                              ),
                            ),
                          );
                        },
                        errorBuilder: (_, __, ___) => Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                (place['color'] as Color? ?? AppColors.primary).withOpacity(0.85),
                                AppColors.primary,
                              ],
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              place['icon'] as IconData? ?? Icons.place_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          place['name'] as String? ?? 'Place',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          place['desc'] as String? ?? '',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.star_rounded, size: 14, color: AppColors.warning),
                            const SizedBox(width: 3),
                            Text(
                              '${place['rating'] ?? 4.5}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Icon(Icons.navigation_rounded, size: 12, color: AppColors.textHint),
                            const SizedBox(width: 3),
                            Text(
                              place['distance'] as String? ?? '',
                              style: const TextStyle(fontSize: 12, color: AppColors.textHint),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.directions_rounded, color: AppColors.primary),
                    tooltip: 'Directions',
                    onPressed: () {
                      PlacesService.openDirections(
                        lat: place['lat'],
                        lng: place['lng'],
                        name: place['name'],
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMapSection({required bool isExpanded}) {
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _currentLocation,
            initialZoom: 14.0,
            onTap: (_, __) => setState(() => _selectedPlace = null),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.voyagemind.travel_guide_app',
            ),
            MarkerLayer(
              markers: [
                // User Current / Selected Campus Location Marker
                Marker(
                  point: _currentLocation,
                  width: 150,
                  height: 64,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                        ),
                        child: Text(
                          '📍 ${PlacesService.currentCity}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: const [
                            BoxShadow(color: Colors.black38, blurRadius: 6),
                          ],
                        ),
                        child: const Icon(Icons.my_location_rounded, size: 14, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                // Place Markers
                ..._filteredPlaces.map((place) {
                  final pLat = place['lat'] as double?;
                  final pLng = place['lng'] as double?;
                  if (pLat == null || pLng == null) return const Marker(point: LatLng(0, 0), child: SizedBox());

                  final isSelected = _selectedPlace?['id'] == place['id'];
                  final color = place['color'] as Color? ?? AppColors.primary;

                  return Marker(
                    point: LatLng(pLat, pLng),
                    width: isSelected ? 46 : 34,
                    height: isSelected ? 46 : 34,
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _selectedPlace = place);
                        _mapController.move(LatLng(pLat, pLng), 15.0);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: isSelected ? color : color.withOpacity(0.9),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: isSelected ? 3 : 2,
                          ),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 5),
                          ],
                        ),
                        child: Icon(
                          place['icon'] as IconData? ?? Icons.place_rounded,
                          color: Colors.white,
                          size: isSelected ? 20 : 16,
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ],
        ),

        // Controls at Top-Right of Map (Recenter + Fullscreen toggle)
        Positioned(
          top: 10,
          right: 10,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FloatingActionButton.small(
                heroTag: 'map_recenter_${isExpanded ? "exp" : "splt"}',
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                elevation: 3,
                tooltip: 'Recenter Map',
                onPressed: _recenterMap,
                child: const Icon(Icons.my_location_rounded, size: 18),
              ),
              const SizedBox(width: 8),
              FloatingActionButton.small(
                heroTag: 'map_toggle_${isExpanded ? "exp" : "splt"}',
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                elevation: 3,
                tooltip: isExpanded ? 'Show Places Below (Split)' : 'Expand Full Map',
                onPressed: () {
                  setState(() {
                    _viewMode = isExpanded ? ExploreViewMode.split : ExploreViewMode.map;
                  });
                },
                child: Icon(
                  isExpanded ? Icons.splitscreen_rounded : Icons.fullscreen_rounded,
                  size: 20,
                ),
              ),
            ],
          ),
        ),

        // Selected Place Bottom Card Preview (in full map mode)
        if (isExpanded && _selectedPlace != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: _buildSelectedPlaceCard(),
          ),
      ],
    );
  }

  Widget _buildSelectedPlaceCard() {
    if (_selectedPlace == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 52,
              height: 52,
              color: AppColors.primaryLight,
              child: Image.network(
                _resolvePlaceImageUrl(_selectedPlace!),
                width: 52,
                height: 52,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: (_selectedPlace!['color'] as Color? ?? AppColors.primary).withOpacity(0.15),
                  child: Center(
                    child: Icon(
                      _selectedPlace!['icon'] as IconData? ?? Icons.place_rounded,
                      color: _selectedPlace!['color'] as Color? ?? AppColors.primary,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _selectedPlace!['name'] as String? ?? '',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${_selectedPlace!['category']} • ${_selectedPlace!['distance']}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.directions_rounded, color: AppColors.primary),
            tooltip: 'Directions',
            onPressed: () {
              PlacesService.openDirections(
                lat: _selectedPlace!['lat'],
                lng: _selectedPlace!['lng'],
                name: _selectedPlace!['name'],
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.textHint),
            tooltip: 'View Details',
            onPressed: () {
              final selImg = _resolvePlaceImageUrl(_selectedPlace!);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlaceDetailsScreen(
                    name: _selectedPlace!['name'] ?? '',
                    category: _selectedPlace!['category'] ?? 'Attractions',
                    description: _selectedPlace!['desc'],
                    distance: _selectedPlace!['distance'],
                    rating: _selectedPlace!['rating'],
                    lat: _selectedPlace!['lat'],
                    lng: _selectedPlace!['lng'],
                    address: _selectedPlace!['address'],
                    imageUrl: selImg,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
