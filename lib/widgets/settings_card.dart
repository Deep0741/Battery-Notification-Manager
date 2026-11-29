import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../services/sound_service.dart';
import '../models/battery_mode.dart';
import '../core/theme.dart';

class SettingsCard extends StatefulWidget {
  const SettingsCard({super.key});

  @override
  State<SettingsCard> createState() => _SettingsCardState();
}

class _SettingsCardState extends State<SettingsCard> {
  final SoundService _soundService = SoundService();
  int? _previewDelay;

  void _playTestSound(BuildContext context, bool highIntensity) {
    if (highIntensity) {
      _soundService.playHighIntensityAlertSound();
    } else {
      _soundService.playWarningSound();
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            highIntensity
                ? 'Playing High-Intensity Alarm...'
                : 'Playing Warning Chime...',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _confirmExit(
    BuildContext context,
    SettingsProvider settingsProvider,
  ) async {
    final warningColor = FluentTheme.warningColorFor(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Exit Application?'),
          content: const Text(
            'Background battery monitoring and disconnect alerts will stop if you exit. Are you sure you want to exit?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: warningColor),
              child: const Text('Exit'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await settingsProvider.exitApplication();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsProvider = context.watch<SettingsProvider>();
    final isPerformance =
        settingsProvider.selectedMode == BatteryHealthMode.performance;
    final accentColor = FluentTheme.accentColorFor(context);
    final warningColor = FluentTheme.warningColorFor(context);
    final disabledColor = Theme.of(context).disabledColor;
    final currentDelay =
        (_previewDelay ?? settingsProvider.warningDelay).clamp(1, 30);

    final testSoundButton = OutlinedButton.icon(
      onPressed: settingsProvider.enableSounds
          ? () => _playTestSound(context, settingsProvider.highIntensityAlert)
          : null,
      icon: const Icon(Icons.play_arrow_rounded, size: 16),
      label: Text(
        settingsProvider.highIntensityAlert
            ? 'Test High-Intensity Alarm'
            : 'Test Warning Chime',
        style: const TextStyle(fontSize: 12),
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size(44, 44),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    );

    final delaySection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Icon(
                    Icons.hourglass_bottom_rounded,
                    size: 20,
                    color: isPerformance ? disabledColor : accentColor,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Custom Warning Delay',
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: isPerformance ? disabledColor : null,
                          ),
                        ),
                        Text(
                          'Time to disconnect charger before repeating alerts',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontSize: 12,
                                    color: isPerformance ? disabledColor : null,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              isPerformance ? 'N/A' : '$currentDelay min',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isPerformance ? disabledColor : accentColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Slider(
          value: currentDelay.toDouble(),
          min: 1,
          max: 30,
          divisions: 29,
          label: '$currentDelay min',
          semanticFormatterCallback: (double val) => '${val.round()} minutes',
          activeColor: isPerformance ? disabledColor : accentColor,
          inactiveColor:
              (isPerformance ? disabledColor : accentColor).withValues(
            alpha: 0.2,
          ),
          onChanged: isPerformance
              ? null
              : (val) => setState(() => _previewDelay = val.round()),
          onChangeEnd: isPerformance
              ? null
              : (val) {
                  final rounded = val.round().clamp(1, 30);
                  setState(() => _previewDelay = null);
                  settingsProvider.setWarningDelay(rounded);
                },
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: FluentTheme.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Application Settings',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),

          // General
          _buildSectionHeader(context, 'General'),
          const SizedBox(height: 6),
          _buildSettingRow(
            context,
            icon: Icons.launch_rounded,
            title: 'Start with Windows',
            subtitle: 'Launch application minimized at system startup',
            value: settingsProvider.startWithWindows,
            onChanged: (val) => settingsProvider.setStartWithWindows(val),
          ),

          const Divider(height: 24),

          // Sound & Alerts
          _buildSectionHeader(context, 'Sound & Alerts'),
          const SizedBox(height: 6),
          _buildSettingRow(
            context,
            icon: Icons.volume_up_rounded,
            title: 'Enable Alert Sounds',
            subtitle: 'Play chimes on notification and warning states',
            value: settingsProvider.enableSounds,
            onChanged: (val) => settingsProvider.setEnableSounds(val),
          ),
          const Divider(height: 16),
          _buildSettingRow(
            context,
            icon: Icons.notification_important_rounded,
            title: 'High-Intensity Alert Sound',
            subtitle: 'Play urgent alarm when unplug threshold is exceeded',
            value: settingsProvider.highIntensityAlert,
            enabled: settingsProvider.enableSounds,
            onChanged: (val) => settingsProvider.setHighIntensityAlert(val),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 32.0, top: 4.0, bottom: 4.0),
            child: settingsProvider.enableSounds
                ? testSoundButton
                : Tooltip(
                    message: 'Enable Alert Sounds to test alert audio',
                    child: testSoundButton,
                  ),
          ),
          const Divider(height: 16),
          _buildSettingRow(
            context,
            icon: Icons.notifications_active_rounded,
            title: 'Enable Toast Notifications',
            subtitle: 'Show Windows native notifications',
            value: settingsProvider.enableNotifications,
            onChanged: (val) => settingsProvider.setEnableNotifications(val),
          ),
          const Divider(height: 16),
          _buildSettingRow(
            context,
            icon: Icons.flash_on_rounded,
            title: 'Flash System Tray Icon',
            subtitle: 'Blink tray icon in red when warning is active',
            value: settingsProvider.flashTrayIcon,
            onChanged: (val) => settingsProvider.setFlashTrayIcon(val),
          ),
          const Divider(height: 16),
          _buildSettingRow(
            context,
            icon: Icons.open_in_new_rounded,
            title: 'Bring Window to Front on Warning',
            subtitle:
                'Automatically restore and focus window when warning triggers',
            value: settingsProvider.bringToFrontOnWarning,
            onChanged: (val) => settingsProvider.setBringToFrontOnWarning(val),
          ),

          const Divider(height: 24),

          // Timing
          _buildSectionHeader(context, 'Timing'),
          const SizedBox(height: 8),
          isPerformance
              ? Tooltip(
                  message: 'Disabled in Performance Mode',
                  child: delaySection,
                )
              : delaySection,

          // Footer
          const Divider(height: 24),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: 44,
            ),
            child: OutlinedButton.icon(
              onPressed: () => _confirmExit(context, settingsProvider),
              icon: const Icon(Icons.power_settings_new_rounded, size: 18),
              label: const Text(
                'Exit Application',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: warningColor,
                side: BorderSide(color: warningColor.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6.0),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: FluentTheme.secondaryTextColor(context),
          ),
    );
  }

  Widget _buildSettingRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool enabled = true,
  }) {
    final accentColor = FluentTheme.accentColorFor(context);
    final disabledColor = Theme.of(context).disabledColor;

    return MergeSemantics(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? () => onChanged(!value) : null,
          borderRadius: BorderRadius.circular(6.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 2.0),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: enabled ? accentColor : disabledColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: enabled ? null : disabledColor,
                        ),
                      ),
                      Text(
                        subtitle,
                        style:
                            Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontSize: 12,
                                  color: enabled ? null : disabledColor,
                                ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: value,
                  onChanged: enabled ? onChanged : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
