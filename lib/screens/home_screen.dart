import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';
import '../services/ai_planner_service.dart';
import 'trip_result_screen.dart';

/// Persistent in-memory & local storage state so user inputs are NEVER lost
class TripPlannerState {
  static String source = '';
  static String destination = '';
  static String mode = 'Car';
  static double budget = 2000;
  static int days = 3;
  static bool scenicStops = true;
  static bool foodStops = true;
  static bool restAreas = false;
  static bool hasDestinationStay = false;
  static int destinationStayDays = 1;
  static List<String> interests = ['Heritage and culture', 'Nature'];
  static String budgetLevel = 'standard';
  static String pace = 'balanced';
  static bool seniorFriendly = false;
  static bool accessibilityNeeds = false;
  static int adults = 2;
  static int children = 0;
  static String childrenAges = '';
  static double maxWalkingKm = 3.0;
  static DateTime startDate = DateTime.now().add(const Duration(days: 1));
  static String departureTime = '07:00 AM';

  static final ValueNotifier<int> changeNotifier = ValueNotifier<int>(0);

  static const String _kSource = 'planner_source';
  static const String _kDest = 'planner_dest';
  static const String _kMode = 'planner_mode';
  static const String _kBudget = 'planner_budget';
  static const String _kDays = 'planner_days';
  static const String _kScenic = 'planner_scenic';
  static const String _kFood = 'planner_food';
  static const String _kRest = 'planner_rest';
  static const String _kHasDestStay = 'planner_has_dest_stay';
  static const String _kDestStayDays = 'planner_dest_stay_days';
  static const String _kInterests = 'planner_interests';
  static const String _kBudgetLevel = 'planner_budget_level';
  static const String _kPace = 'planner_pace';
  static const String _kSenior = 'planner_senior';
  static const String _kAccess = 'planner_access';
  static const String _kAdults = 'planner_adults';
  static const String _kChildren = 'planner_children';
  static const String _kChildrenAges = 'planner_children_ages';
  static const String _kMaxWalk = 'planner_max_walk';
  static const String _kDepTime = 'planner_dep_time';

  static void notifyChanges() {
    changeNotifier.value++;
    saveToStorage();
  }

