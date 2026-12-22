import 'package:flutter/material.dart';
import '../main.dart' show appThemeModeNotifier, saveThemePreference;
import '../utils/app_colors.dart';
import '../services/offline_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _darkMode = false;
  bool _tripReminders = true;
  bool _nearbyAlerts = true;
  String _distanceUnit = 'km';
  String _defaultTransport = 'Car';

  @override
  void initState() {
    super.initState();
    // Sync toggle to current global theme
    _darkMode = appThemeModeNotifier.value == ThemeMode.dark;
  }

  void _applyDarkMode(bool isDark) {
    appThemeModeNotifier.value = isDark ? ThemeMode.dark : ThemeMode.light;
    saveThemePreference(isDark);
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
            const Text('Settings'),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── App Preferences ──────────────────────────────────────────────
            _SectionLabel(label: 'App Preferences'),
            _SettingsCard(
              children: [
                _ToggleTile(
                  icon: Icons.dark_mode_rounded,
                  color: const Color(0xFF5C6BC0),
                  label: 'Dark Mode',
                  value: _darkMode,
                  onChanged: (v) {
                    setState(() => _darkMode = v);
                    _applyDarkMode(v);
                  },
                ),
                const Divider(height: 1, indent: 56),
                _DropdownTile(
                  icon: Icons.straighten_rounded,
                  color: AppColors.success,
                  label: 'Distance Unit',
                  value: _distanceUnit,
                  options: const ['km', 'miles'],
                  onChanged: (v) =>
                      setState(() => _distanceUnit = v ?? _distanceUnit),
                ),
                const Divider(height: 1, indent: 56),
                _DropdownTile(
                  icon: Icons.directions_car_rounded,
                  color: AppColors.primary,
                  label: 'Default Transport',
                  value: _defaultTransport,
                  options: const ['Car', 'Bus', 'Train', 'Cab', 'Flight'],
                  onChanged: (v) => setState(
                      () => _defaultTransport = v ?? _defaultTransport),
                ),
                const Divider(height: 1, indent: 56),
                _DropdownTile(
                  icon: Icons.language_rounded,
                  color: AppColors.accent,
                  label: 'App Language',
                  value: 'English',
                  options: const [
                    'English', 'Hindi', 'Tamil', 'Telugu', 'Kannada'
                  ],
                  onChanged: (_) {},
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ── Notifications ────────────────────────────────────────────────
            _SectionLabel(label: 'Notifications'),
            _SettingsCard(
              children: [
                _ToggleTile(
                  icon: Icons.notifications_rounded,
                  color: const Color(0xFF9C27B0),
                  label: 'Trip Reminders',
                  value: _tripReminders,
                  onChanged: (v) => setState(() => _tripReminders = v),
                ),
                const Divider(height: 1, indent: 56),
                _ToggleTile(
                  icon: Icons.location_on_rounded,
                  color: AppColors.error,
                  label: 'Nearby Alerts',
                  value: _nearbyAlerts,
                  onChanged: (v) => setState(() => _nearbyAlerts = v),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ── Privacy ──────────────────────────────────────────────────────
            _SectionLabel(label: 'Privacy & Data'),
            _SettingsCard(
              children: [
                _ActionTile(
                  icon: Icons.my_location_rounded,
                  color: AppColors.primary,
                  label: 'Location Access',
                  trailing: 'Always',
                  onTap: () {},
                ),
                const Divider(height: 1, indent: 56),
                _ActionTile(
                  icon: Icons.delete_outline_rounded,
                  color: AppColors.warning,
                  label: 'Clear Cache & History',
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Clear Cache & History'),
                        content: const Text(
                            'This will delete your local cached offline itineraries and search data.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () async {
                              Navigator.pop(ctx);
                              await OfflineService.clearCache();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('✅ Local cache cleared successfully'),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              }
                            },
                            child: const Text('Clear',
                                style:
                                    TextStyle(color: AppColors.error)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const Divider(height: 1, indent: 56),
                _ActionTile(
                  icon: Icons.person_remove_rounded,
                  color: AppColors.error,
                  label: 'Delete Account',
                  onTap: () {},
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ── About ────────────────────────────────────────────────────────
            _SectionLabel(label: 'About'),
            _SettingsCard(
              children: [
                _ActionTile(
                  icon: Icons.info_outline_rounded,
                  color: AppColors.textSecondary,
                  label: 'App Version',
                  trailing: '1.0.0',
                  onTap: () {},
                ),
                const Divider(height: 1, indent: 56),
                _ActionTile(
                  icon: Icons.description_outlined,
                  color: AppColors.primary,
                  label: 'Terms of Service',
                  onTap: () {},
                ),
                const Divider(height: 1, indent: 56),
                _ActionTile(
                  icon: Icons.privacy_tip_outlined,
                  color: AppColors.success,
                  label: 'Privacy Policy',
                  onTap: () {},
                ),
                const Divider(height: 1, indent: 56),
                _ActionTile(
                  icon: Icons.star_outline_rounded,
                  color: AppColors.warning,
                  label: 'Rate the App',
                  onTap: () {},
                ),
              ],
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textHint,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;

  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: Column(children: children),
    );
  }
}

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: AppColors.primary,
      ),
    );
  }
}

class _DropdownTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  const _DropdownTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
      trailing: DropdownButton<String>(
        value: value,
        underline: const SizedBox(),
        style: const TextStyle(
          fontSize: 13,
          color: AppColors.textSecondary,
        ),
        items: options
            .map((o) => DropdownMenuItem(value: o, child: Text(o)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String? trailing;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.color,
    required this.label,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing != null)
            Text(
              trailing!,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textHint,
              ),
            ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.textHint, size: 18),
        ],
      ),
    );
  }
}
