import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../services/ai_planner_service.dart';
import 'trip_result_screen.dart';

class TripPlannerScreen extends StatefulWidget {
  const TripPlannerScreen({super.key});

  @override
  State<TripPlannerScreen> createState() => _TripPlannerScreenState();
}

class _TripPlannerScreenState extends State<TripPlannerScreen> {
  final _sourceController = TextEditingController();
  final _destController = TextEditingController();
  String _selectedMode = 'Car';
  double _budget = 2000;
  bool _scenicStops = true;
  bool _foodStops = true;
  bool _restAreas = false;
  bool _isLoading = false;

  final List<Map<String, dynamic>> _transportModes = [
    {'label': 'Car', 'icon': Icons.directions_car_rounded},
    {'label': 'Bus', 'icon': Icons.directions_bus_rounded},
    {'label': 'Train', 'icon': Icons.train_rounded},
    {'label': 'Cab', 'icon': Icons.local_taxi_rounded},
    {'label': 'Flight', 'icon': Icons.flight_rounded},
  ];

  void _swapLocations() {
    final temp = _sourceController.text;
    _sourceController.text = _destController.text;
    _destController.text = temp;
  }

  void _generatePlan() async {
    if (_sourceController.text.isEmpty || _destController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please enter both source and destination')),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final itinerary = await AIPlannerService.generateItinerary(
        source: _sourceController.text,
        destination: _destController.text,
        mode: _selectedMode,
        budget: _budget,
        scenicStops: _scenicStops,
        foodStops: _foodStops,
        restAreas: _restAreas,
      );
      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TripResultScreen(
              source: _sourceController.text,
              destination: _destController.text,
              itinerary: itinerary,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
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
            const Text('Plan Your Trip'),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Route Input Card ─────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Source
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.my_location_rounded,
                            color: AppColors.primary, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _sourceController,
                          decoration: const InputDecoration(
                            hintText: 'From — Current location or city',
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Dotted line + swap
                  Row(
                    children: [
                      const SizedBox(width: 17),
                      Column(
                        children: List.generate(
                          3,
                          (_) => Container(
                            width: 2,
                            height: 5,
                            margin: const EdgeInsets.symmetric(vertical: 2),
                            color: AppColors.divider,
                          ),
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: _swapLocations,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.swap_vert_rounded,
                              color: AppColors.primary, size: 18),
                        ),
                      ),
                    ],
                  ),

                  // Destination
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEBEE),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.location_on_rounded,
                            color: AppColors.error, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _destController,
                          decoration: const InputDecoration(
                            hintText: 'To — Destination city or place',
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Transport Mode ───────────────────────────────────────────────
            const Text(
              'Transport Mode',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 80,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _transportModes.length,
                itemBuilder: (_, i) {
                  final mode = _transportModes[i];
                  final isSelected = _selectedMode == mode['label'];
                  return GestureDetector(
                    onTap: () =>
                        setState(() => _selectedMode = mode['label']),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 72,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.divider,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color:
                                      AppColors.primary.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                )
                              ]
                            : [],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            mode['icon'] as IconData,
                            color: isSelected
                                ? Colors.white
                                : AppColors.textSecondary,
                            size: 26,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            mode['label'] as String,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // ── Preferences ──────────────────────────────────────────────────
            const Text(
              'Preferences',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Container(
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
                children: [
                  _PrefToggle(
                    icon: Icons.landscape_rounded,
                    color: AppColors.success,
                    label: 'Add scenic stops',
                    value: _scenicStops,
                    onChanged: (v) => setState(() => _scenicStops = v),
                  ),
                  const Divider(height: 1, indent: 56),
                  _PrefToggle(
                    icon: Icons.restaurant_rounded,
                    color: AppColors.restaurant,
                    label: 'Add food stops',
                    value: _foodStops,
                    onChanged: (v) => setState(() => _foodStops = v),
                  ),
                  const Divider(height: 1, indent: 56),
                  _PrefToggle(
                    icon: Icons.local_parking_rounded,
                    color: AppColors.primary,
                    label: 'Add rest areas',
                    value: _restAreas,
                    onChanged: (v) => setState(() => _restAreas = v),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Budget Slider ────────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Budget Range',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '₹${_budget.toInt()}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColors.primary,
                inactiveTrackColor: AppColors.divider,
                thumbColor: AppColors.primary,
                overlayColor: AppColors.primary.withOpacity(0.1),
              ),
              child: Slider(
                value: _budget,
                min: 500,
                max: 20000,
                divisions: 39,
                onChanged: (v) => setState(() => _budget = v),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text('₹500',
                    style: TextStyle(
                        color: AppColors.textHint, fontSize: 12)),
                Text('₹20,000',
                    style: TextStyle(
                        color: AppColors.textHint, fontSize: 12)),
              ],
            ),

            const SizedBox(height: 32),

            // ── Generate Button ──────────────────────────────────────────────
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _generatePlan,
              icon: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.auto_awesome_rounded),
              label: Text(_isLoading ? 'Generating...' : 'Generate Trip Plan'),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _PrefToggle extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _PrefToggle({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