  static Future<void> saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSource, source);
      await prefs.setString(_kDest, destination);
      await prefs.setString(_kMode, mode);
      await prefs.setDouble(_kBudget, budget);
      await prefs.setInt(_kDays, days);
      await prefs.setBool(_kScenic, scenicStops);
      await prefs.setBool(_kFood, foodStops);
      await prefs.setBool(_kRest, restAreas);
      await prefs.setBool(_kHasDestStay, hasDestinationStay);
      await prefs.setInt(_kDestStayDays, destinationStayDays);
      await prefs.setStringList(_kInterests, interests);
      await prefs.setString(_kBudgetLevel, budgetLevel);
      await prefs.setString(_kPace, pace);
      await prefs.setBool(_kSenior, seniorFriendly);
      await prefs.setBool(_kAccess, accessibilityNeeds);
      await prefs.setInt(_kAdults, adults);
      await prefs.setInt(_kChildren, children);
      await prefs.setString(_kChildrenAges, childrenAges);
      await prefs.setDouble(_kMaxWalk, maxWalkingKm);
      await prefs.setString(_kDepTime, departureTime);
    } catch (_) {}
  }

  static Future<void> loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final s = prefs.getString(_kSource);
      final d = prefs.getString(_kDest);
      final m = prefs.getString(_kMode);
      final b = prefs.getDouble(_kBudget);
      final dy = prefs.getInt(_kDays);
      final sc = prefs.getBool(_kScenic);
      final fd = prefs.getBool(_kFood);
      final ra = prefs.getBool(_kRest);
      final hds = prefs.getBool(_kHasDestStay);
      final dsd = prefs.getInt(_kDestStayDays);
      final ints = prefs.getStringList(_kInterests);
      final bl = prefs.getString(_kBudgetLevel);
      final pc = prefs.getString(_kPace);
      final sr = prefs.getBool(_kSenior);
      final ac = prefs.getBool(_kAccess);
      final ad = prefs.getInt(_kAdults);
      final ch = prefs.getInt(_kChildren);
      final ca = prefs.getString(_kChildrenAges);
      final mw = prefs.getDouble(_kMaxWalk);
      final dt = prefs.getString(_kDepTime);

      if (s != null && s.isNotEmpty) source = s;
      if (d != null && d.isNotEmpty) destination = d;
      if (m != null && m.isNotEmpty) mode = m;
      if (b != null && b > 0) budget = b;
      if (dy != null && dy > 0) days = dy;
      if (sc != null) scenicStops = sc;
      if (fd != null) foodStops = fd;
      if (ra != null) restAreas = ra;
      if (hds != null) hasDestinationStay = hds;
      if (dsd != null && dsd > 0) destinationStayDays = dsd;
      if (ints != null) interests = ints;
      if (bl != null) budgetLevel = bl;
      if (pc != null) pace = pc;
      if (sr != null) seniorFriendly = sr;
      if (ac != null) accessibilityNeeds = ac;
      if (ad != null && ad > 0) adults = ad;
      if (ch != null && ch >= 0) children = ch;
      if (ca != null) childrenAges = ca;
      if (mw != null && mw > 0) maxWalkingKm = mw;
      if (dt != null && dt.isNotEmpty) departureTime = dt;

      changeNotifier.value++;
    } catch (_) {}
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  late final TextEditingController _sourceController;
  late final TextEditingController _destController;
  late final TextEditingController _customDaysController;
  late final TextEditingController _budgetController;
  String _selectedMode = 'Car';
  double _budget = 2000;
  int _selectedDays = 3;
  bool _hasDestinationStay = false;
  int _destinationStayDays = 1;
  bool _scenicStops = true;
  bool _foodStops = true;
  bool _restAreas = false;
  bool _isLoading = false;
  List<String> _selectedInterests = List<String>.from(TripPlannerState.interests);
  String _budgetLevel = TripPlannerState.budgetLevel;
  String _pace = TripPlannerState.pace;
  bool _seniorFriendly = TripPlannerState.seniorFriendly;
  bool _accessibilityNeeds = TripPlannerState.accessibilityNeeds;
  int _adults = TripPlannerState.adults;
  int _children = TripPlannerState.children;
  final TextEditingController _childrenAgesCtrl =
      TextEditingController(text: TripPlannerState.childrenAges);
  double _maxWalkingKm = TripPlannerState.maxWalkingKm;
  DateTime _startDate = TripPlannerState.startDate;
  String _departureTime = TripPlannerState.departureTime;

  static const List<Map<String, dynamic>> _interestOptions = [
    {'label': 'Family', 'icon': Icons.family_restroom_rounded},
    {'label': 'Kids friendly', 'icon': Icons.child_care_rounded},
    {'label': 'Adventure', 'icon': Icons.hiking_rounded},
    {'label': 'Devotional', 'icon': Icons.temple_hindu_rounded},
    {'label': 'Nature', 'icon': Icons.park_rounded},
    {'label': 'Romantic', 'icon': Icons.favorite_rounded},
    {'label': 'Heritage and culture', 'icon': Icons.account_balance_rounded},
    {'label': 'Food exploration', 'icon': Icons.restaurant_menu_rounded},
    {'label': 'Beach', 'icon': Icons.beach_access_rounded},
    {'label': 'Camping', 'icon': Icons.cabin_rounded},
    {'label': 'Photography', 'icon': Icons.camera_alt_rounded},
    {'label': 'Shopping', 'icon': Icons.shopping_bag_rounded},
    {'label': 'Relaxation', 'icon': Icons.spa_rounded},
    {'label': 'Solo travel', 'icon': Icons.backpack_rounded},
    {'label': 'Wildlife', 'icon': Icons.pets_rounded},
  ];

  @override
  bool get wantKeepAlive => true;

  final List<Map<String, dynamic>> _transportModes = [
    {'label': 'Car', 'icon': Icons.directions_car_rounded},
    {'label': 'Bus', 'icon': Icons.directions_bus_rounded},
    {'label': 'Train', 'icon': Icons.train_rounded},
    {'label': 'Cab', 'icon': Icons.local_taxi_rounded},
    {'label': 'Flight', 'icon': Icons.flight_rounded},
  ];

  @override
  void initState() {
    super.initState();
    _sourceController = TextEditingController(text: TripPlannerState.source);
    _destController =
        TextEditingController(text: TripPlannerState.destination);
    _selectedMode = TripPlannerState.mode;
    _budget = TripPlannerState.budget;
    _selectedDays = TripPlannerState.days;
    _hasDestinationStay = TripPlannerState.hasDestinationStay;
    _destinationStayDays = TripPlannerState.destinationStayDays;
    _scenicStops = TripPlannerState.scenicStops;
    _foodStops = TripPlannerState.foodStops;
    _restAreas = TripPlannerState.restAreas;

    _customDaysController =
        TextEditingController(text: '$_selectedDays');
    _budgetController =
        TextEditingController(text: '${_budget.toInt()}');

    TripPlannerState.changeNotifier.addListener(_onStateChanged);
    _loadStoredPreferences();

    _sourceController.addListener(() {
      TripPlannerState.source = _sourceController.text;
      TripPlannerState.saveToStorage();
    });
    _destController.addListener(() {
      TripPlannerState.destination = _destController.text;
      TripPlannerState.saveToStorage();
    });
  }

  @override
  void dispose() {
    TripPlannerState.changeNotifier.removeListener(_onStateChanged);
    _sourceController.dispose();
    _destController.dispose();
    _customDaysController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (!mounted) return;
    setState(() {
      if (_sourceController.text != TripPlannerState.source) {
        _sourceController.text = TripPlannerState.source;
      }
      if (_destController.text != TripPlannerState.destination) {
        _destController.text = TripPlannerState.destination;
      }
      _selectedMode = TripPlannerState.mode;
      _budget = TripPlannerState.budget;
      _selectedDays = TripPlannerState.days;
      _hasDestinationStay = TripPlannerState.hasDestinationStay;
      _destinationStayDays = TripPlannerState.destinationStayDays;
      _scenicStops = TripPlannerState.scenicStops;
      _foodStops = TripPlannerState.foodStops;
      _restAreas = TripPlannerState.restAreas;

      _customDaysController.text = '$_selectedDays';
      _budgetController.text = '${_budget.toInt()}';
    });
  }

  Future<void> _loadStoredPreferences() async {
    await TripPlannerState.loadFromStorage();
  }

  void _swapLocations() {
    setState(() {
      final temp = _sourceController.text;
      _sourceController.text = _destController.text;
      _destController.text = temp;
      TripPlannerState.source = _sourceController.text;
      TripPlannerState.destination = _destController.text;
      TripPlannerState.saveToStorage();
    });
  }

  void _generatePlan() async {
    if (_sourceController.text.trim().isEmpty ||
        _destController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter both source and destination locations'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final itinerary = await AIPlannerService.generateItinerary(
        source: _sourceController.text.trim(),
        destination: _destController.text.trim(),
        mode: _selectedMode,
        budget: _budget,
        days: _selectedDays,
        destinationStayDays: _hasDestinationStay ? _destinationStayDays : null,
        scenicStops: _scenicStops,
        foodStops: _foodStops,
        restAreas: _restAreas,
        interests: _selectedInterests,
        budgetLevel: _budgetLevel,
        pace: _pace,
        seniorFriendly: _seniorFriendly,
        accessibilityNeeds: _accessibilityNeeds,
        adults: _adults,
        children: _children,
        childrenAges: _childrenAgesCtrl.text.trim(),
        maxWalkingKm: _maxWalkingKm,
        startDate: _startDate,
        departureTime: _departureTime,
      );

      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TripResultScreen(
              source: _sourceController.text.trim(),
              destination: _destController.text.trim(),
              itinerary: itinerary,
            ),
          ),
        );
        // Refresh when returning to HomeScreen (via Back button or Modify Plan)
        if (mounted) {
          _onStateChanged();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.accent],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ── Header ───────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Image.asset(
                          'assets/images/logo.png',
                          width: 32,
                          height: 32,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.travel_explore_rounded,
                                  color: Colors.white, size: 32),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.bolt_rounded,
                                  color: Colors.amber, size: 16),
                              SizedBox(width: 4),
                              Text('AI Planner',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        const Text(
                          'Plan Your Trip',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Smart AI Itinerary',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Trip Planner Form Body ────────────────────────────────────
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.bgLight,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Route Input Card ────────────────────────────────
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
                                    decoration: const BoxDecoration(
                                      color: AppColors.primaryLight,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                        Icons.my_location_rounded,
                                        color: AppColors.primary,
                                        size: 18),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      controller: _sourceController,
                                      decoration: const InputDecoration(
                                        hintText: 'From (e.g. Chennai, Delhi)',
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
                                        margin: const EdgeInsets.symmetric(
                                            vertical: 2),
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
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                          Icons.swap_vert_rounded,
                                          color: AppColors.primary,
                                          size: 18),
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
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFFFEBEE),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                        Icons.location_on_rounded,
                                        color: AppColors.error,
                                        size: 18),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextField(
                                      controller: _destController,
                                      onChanged: (_) => setState(() {}),
                                      decoration: const InputDecoration(
                                        hintText:
                                            'To (e.g. Ooty, Goa, Manali)',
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

                        // ── Optional Destination Stay Card ───────────────────
                        Container(
                          margin: const EdgeInsets.only(top: 14),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _hasDestinationStay
                                  ? AppColors.primary
                                  : AppColors.divider,
                              width: _hasDestinationStay ? 1.5 : 1.0,
                            ),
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
                              InkWell(
                                onTap: () {
                                  setState(() {
                                    _hasDestinationStay = !_hasDestinationStay;
                                    TripPlannerState.hasDestinationStay =
                                        _hasDestinationStay;
                                    TripPlannerState.saveToStorage();
                                  });
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: Checkbox(
                                        value: _hasDestinationStay,
                                        activeColor: AppColors.primary,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        onChanged: (val) {
                                          setState(() {
                                            _hasDestinationStay = val ?? false;
                                            TripPlannerState
                                                    .hasDestinationStay =
                                                _hasDestinationStay;
                                            TripPlannerState.saveToStorage();
                                          });
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _destController.text.trim().isNotEmpty
                                                ? 'Stay & explore inside ${_destController.text.trim()}?'
                                                : 'Stay & explore inside destination?',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          const Text(
                                            'Optional: Dedicate specific days for local sightseeing',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      _hasDestinationStay
                                          ? Icons.keyboard_arrow_up_rounded
                                          : Icons.keyboard_arrow_down_rounded,
                                      color: AppColors.textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                              if (_hasDestinationStay) ...[
                                const SizedBox(height: 12),
                                const Divider(height: 1),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _destController.text.trim().isNotEmpty
                                          ? 'Inside ${_destController.text.trim()} days:'
                                          : 'Inside destination days:',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryLight,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '$_destinationStayDays ${_destinationStayDays == 1 ? 'Day' : 'Days'}',
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                          Icons.remove_circle_outline_rounded,
                                          color: AppColors.primary),
                                      onPressed: _destinationStayDays > 1
                                          ? () {
                                              setState(() {
                                                _destinationStayDays--;
                                                TripPlannerState
                                                        .destinationStayDays =
                                                    _destinationStayDays;
                                                TripPlannerState
                                                    .saveToStorage();
                                              });
                                            }
                                          : null,
                                    ),
                                    Expanded(
                                      child: Slider(
                                        value: _destinationStayDays
                                            .toDouble()
                                            .clamp(1.0, _selectedDays.toDouble()),
                                        min: 1.0,
                                        max: (_selectedDays > 1
                                            ? _selectedDays.toDouble()
                                            : 1.0),
                                        divisions: _selectedDays > 1
                                            ? _selectedDays - 1
                                            : 1,
                                        activeColor: AppColors.primary,
                                        onChanged: (val) {
                                          setState(() {
                                            _destinationStayDays = val.toInt();
                                            TripPlannerState
                                                    .destinationStayDays =
                                                _destinationStayDays;
                                            TripPlannerState.saveToStorage();
                                          });
                                        },
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                          Icons.add_circle_outline_rounded,
                                          color: AppColors.primary),
                                      onPressed:
                                          _destinationStayDays < _selectedDays
                                              ? () {
                                                  setState(() {
                                                    _destinationStayDays++;
                                                    TripPlannerState
                                                            .destinationStayDays =
                                                        _destinationStayDays;
                                                    TripPlannerState
                                                        .saveToStorage();
                                                  });
                                                }
                                              : null,
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    '💡 In your $_selectedDays-day trip: $_destinationStayDays ${_destinationStayDays == 1 ? 'day' : 'days'} inside ${_destController.text.trim().isNotEmpty ? _destController.text.trim() : 'destination'}, and ${_selectedDays - _destinationStayDays > 0 ? _selectedDays - _destinationStayDays : 0} ${_selectedDays - _destinationStayDays == 1 ? 'day' : 'days'} for journey stops.',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.primaryDark,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ── Transport Mode ──────────────────────────────────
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
                          height: 76,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: _transportModes.length,
                            itemBuilder: (_, i) {
                              final mode = _transportModes[i];
                              final isSelected =
                                  _selectedMode == mode['label'];
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedMode = mode['label'];
                                    TripPlannerState.mode = mode['label'];
                                    TripPlannerState.saveToStorage();
                                  });
                                },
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
                                              color: AppColors.primary
                                                  .withOpacity(0.3),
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
                                        size: 24,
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

                        // ── Trip Duration (Days) ────────────────────────────
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Trip Duration',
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
                                '$_selectedDays ${_selectedDays == 1 ? 'Day' : 'Days'}',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [1, 2, 3, 4, 5, 7, 10, 14].map((d) {
                            final isSelected = _selectedDays == d;
                            return ChoiceChip(
                              label: Text('$d ${d == 1 ? 'Day' : 'Days'}'),
                              selected: isSelected,
                              onSelected: (_) {
                                setState(() {
                                  _selectedDays = d;
                                  _customDaysController.text = '$d';
                                  TripPlannerState.days = d;
                                  if (_destinationStayDays > d) {
                                    _destinationStayDays = d > 1 ? d - 1 : 1;
                                    TripPlannerState.destinationStayDays =
                                        _destinationStayDays;
                                  }
                                  TripPlannerState.saveToStorage();
                                });
                              },
                              selectedColor: AppColors.primary,
                              backgroundColor: Colors.white,
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                        // Stepper + Custom Days Input
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_month_rounded,
                                  color: AppColors.primary, size: 20),
                              const SizedBox(width: 10),
                              const Text(
                                'Custom Days:',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Numeric direct input
                              SizedBox(
                                width: 52,
                                height: 36,
                                child: TextField(
                                  controller: _customDaysController,
                                  keyboardType: TextInputType.number,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                        vertical: 8),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: const BorderSide(
                                          color: AppColors.divider),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: const BorderSide(
                                          color: AppColors.primary),
                                    ),
                                  ),
                                  onChanged: (val) {
                                    final parsed = int.tryParse(val.trim());
                                    if (parsed != null && parsed >= 1) {
                                      setState(() {
                                        _selectedDays = parsed;
                                        TripPlannerState.days = parsed;
                                        TripPlannerState.saveToStorage();
                                      });
                                    }
                                  },
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                    Icons.remove_circle_outline_rounded,
                                    color: AppColors.primary),
                                onPressed: _selectedDays > 1
                                    ? () {
                                        setState(() {
                                          _selectedDays--;
                                          _customDaysController.text =
                                              '$_selectedDays';
                                          TripPlannerState.days = _selectedDays;
                                          if (_destinationStayDays >
                                              _selectedDays) {
                                            _destinationStayDays =
                                                _selectedDays > 1
                                                    ? _selectedDays - 1
                                                    : 1;
                                            TripPlannerState
                                                    .destinationStayDays =
                                                _destinationStayDays;
                                          }
                                          TripPlannerState.saveToStorage();
                                        });
                                      }
                                    : null,
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                    Icons.add_circle_outline_rounded,
                                    color: AppColors.primary),
                                onPressed: () {
                                  setState(() {
                                    _selectedDays++;
                                    _customDaysController.text =
                                        '$_selectedDays';
                                    TripPlannerState.days = _selectedDays;
                                    TripPlannerState.saveToStorage();
                                  });
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ── Preferences ─────────────────────────────────────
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
                                onChanged: (v) {
                                  setState(() {
                                    _scenicStops = v;
                                    TripPlannerState.scenicStops = v;
                                    TripPlannerState.saveToStorage();
                                  });
                                },
                              ),
                              const Divider(height: 1, indent: 56),
                              _PrefToggle(
                                icon: Icons.restaurant_rounded,
                                color: AppColors.restaurant,
                                label: 'Add food stops',
                                value: _foodStops,
                                onChanged: (v) {
                                  setState(() {
                                    _foodStops = v;
                                    TripPlannerState.foodStops = v;
                                    TripPlannerState.saveToStorage();
                                  });
                                },
                              ),
                              const Divider(height: 1, indent: 56),
                              _PrefToggle(
                                icon: Icons.local_hotel_rounded,
                                color: AppColors.hotel,
                                label: 'Add rest areas / breaks',
                                value: _restAreas,
                                onChanged: (v) {
                                  setState(() {
                                    _restAreas = v;
                                    TripPlannerState.restAreas = v;
                                    TripPlannerState.saveToStorage();
                                  });
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ── Travel Interests (Multi-Select) ─────────────────
                        const Text(
                          'Travel Interests (Select as many as needed)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _interestOptions.map((opt) {
                            final label = opt['label'] as String;
                            final icon = opt['icon'] as IconData;
                            final selected = _selectedInterests.contains(label);
                            return FilterChip(
                              selected: selected,
                              avatar: Icon(
                                icon,
                                size: 16,
                                color: selected ? Colors.white : AppColors.primary,
                              ),
                              label: Text(
                                label,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: selected ? Colors.white : AppColors.textPrimary,
                                ),
                              ),
                              selectedColor: AppColors.primary,
                              backgroundColor: Colors.white,
                              checkmarkColor: Colors.white,
                              side: BorderSide(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.divider,
                              ),
                              onSelected: (val) {
                                setState(() {
                                  if (val) {
                                    _selectedInterests.add(label);
                                  } else {
                                    _selectedInterests.remove(label);
                                  }
                                  TripPlannerState.interests =
                                      List<String>.from(_selectedInterests);
                                  TripPlannerState.saveToStorage();
                                });
                              },
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 24),

                        // ── Group, Dates, Pace & Accessibility ──────────────
                        const Text(
                          'Trip Style, Group & Schedule',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(14),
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
                              // Start Date & Departure Time
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      icon: const Icon(Icons.calendar_today_rounded, size: 16),
                                      label: Text(
                                        'Start: ${_startDate.day}/${_startDate.month}/${_startDate.year}',
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                      onPressed: () async {
                                        final picked = await showDatePicker(
                                          context: context,
                                          initialDate: _startDate,
                                          firstDate: DateTime.now(),
                                          lastDate: DateTime.now().add(const Duration(days: 365)),
                                        );
                                        if (picked != null && mounted) {
                                          setState(() {
                                            _startDate = picked;
                                            TripPlannerState.startDate = picked;
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      value: _departureTime,
                                      decoration: const InputDecoration(
                                        labelText: 'Departure',
                                        isDense: true,
                                        border: OutlineInputBorder(),
                                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      ),
                                      items: const [
                                        '05:30 AM',
                                        '07:00 AM',
                                        '09:00 AM',
                                        '12:00 PM',
                                        '04:00 PM',
                                        '08:00 PM',
                                      ]
                                          .map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(fontSize: 12.5))))
                                          .toList(),
                                      onChanged: (v) {
                                        if (v != null) {
                                          setState(() {
                                            _departureTime = v;
                                            TripPlannerState.departureTime = v;
                                            TripPlannerState.saveToStorage();
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Budget Level & Travel Pace
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      value: _budgetLevel,
                                      decoration: const InputDecoration(
                                        labelText: 'Budget Level',
                                        isDense: true,
                                        border: OutlineInputBorder(),
                                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      ),
                                      items: const [
                                        DropdownMenuItem(value: 'budget', child: Text('Budget', style: TextStyle(fontSize: 13))),
                                        DropdownMenuItem(value: 'standard', child: Text('Standard', style: TextStyle(fontSize: 13))),
                                        DropdownMenuItem(value: 'luxury', child: Text('Luxury', style: TextStyle(fontSize: 13))),
                                      ],
                                      onChanged: (v) {
                                        if (v != null) {
                                          setState(() {
                                            _budgetLevel = v;
                                            TripPlannerState.budgetLevel = v;
                                            TripPlannerState.saveToStorage();
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      value: _pace,
                                      decoration: const InputDecoration(
                                        labelText: 'Travel Pace',
                                        isDense: true,
                                        border: OutlineInputBorder(),
                                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      ),
                                      items: const [
                                        DropdownMenuItem(value: 'relaxed', child: Text('Relaxed', style: TextStyle(fontSize: 13))),
                                        DropdownMenuItem(value: 'balanced', child: Text('Balanced', style: TextStyle(fontSize: 13))),
                                        DropdownMenuItem(value: 'packed', child: Text('Packed', style: TextStyle(fontSize: 13))),
                                      ],
                                      onChanged: (v) {
                                        if (v != null) {
                                          setState(() {
                                            _pace = v;
                                            TripPlannerState.pace = v;
                                            TripPlannerState.saveToStorage();
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Adults & Children steppers
                              Row(
                                children: [
                                  Expanded(
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text('Adults:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                        Row(
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.remove_circle_outline, size: 20),
                                              onPressed: _adults > 1
                                                  ? () => setState(() {
                                                        _adults--;
                                                        TripPlannerState.adults = _adults;
                                                        TripPlannerState.saveToStorage();
                                                      })
                                                  : null,
                                            ),
                                            Text('$_adults', style: const TextStyle(fontWeight: FontWeight.w700)),
                                            IconButton(
                                              icon: const Icon(Icons.add_circle_outline, size: 20),
                                              onPressed: () => setState(() {
                                                _adults++;
                                                TripPlannerState.adults = _adults;
                                                TripPlannerState.saveToStorage();
                                              }),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text('Children:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                        Row(
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.remove_circle_outline, size: 20),
                                              onPressed: _children > 0
                                                  ? () => setState(() {
                                                        _children--;
                                                        TripPlannerState.children = _children;
                                                        TripPlannerState.saveToStorage();
                                                      })
                                                  : null,
                                            ),
                                            Text('$_children', style: const TextStyle(fontWeight: FontWeight.w700)),
                                            IconButton(
                                              icon: const Icon(Icons.add_circle_outline, size: 20),
                                              onPressed: () => setState(() {
                                                _children++;
                                                TripPlannerState.children = _children;
                                                TripPlannerState.saveToStorage();
                                              }),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),

                              // Conditional Children's Ages input
                              if (_children > 0) ...[
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _childrenAgesCtrl,
                                  decoration: const InputDecoration(
                                    labelText: "Children's ages (e.g. 5, 9)",
                                    isDense: true,
                                    border: OutlineInputBorder(),
                                  ),
                                  onChanged: (v) {
                                    TripPlannerState.childrenAges = v;
                                    TripPlannerState.saveToStorage();
                                  },
                                ),
                              ],

                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Max walking per stop:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                  Text('${_maxWalkingKm.toStringAsFixed(1)} km', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                                ],
                              ),
                              Slider(
                                value: _maxWalkingKm.clamp(0.5, 10.0),
                                min: 0.5,
                                max: 10.0,
                                divisions: 19,
                                activeColor: AppColors.primary,
                                onChanged: (v) {
                                  setState(() {
                                    _maxWalkingKm = v;
                                    TripPlannerState.maxWalkingKm = v;
                                    TripPlannerState.saveToStorage();
                                  });
                                },
                              ),

                              SwitchListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Senior-friendly pace & minimal stairs', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                value: _seniorFriendly,
                                activeColor: AppColors.primary,
                                onChanged: (v) => setState(() {
                                  _seniorFriendly = v;
                                  TripPlannerState.seniorFriendly = v;
                                  TripPlannerState.saveToStorage();
                                }),
                              ),
                              SwitchListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Accessibility priority (wheelchair/ramp info)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                value: _accessibilityNeeds,
                                activeColor: AppColors.primary,
                                onChanged: (v) => setState(() {
                                  _accessibilityNeeds = v;
                                  TripPlannerState.accessibilityNeeds = v;
                                  TripPlannerState.saveToStorage();
                                }),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ── Budget Range (Custom & Slider) ──────────────────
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
                            // Editable budget box
                            Container(
                              width: 120,
                              height: 38,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: AppColors.primary.withOpacity(0.3)),
                              ),
                              child: Row(
                                children: [
                                  const Text(
                                    '₹ ',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Expanded(
                                    child: TextField(
                                      controller: _budgetController,
                                      keyboardType: TextInputType.number,
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        contentPadding: EdgeInsets.zero,
                                        border: InputBorder.none,
                                      ),
                                      onChanged: (val) {
                                        final numVal = double.tryParse(
                                            val.replaceAll(',', '').trim());
                                        if (numVal != null && numVal >= 0) {
                                          setState(() {
                                            _budget = numVal;
                                            TripPlannerState.budget = numVal;
                                            TripPlannerState.saveToStorage();
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                ],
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
                            value: _budget.clamp(500.0, 100000.0),
                            min: 500,
                            max: 100000,
                            divisions: 199,
                            onChanged: (v) {
                              setState(() {
                                _budget = v;
                                _budgetController.text = '${v.toInt()}';
                                TripPlannerState.budget = v;
                                TripPlannerState.saveToStorage();
                              });
                            },
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: const [
                            Text('₹500',
                                style: TextStyle(
                                    color: AppColors.textHint, fontSize: 12)),
                            Text('Custom / ₹1,00,000+',
                                style: TextStyle(
                                    color: AppColors.textHint, fontSize: 12)),
                          ],
                        ),

                        const SizedBox(height: 32),

                        // ── Generate Button ─────────────────────────────────
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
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
                            label: Text(
                              _isLoading
                                  ? 'Crafting Your Itinerary...'
                                  : 'Generate $_selectedDays-Day Trip Plan',
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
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
