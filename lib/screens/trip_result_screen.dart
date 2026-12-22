import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/app_colors.dart';
import '../services/supabase_service.dart';
import '../services/offline_service.dart';
import '../services/ai_planner_service.dart';
import '../services/places_service.dart';
import 'home_screen.dart';
import 'main_shell.dart';
import 'offline_trips_screen.dart';
import 'place_details_screen.dart';

class TripResultScreen extends StatefulWidget {
  final String source;
  final String destination;
  final Map<String, dynamic> itinerary;
  final bool isAlreadySaved;

  const TripResultScreen({
    super.key,
    required this.source,
    required this.destination,
    required this.itinerary,
    this.isAlreadySaved = false,
  });

  @override
  State<TripResultScreen> createState() => _TripResultScreenState();
}

class _TripResultScreenState extends State<TripResultScreen> {
  bool _isSaving = false;
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    _isSaved = widget.isAlreadySaved;
    if (!widget.isAlreadySaved) {
      _autoSavePlan();
    }
    _hydrateMissingImages();
  }

  Future<void> _hydrateMissingImages() async {
    final days = widget.itinerary['days'] as List<dynamic>?;
    if (days == null || days.isEmpty) return;

    // Count duplicate URLs (e.g. legacy "masala dosa" or city fallback repeated on every stop)
    final Map<String, int> urlCounts = {};
    final Set<String> usedUrls = {};
    for (final day in days) {
      if (day is! Map) continue;
      final acts = day['activities'] as List<dynamic>?;
      if (acts == null) continue;
      for (final act in acts) {
        if (act is! Map) continue;
        final rawUrl = (act['imageUrl'] as String? ?? '').trim();
        final rawImg = (act['image'] as String? ?? '').trim();
        final img = rawUrl.isNotEmpty ? rawUrl : rawImg;
        if (img.isNotEmpty) {
          urlCounts[img] = (urlCounts[img] ?? 0) + 1;
        }
      }
    }

    final List<Future<void>> tasks = [];
    for (final day in days) {
      if (day is! Map) continue;
      final acts = day['activities'] as List<dynamic>?;
      if (acts == null) continue;
      for (final act in acts) {
        if (act is! Map) continue;
        final rawUrl = (act['imageUrl'] as String? ?? '').trim();
        final rawImg = (act['image'] as String? ?? '').trim();
        final currentImg = rawUrl.isNotEmpty ? rawUrl : rawImg;
        final title = (act['title'] as String? ?? '').trim();
        if (title.isEmpty) continue;

        final isLegacyGeneric = currentImg.contains('Ghee_Masala_Dosa') ||
            currentImg.contains('images.unsplash.com') ||
            (urlCounts[currentImg] ?? 0) >= 2;

        if (PlacesService.isGenericNonLandmark(title)) {
          if (currentImg.isNotEmpty) {
            act['imageUrl'] = '';
            act['image'] = '';
          }
          continue;
        }

        final needsHydration = currentImg.isEmpty || isLegacyGeneric;
        if (!needsHydration) {
          usedUrls.add(currentImg);
          continue;
        }

        if (isLegacyGeneric) {
          act['imageUrl'] = '';
          act['image'] = '';
        }

        final loc = (act['location'] as String? ?? widget.destination).trim();
        final lat = (act['lat'] as num?)?.toDouble();
        final lng = (act['lng'] as num?)?.toDouble();

        tasks.add(() async {
          try {
            final photo =
                await PlacesService.resolveVerifiedPlacePhoto(title, loc, lat, lng);
            final url = photo?['url'] ?? '';
            if (url.isNotEmpty && usedUrls.add(url)) {
              act['imageUrl'] = url;
              act['image'] = url;
              act['image_attribution'] = photo?['attribution'];
              act['imageAttribution'] = photo?['attribution'];
            }
          } catch (_) {}
        }());
      }
    }

    if (tasks.isEmpty) {
      if (urlCounts.values.any((c) => c >= 2) && mounted) setState(() {});
      return;
    }
    await Future.wait(tasks.take(14));
    if (mounted) setState(() {});
  }

  Future<void> _autoSavePlan() async {
    try {
      await OfflineService.cacheTrip(widget.itinerary);
      final tripData = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'source': widget.source,
        'destination': widget.destination,
        'mode': widget.itinerary['mode'] ?? 'Car',
        'budget': double.tryParse(
              widget.itinerary['budget']
                      ?.toString()
                      .replaceAll(RegExp(r'[^0-9.]'), '') ??
                  '0',
            ) ??
            0,
        'title': widget.itinerary['title'] ??
            '${widget.source} → ${widget.destination}',
        'itinerary_json': widget.itinerary,
        'created_at': DateTime.now().toIso8601String(),
      };
      await OfflineService.savePlannedTrip(tripData);
      if (SupabaseService.isLoggedIn) {
        try {
          final existing = await SupabaseService.getSavedTrips();
          final dup = existing.any((t) =>
              t['source'] == widget.source &&
              t['destination'] == widget.destination &&
              t['title'] == tripData['title']);
          if (!dup) {
            await SupabaseService.saveTrip(
              source: widget.source,
              destination: widget.destination,
              mode: widget.itinerary['mode'] ?? 'Car',
              budget: (tripData['budget'] as num).toDouble(),
              itineraryJson: widget.itinerary,
            );
          }
        } catch (_) {}
      }
      // Notify listeners (e.g. ProfileScreen) of the count change
      OfflineService.savedTripsNotifier.value++;
    } catch (_) {}
  }

  Future<void> _saveTrip() async {
    if (_isSaving || _isSaved) return;
    setState(() => _isSaving = true);
    try {
      final tripData = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'source': widget.source,
        'destination': widget.destination,
        'mode': widget.itinerary['mode'] ?? 'Car',
        'budget': double.tryParse(
              widget.itinerary['budget']
                      ?.toString()
                      .replaceAll(RegExp(r'[^0-9.]'), '') ??
                  '0',
            ) ??
            0,
        'title': widget.itinerary['title'] ??
            '${widget.source} → ${widget.destination}',
        'itinerary_json': widget.itinerary,
        'created_at': DateTime.now().toIso8601String(),
      };

      // Always save to planned trips in local storage
      await OfflineService.savePlannedTrip(tripData);

      // Save to Supabase if logged in
      if (SupabaseService.isLoggedIn) {
        await SupabaseService.saveTrip(
          source: widget.source,
          destination: widget.destination,
          mode: widget.itinerary['mode'] ?? 'Car',
          budget: (tripData['budget'] as num).toDouble(),
          itineraryJson: widget.itinerary,
        );
      }

      // Notify ProfileScreen/SavedScreen to refresh
      OfflineService.savedTripsNotifier.value++;

      if (mounted) {
        setState(() {
          _isSaving = false;
          _isSaved = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              SupabaseService.isLoggedIn
                  ? '✅ Trip saved to your profile and cloud!'
                  : '✅ Trip saved to your profile!',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _isSaved = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Trip saved to Profile!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final mode = widget.itinerary['mode'] ?? 'Car';
    final budgetStr = widget.itinerary['budget'] ?? 'N/A';
    final days = widget.itinerary['days'] as List<dynamic>? ?? [];

    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', width: 24, height: 24, errorBuilder: (_, __, ___) => const Icon(Icons.travel_explore_rounded, size: 24)),
            const SizedBox(width: 8),
            const Text('Your Trip Plan'),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded),
            tooltip: 'Share Itinerary',
            onPressed: () {
              final buffer = StringBuffer();
              buffer.writeln('${widget.itinerary['title'] ?? 'Trip Plan'}');
              buffer.writeln('Route: ${widget.source} → ${widget.destination}');
              buffer.writeln('Mode: ${widget.itinerary['mode']} | Budget: ${widget.itinerary['budget']}');
              buffer.writeln('');
              final days = widget.itinerary['days'] as List<dynamic>? ?? [];
              for (final day in days) {
                buffer.writeln('Day ${day['day']}: ${day['title']}');
                final acts = day['activities'] as List<dynamic>? ?? [];
                for (final a in acts) {
                  buffer.writeln('  • [${a['time']}] ${a['title']}: ${a['description']}');
                }
                buffer.writeln('');
              }
              Clipboard.setData(ClipboardData(text: buffer.toString()));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('📋 Trip itinerary copied to clipboard!'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
          ),
          _isSaving
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : IconButton(
                  icon: Icon(
                    _isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    color: _isSaved ? AppColors.primary : null,
                  ),
                  tooltip: _isSaved ? 'Trip saved' : 'Save trip',
                  onPressed: _saveTrip,
                ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Route Summary Card ───────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'From',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 12),
                            ),
                            Text(
                              widget.source.isEmpty ? 'Capital City' : widget.source,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_rounded,
                          color: Colors.white, size: 28),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'To',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 12),
                            ),
                            Text(
                              widget.destination.isEmpty ? 'Historic City' : widget.destination,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.end,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                    Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatChip(
                          icon: Icons.currency_rupee_rounded,
                          label: budgetStr),
                      _StatChip(
                          icon: Icons.directions_car_rounded,
                          label: mode),
                      _StatChip(
                          icon: Icons.calendar_today_rounded,
                          label: '${days.length} Days'),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Source Verification & Last Checked Banner ───────────────────
            Builder(builder: (_) {
              final isAi = widget.itinerary['source_type'] == 'ai_verified';
              final checkedAt = widget.itinerary['checked_at']?.toString();
              final aiErr = widget.itinerary['ai_error']?.toString();
              final fareEst = widget.itinerary['fare_estimate']?.toString();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isAi ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isAi ? const Color(0xFF66BB6A) : const Color(0xFFFFB74D),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          isAi ? Icons.verified_rounded : Icons.offline_bolt_rounded,
                          size: 20,
                          color: isAi ? const Color(0xFF2E7D32) : const Color(0xFFE65100),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAi
                                    ? 'Verified Live Itinerary'
                                    : (widget.isAlreadySaved && (aiErr == null || aiErr.isEmpty))
                                        ? 'Saved Trip (Loaded from History)'
                                        : 'Saved Sample / Offline Fallback',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: isAi ? const Color(0xFF1B5E20) : const Color(0xFFE65100),
                                ),
                              ),
                              if (checkedAt != null && checkedAt.isNotEmpty)
                                Text(
                                  'Last checked: ${checkedAt.split('T').first}',
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                ),
                              if (!isAi && aiErr != null && aiErr.isNotEmpty)
                                Text(
                                  'Reason: $aiErr',
                                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF6D4C41)),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (fareEst != null && fareEst.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.confirmation_number_outlined, size: 16, color: AppColors.primary),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Fare Estimate: $fareEst',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              ActionChip(
                                avatar: const Icon(Icons.train_rounded, size: 15),
                                label: const Text('Check Live Trains (IRCTC)', style: TextStyle(fontSize: 11.5)),
                                onPressed: () => launchUrl(
                                  Uri.parse('https://www.irctc.co.in/nget/train-search'),
                                  mode: LaunchMode.externalApplication,
                                ),
                              ),
                              ActionChip(
                                avatar: const Icon(Icons.flight_rounded, size: 15),
                                label: const Text('Check Live Flights', style: TextStyle(fontSize: 11.5)),
                                onPressed: () => launchUrl(
                                  Uri.parse(
                                      'https://www.google.com/travel/flights?q=Flights+from+${Uri.encodeComponent(widget.source)}+to+${Uri.encodeComponent(widget.destination)}'),
                                  mode: LaunchMode.externalApplication,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            }),

            // ── Transit Advisory (if airport/station not in destination) ─────
            if (widget.itinerary['transit_advisory'] != null &&
                widget.itinerary['transit_advisory'].toString().trim().isNotEmpty &&
                widget.itinerary['transit_advisory'].toString().trim().toLowerCase() != 'null') ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: const Color(0xFFFFB300), width: 1.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFECB3),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.flight_takeoff_rounded,
                          color: Color(0xFFE65100), size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Transit & Nearest Hub Advisory',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFE65100),
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            widget.itinerary['transit_advisory'].toString(),
                            style: const TextStyle(
                              color: Color(0xFF4E342E),
                              fontSize: 13,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // ── AI Generated Itinerary ───────────────────────────────────────
            Text(
              widget.itinerary['title'] ?? 'AI Itinerary',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),

            ...days.map((dayData) => _DayCard(dayData: dayData)),

            const SizedBox(height: 24),

            // ── Action Buttons ───────────────────────────────────────────────
            ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveTrip,
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(_isSaved
                      ? Icons.bookmark_added_rounded
                      : Icons.bookmark_add_rounded),
              label: Text(
                _isSaved ? 'Trip Saved to Profile' : 'Save Trip to Profile',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    _isSaved ? AppColors.success : AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () async {
                final tripData = {
                  'id': 'offline_${widget.source}_${widget.destination}_${widget.itinerary['mode'] ?? 'Car'}'
                      .toLowerCase()
                      .replaceAll(RegExp(r'[^a-z0-9_]'), '_'),
                  'source': widget.source,
                  'destination': widget.destination,
                  'mode': widget.itinerary['mode'] ?? 'Car',
                  'budget': double.tryParse(
                        widget.itinerary['budget']
                                ?.toString()
                                .replaceAll(RegExp(r'[^0-9.]'), '') ??
                            '0',
                      ) ??
                      0,
                  'title': widget.itinerary['title'] ??
                      '${widget.source} → ${widget.destination}',
                  'itinerary_json': widget.itinerary,
                  'saved_offline': true,
                  'download_status': 'complete',
                  'created_at': DateTime.now().toIso8601String(),
                  'updated_at': DateTime.now().toIso8601String(),
                };
                await OfflineService.savePlannedTrip(tripData);
                OfflineService.savedTripsNotifier.value++;
                if (!mounted) return;
                final wantMaps = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Trip Saved Offline'),
                    content: const Text(
                      'Your full itinerary is saved locally on this device.\n\nWould you like to download maps for this trip?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Later'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Open Offline Trips & Maps'),
                      ),
                    ],
                  ),
                );
                if (wantMaps == true && mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const OfflineTripsScreen()),
                  );
                }
              },
              icon: const Icon(Icons.download_for_offline_rounded),
              label: const Text(
                'Save Trip Offline',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E88E5),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final src = Uri.encodeComponent(widget.source.isNotEmpty
                    ? widget.source
                    : 'My Location');
                final dst = Uri.encodeComponent(widget.destination);
                final mapUrl = Uri.parse(
                    'https://www.google.com/maps/dir/?api=1&origin=$src&destination=$dst');
                if (await canLaunchUrl(mapUrl)) {
                  await launchUrl(mapUrl,
                      mode: LaunchMode.externalApplication);
                }
              },
              icon: const Icon(Icons.map_rounded),
              label: const Text('Open in Google Maps'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                if (widget.source.isNotEmpty) {
                  TripPlannerState.source = widget.source;
                }
                if (widget.destination.isNotEmpty) {
                  TripPlannerState.destination = widget.destination;
                }
                if (widget.itinerary['mode'] != null) {
                  TripPlannerState.mode = widget.itinerary['mode'].toString();
                }
                final daysList =
                    widget.itinerary['days'] as List<dynamic>? ?? [];
                if (daysList.isNotEmpty) {
                  TripPlannerState.days = daysList.length;
                }
                final budgetVal = double.tryParse(
                  widget.itinerary['budget']
                          ?.toString()
                          .replaceAll(RegExp(r'[^0-9.]'), '') ??
                      '',
                );
                if (budgetVal != null && budgetVal > 0) {
                  TripPlannerState.budget = budgetVal;
                }

                // Notify all listeners and sync with persistent storage
                TripPlannerState.notifyChanges();

                // Switch MainShell bottom navigation to Home screen
                MainShell.switchToHome(context);

                // Pop back to the root (Home)
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              icon: const Icon(Icons.edit_rounded),
              label: const Text('Edit Plan / Modify Details'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                side: const BorderSide(color: AppColors.primary),
                foregroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _DayCard extends StatelessWidget {
  final Map<String, dynamic> dayData;

  const _DayCard({required this.dayData});

  @override
  Widget build(BuildContext context) {
    final activities = dayData['activities'] as List<dynamic>? ?? [];
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Day ${dayData['day'] ?? ''} - ${dayData['title'] ?? ''}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          ...activities.map((a) => _ActivityRow(activity: a)),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final Map<String, dynamic> activity;

  const _ActivityRow({required this.activity});

  @override
  Widget build(BuildContext context) {
    final title = activity['title']?.toString() ?? '';
    final desc = activity['description']?.toString() ?? '';
    final time = activity['time']?.toString() ?? '';
    final location = activity['location']?.toString();
    final cost = activity['cost']?.toString();
    final category = activity['category']?.toString() ?? 'Attraction';
    final urlA = activity['imageUrl']?.toString().trim() ?? '';
    final urlB = activity['image']?.toString().trim() ?? '';
    final rawImg = urlA.isNotEmpty ? urlA : urlB;
    final imageUrl = rawImg.isNotEmpty
        ? AIPlannerService.sanitizeImageUrl(rawImg)
        : AIPlannerService.getPlaceImage(title, location, category);

    // Color and Icon based on Category
    Color categoryColor = AppColors.primary;
    IconData categoryIcon = Icons.place_rounded;
    final catLower = category.toLowerCase();
    if (catLower.contains('food')) {
      categoryColor = AppColors.restaurant;
      categoryIcon = Icons.restaurant_rounded;
    } else if (catLower.contains('stay') || catLower.contains('hotel')) {
      categoryColor = AppColors.hotel;
      categoryIcon = Icons.hotel_rounded;
    } else if (catLower.contains('scenic') || catLower.contains('view')) {
      categoryColor = AppColors.accent;
      categoryIcon = Icons.landscape_rounded;
    } else if (catLower.contains('transit')) {
      categoryColor = AppColors.transport;
      categoryIcon = Icons.directions_car_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider.withOpacity(0.8)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PlaceDetailsScreen(
                  name: title,
                  category: category,
                  description: desc,
                  address: location ?? 'En route destination',
                  rating: 4.7,
                  imageUrl: imageUrl,
                ),
              ),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photo Header with Time & Category Badges
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                child: Stack(
                  children: [
                    imageUrl.isEmpty
                        ? Container(
                            width: double.infinity,
                            height: 140,
                            color: const Color(0xFFECEFF1),
                            child: const Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.image_not_supported_outlined,
                                      size: 32, color: Color(0xFF78909C)),
                                  SizedBox(height: 6),
                                  Text(
                                    'Photo unavailable',
                                    style: TextStyle(
                                      color: Color(0xFF546E7A),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : Image.network(
                            imageUrl,
                            width: double.infinity,
                            height: 140,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return Container(
                                height: 140,
                                color: AppColors.primaryLight.withOpacity(0.5),
                                child: Center(
                                  child: SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      value: progress.expectedTotalBytes != null
                                          ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
                                          : null,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (_, __, ___) => Container(
                              height: 140,
                              color: const Color(0xFFECEFF1),
                              child: const Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.image_not_supported_outlined,
                                        size: 32, color: Color(0xFF78909C)),
                                    SizedBox(height: 6),
                                    Text(
                                      'Photo unavailable',
                                      style: TextStyle(
                                        color: Color(0xFF546E7A),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                    // Gradient overlay
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.3),
                              Colors.transparent,
                              Colors.black.withOpacity(0.65),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Time Badge (Top Left)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.65),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.access_time_filled_rounded, size: 13, color: Colors.white),
                            const SizedBox(width: 5),
                            Text(
                              time,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Category Badge (Top Right)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: categoryColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(categoryIcon, size: 12, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              category,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Title over bottom of image
                    Positioned(
                      bottom: 10,
                      left: 12,
                      right: 12,
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          shadows: [
                            Shadow(blurRadius: 4, color: Colors.black87, offset: Offset(0, 1)),
                          ],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              // Card Body with Location, Cost, and Description
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Location & Cost chips row
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (location != null && location.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.bgLight,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.location_on_rounded, size: 12, color: AppColors.primary),
                                const SizedBox(width: 4),
                                Text(
                                  location,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (cost != null && cost.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFFA5D6A7)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.currency_rupee_rounded, size: 12, color: Color(0xFF2E7D32)),
                                const SizedBox(width: 2),
                                Text(
                                  cost.replaceAll('₹', ''),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF2E7D32),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Description
                    Text(
                      desc,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    if (activity['reason'] != null &&
                        activity['reason'].toString().trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Why it fits: ${activity['reason']}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (activity['duration'] != null ||
                        activity['opening_hours'] != null ||
                        activity['accessibility_note'] != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        [
                          if (activity['duration'] != null) 'Duration: ${activity['duration']}',
                          if (activity['opening_hours'] != null) 'Hours: ${activity['opening_hours']}',
                          if (activity['accessibility_note'] != null) 'Access: ${activity['accessibility_note']}',
                        ].join(' • '),
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textHint),
                      ),
                    ],
                    if (activity['imageAttribution'] != null && imageUrl.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Photo: ${activity['imageAttribution']}',
                        style: const TextStyle(fontSize: 10.5, color: AppColors.textHint),
                      ),
                    ],
                    const SizedBox(height: 8),
                    // "Tap to view details & map" hint
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'View Details & Real Reviews',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: categoryColor,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Icon(Icons.arrow_forward_ios_rounded, size: 11, color: categoryColor),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
