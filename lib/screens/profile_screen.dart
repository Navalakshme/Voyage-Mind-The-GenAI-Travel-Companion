import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../services/supabase_service.dart';
import '../services/offline_service.dart';
import 'auth/login_screen.dart';
import 'offline_trips_screen.dart';
import 'saved_screen.dart';
import 'settings_screen.dart';
import 'trip_result_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _tripsCount = 0;
  int _savedPlacesCount = 0;
  bool _hasOfflineTrip = false;
  Map<String, dynamic>? _offlineTrip;
  List<Map<String, dynamic>> _plannedTrips = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
    OfflineService.savedTripsNotifier.addListener(_loadProfileData);
  }

  @override
  void dispose() {
    OfflineService.savedTripsNotifier.removeListener(_loadProfileData);
    super.dispose();
  }

  Future<void> _loadProfileData() async {
    setState(() => _isLoading = true);
    try {
      final supabaseTrips = await SupabaseService.getSavedTrips();
      final localPlaces = await OfflineService.getSavedPlaces();
      List<Map<String, dynamic>> cloudPlaces = [];
      if (SupabaseService.isLoggedIn) {
        try {
          cloudPlaces = await SupabaseService.getSavedPlaces();
        } catch (_) {}
      }
      final allPlacesMap = <String, Map<String, dynamic>>{};
      for (final p in localPlaces) {
        allPlacesMap[p['name'].toString().toLowerCase()] = p;
      }
      for (final p in cloudPlaces) {
        allPlacesMap[p['name'].toString().toLowerCase()] = p;
      }

      final cached = await OfflineService.getCachedTrip();
      final localPlannedTrips = await OfflineService.getPlannedTrips();

      // Deduplicate trips across local storage & Supabase
      final allTripsMap = <String, Map<String, dynamic>>{};
      for (final t in localPlannedTrips) {
        final key = '${t['source']}_${t['destination']}_${t['title']}';
        allTripsMap[key] = t;
      }
      for (final t in supabaseTrips) {
        final key = '${t['source']}_${t['destination']}_${t['title']}';
        allTripsMap[key] = t;
      }
      final mergedPlannedTrips = allTripsMap.values.toList();

      if (mounted) {
        setState(() {
          _plannedTrips = mergedPlannedTrips;
          _tripsCount = mergedPlannedTrips.length;
          _savedPlacesCount = allPlacesMap.length;
          _hasOfflineTrip = cached != null;
          _offlineTrip = cached;
          _isLoading = false;
        });
      }

    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deletePlannedTrip(Map<String, dynamic> trip) async {
    final tripId = trip['id']?.toString() ?? '';
    try {
      if (tripId.isNotEmpty) {
        await OfflineService.deletePlannedTrip(tripId);
        if (SupabaseService.isLoggedIn) {
          await SupabaseService.deleteTrip(tripId);
        }
      }
      setState(() {
        _plannedTrips.removeWhere((t) => t['id']?.toString() == tripId);
        _tripsCount = _plannedTrips.length;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Trip plan removed'),
            backgroundColor: AppColors.textPrimary,
          ),
        );
      }
    } catch (_) {}
  }

  Future<void> _syncLocalTripsToCloud() async {
    if (!SupabaseService.isLoggedIn) {
      await _loadProfileData();
      return;
    }
    setState(() => _isLoading = true);
    try {
      final cloudTrips = await SupabaseService.getSavedTrips();
      final localTrips = await OfflineService.getPlannedTrips();
      final cloudKeys = cloudTrips
          .map((t) => '${t['source']}_${t['destination']}_${t['title']}'.toLowerCase())
          .toSet();
      int uploaded = 0;
      for (final t in localTrips) {
        final key = '${t['source']}_${t['destination']}_${t['title']}'.toLowerCase();
        if (!cloudKeys.contains(key)) {
          final itin = t['itinerary_json'];
          if (itin is Map<String, dynamic>) {
            await SupabaseService.saveTrip(
              source: t['source']?.toString() ?? '',
              destination: t['destination']?.toString() ?? '',
              mode: t['mode']?.toString() ?? 'Car',
              budget: (t['budget'] as num?)?.toDouble() ?? 0,
              itineraryJson: itin,
            );
            cloudKeys.add(key);
            uploaded++;
          }
        }
      }
      await _loadProfileData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(uploaded > 0
                ? 'Synced $uploaded local trip(s) to cloud!'
                : 'All trips are synced with cloud.'),
          ),
        );
      }
    } catch (_) {
      await _loadProfileData();
    }
  }

  void _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to log out of VoyageMind?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await SupabaseService.signOut();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
      }
    }
  }

  void _openOfflineTrip() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const OfflineTripsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService.currentUser;
    final email = user?.email ?? 'traveler@voyagemind.com';
    final name = (user?.userMetadata?['full_name'] as String?)?.isNotEmpty == true
        ? user!.userMetadata!['full_name'] as String
        : email.split('@').first;

    return Scaffold(
      backgroundColor: AppColors.bgLight,
      body: RefreshIndicator(
        onRefresh: _loadProfileData,
        child: CustomScrollView(
          slivers: [
            // ── Profile Header ───────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 50, 20, 28),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.primaryDark],
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.elliptical(200, 40),
                  ),
                ),
                child: Column(
                  children: [
                    // Top app bar icons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Image.asset(
                          'assets/images/logo.png',
                          width: 28,
                          height: 28,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.travel_explore_rounded, color: Colors.white, size: 28),
                        ),
                        IconButton(
                          icon: const Icon(Icons.settings_outlined, color: Colors.white),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const SettingsScreen()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Avatar and Name Row
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 38,
                          backgroundColor: Colors.white,
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'T',
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                email,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withOpacity(0.85),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    // Stats row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _StatItem(
                          label: 'Saved Trips',
                          value: _isLoading ? '...' : '$_tripsCount',
                        ),
                        _StatItem(
                          label: 'Bookmarks',
                          value: _isLoading ? '...' : '$_savedPlacesCount',
                        ),
                        _StatItem(
                          label: 'Offline Trip',
                          value: _hasOfflineTrip ? 'Ready' : 'None',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),

            // ── Planned Trips Section ──────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Planned Trips',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${_plannedTrips.length}',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_plannedTrips.isNotEmpty)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const SavedScreen()),
                        ),
                        icon: const Icon(Icons.arrow_forward_rounded,
                            size: 16, color: AppColors.primary),
                        label: const Text(
                          'View All',
                          style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            if (_plannedTrips.isEmpty)
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.route_rounded,
                            color: AppColors.primary, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'No planned trips yet',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Generate a trip plan using the AI Planner to view it here anytime!',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final trip = _plannedTrips[index];
                    final source = trip['source'] ?? '';
                    final dest = trip['destination'] ?? '';
                    final mode = trip['mode'] ?? 'Car';
                    final budget = trip['budget']?.toString() ?? '0';
                    final dynamic rawIt = trip['itinerary_json'] ?? trip;
                    final Map<String, dynamic> itMap =
                        rawIt is Map<String, dynamic>
                            ? rawIt
                            : {
                                'title': '$source to $dest',
                                'mode': mode,
                                'budget': '₹$budget',
                                'days': [],
                              };
                    final daysCount =
                        (itMap['days'] as List<dynamic>?)?.length ?? 0;

                    return Container(
                      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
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
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.near_me_rounded,
                                    color: AppColors.primary, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '$source → $dest',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      itMap['title'] ?? 'AI Itinerary',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textHint,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.delete_outline_rounded,
                                    color: AppColors.error, size: 20),
                                tooltip: 'Delete Trip',
                                onPressed: () => _deletePlannedTrip(trip),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.bgLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.directions_car_rounded,
                                        size: 13,
                                        color: AppColors.textSecondary),
                                    const SizedBox(width: 4),
                                    Text(
                                      mode,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.bgLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.currency_rupee_rounded,
                                        size: 13,
                                        color: AppColors.textSecondary),
                                    const SizedBox(width: 2),
                                    Text(
                                      budget,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                              if (daysCount > 0) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.bgLight,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.calendar_today_rounded,
                                          size: 13,
                                          color: AppColors.textSecondary),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$daysCount Days',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                            fontWeight: FontWeight.w500),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const Spacer(),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 8),
                                  minimumSize: Size.zero,
                                  visualDensity: VisualDensity.compact,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => TripResultScreen(
                                        source: source,
                                        destination: dest,
                                        itinerary: itMap,
                                        isAlreadySaved: true,
                                      ),

                                    ),
                                  );
                                },
                                child: const Text(
                                  'View Plan',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                  childCount: _plannedTrips.length,
                ),
              ),

            // ── Quick Categories ───────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Account & Tools',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (_isLoading)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
              ),
            ),

            // ── Menu Grid ──────────────────────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.25,
                ),
                delegate: SliverChildListDelegate([
                  _GridMenuItem(
                    icon: Icons.map_rounded,
                    color: AppColors.cardBlue,
                    label: 'My Trips (${_tripsCount})',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SavedScreen()),
                    ),
                  ),
                  _GridMenuItem(
                    icon: Icons.bookmark_rounded,
                    color: AppColors.cardRed,
                    label: 'Bookmarks (${_savedPlacesCount})',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SavedScreen()),
                    ),
                  ),
                  _GridMenuItem(
                    icon: Icons.cloud_off_rounded,
                    color: AppColors.cardTeal,
                    label: 'Offline Trips',
                    onTap: _openOfflineTrip,
                  ),
                  _GridMenuItem(
                    icon: Icons.settings_rounded,
                    color: AppColors.cardPurple,
                    label: 'Settings',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    ),
                  ),
                  _GridMenuItem(
                    icon: Icons.refresh_rounded,
                    color: AppColors.cardOrange,
                    label: 'Sync Data',
                    onTap: _syncLocalTripsToCloud,
                  ),
                  _GridMenuItem(
                    icon: Icons.logout_rounded,
                    color: AppColors.error,
                    label: 'Log Out',
                    onTap: _logout,
                  ),
                ]),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;

  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withOpacity(0.85),
          ),
        ),
      ],
    );
  }
}

class _GridMenuItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _GridMenuItem({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
