import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/battery_provider.dart';
import '../providers/settings_provider.dart';
import '../models/battery_mode.dart';
import '../core/theme.dart';

class BatteryStatusCard extends StatelessWidget {
  const BatteryStatusCard({super.key});

  String _formatDuration(Duration? duration) {
    if (duration == null) return '--:--';
    final totalMinutes = duration.inMinutes.clamp(0, 9999);
    final minutes = totalMinutes.toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).clamp(0, 59).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final batteryProvider = context.watch<BatteryProvider>();
    final settingsProvider = context.watch<SettingsProvider>();

    final isLoading = batteryProvider.isLoading;
    final errorMessage = batteryProvider.errorMessage;
    final percentage = batteryProvider.batteryLevel;
    final isCharging = batteryProvider.isCharging;
    final lastUpdated = batteryProvider.lastUpdated;
    final mode = settingsProvider.selectedMode;
    final isWarningActive = batteryProvider.isWarningActive;
    final isSnoozed = batteryProvider.isSnoozed;
    final snoozeUntil = batteryProvider.snoozeUntil;
    final timeRemaining = batteryProvider.timeRemaining;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = FluentTheme.accentColorFor(context);
    final successColor = FluentTheme.successColorFor(context);
    final warningColor = FluentTheme.warningColorFor(context);
    final secondaryTextColor = FluentTheme.secondaryTextColor(context);
    final boltColor = isDark ? Colors.amber : Colors.amber.shade800;

    // Choose battery color based on level
    final Color batteryColor;
    if (isLoading) {
      batteryColor = secondaryTextColor;
    } else if (percentage > 80) {
      batteryColor = successColor;
    } else if (percentage > 25) {
      batteryColor = accentColor;
    } else {
      batteryColor = warningColor;
    }

    final semanticsLabel = isLoading
        ? 'Battery level loading'
        : 'Battery level $percentage percent${isCharging ? ', charging' : ', discharging'}';

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: FluentTheme.cardDecoration(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Circular Progress Indicator
          Semantics(
            label: semanticsLabel,
            child: ExcludeSemantics(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 110,
                    height: 110,
                    child: CircularProgressIndicator(
                      value: isLoading ? null : percentage / 100,
                      strokeWidth: 8,
                      backgroundColor: isDark ? FluentTheme.darkBorder : FluentTheme.lightBorder,
                      valueColor: AlwaysStoppedAnimation<Color>(batteryColor),
                    ),
                  ),
                  // Inner Details
                  SizedBox(
                    width: 82,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isLoading ? '--' : '$percentage',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (!isLoading)
                                Text(
                                  '%',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (!isLoading && isCharging)
                          Icon(
                            Icons.flash_on,
                            color: boltColor,
                            size: 20,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 24),
          // Battery status details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        isLoading
                            ? 'Checking battery status...'
                            : (isCharging ? 'Charging (AC Power)' : 'Discharging'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 18,
                          color: !isLoading && isCharging ? accentColor : null,
                        ),
                      ),
                    ),
                    if (!isLoading && isCharging) ...[
                      const SizedBox(width: 8),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: successColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Active Mode: ${mode.name}',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    _TargetChip(
                      text: mode == BatteryHealthMode.performance
                          ? 'Alerts paused in Performance Mode'
                          : 'Alert at ${mode.thresholdPercentage}% • ${settingsProvider.warningDelay}m delay',
                      color: mode == BatteryHealthMode.performance
                          ? secondaryTextColor
                          : accentColor,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        lastUpdated != null
                            ? 'Last Updated: ${_formatTime(lastUpdated)}'
                            : 'Last Updated: --:--:--',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: secondaryTextColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      tooltip: 'Refresh battery status',
                      onPressed: () => batteryProvider.refreshStatus(),
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: 8),
                  _StatusBanner(
                    icon: Icons.error_outline_rounded,
                    color: warningColor,
                    text: errorMessage,
                  ),
                ],
                if (!isLoading && isSnoozed && snoozeUntil != null) ...[
                  const SizedBox(height: 8),
                  _StatusBanner(
                    icon: Icons.snooze_rounded,
                    color: accentColor,
                    text: 'Alerts snoozed until ${_formatTime(snoozeUntil)}',
                  ),
                ] else if (!isLoading &&
                    mode != BatteryHealthMode.performance &&
                    isCharging &&
                    percentage >= mode.thresholdPercentage) ...[
                  const SizedBox(height: 8),
                  _StatusBanner(
                    icon: isWarningActive ? Icons.warning_amber_rounded : Icons.timer_outlined,
                    color: isWarningActive ? warningColor : accentColor,
                    text: isWarningActive
                        ? 'Disconnect charger warning active!'
                        : 'Warning countdown: ${_formatDuration(timeRemaining)}',
                    trailing: isWarningActive
                        ? Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => batteryProvider.snoozeWarning(),
                                icon: const Icon(Icons.snooze_rounded, size: 15),
                                label: const Text('Snooze 10m', style: TextStyle(fontSize: 12)),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: accentColor,
                                  side: BorderSide(color: accentColor.withValues(alpha: 0.5)),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  minimumSize: const Size(0, 36),
                                  tapTargetSize: MaterialTapTargetSize.padded,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => batteryProvider.dismissWarning(),
                                icon: const Icon(Icons.close_rounded, size: 15),
                                label: const Text('Dismiss', style: TextStyle(fontSize: 12)),
                                style: TextButton.styleFrom(
                                  foregroundColor: warningColor,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  minimumSize: const Size(0, 36),
                                  tapTargetSize: MaterialTapTargetSize.padded,
                                ),
                              ),
                            ],
                          )
                        : null,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    final second = time.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }
}

class _TargetChip extends StatelessWidget {
  final String text;
  final Color color;

  const _TargetChip({
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final Widget? trailing;

  const _StatusBanner({
    required this.icon,
    required this.color,
    required this.text,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color, width: 1.0),
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          if (trailing != null) ...[
            const SizedBox(height: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}
