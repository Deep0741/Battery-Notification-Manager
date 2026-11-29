import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/battery_mode.dart';
import '../providers/settings_provider.dart';
import '../core/theme.dart';

class ModeSelectorCard extends StatelessWidget {
  const ModeSelectorCard({super.key});

  @override
  Widget build(BuildContext context) {
    final settingsProvider = context.watch<SettingsProvider>();
    final currentMode = settingsProvider.selectedMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
          child: Text(
            'Battery Mode Selector',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 680;
            final cards = BatteryHealthMode.values.map((mode) {
              return _buildModeCard(
                context,
                mode: mode,
                isSelected: mode == currentMode,
                onTap: () => settingsProvider.setSelectedMode(mode),
              );
            }).toList();

            if (isNarrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    cards[i],
                  ],
                ],
              );
            }

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: cards[i]),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildModeCard(
    BuildContext context, {
    required BatteryHealthMode mode,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final accentColor = FluentTheme.accentColorFor(context);
    final successColor = FluentTheme.successColorFor(context);
    final warningColor = FluentTheme.warningColorFor(context);

    final IconData modeIcon;
    final Color iconColor;
    final String thresholdBadge;
    switch (mode) {
      case BatteryHealthMode.batteryHealth:
        modeIcon = Icons.favorite_border_rounded;
        iconColor = successColor;
        thresholdBadge = '80%';
        break;
      case BatteryHealthMode.balanced:
        modeIcon = Icons.balance_rounded;
        iconColor = accentColor;
        thresholdBadge = '90%';
        break;
      case BatteryHealthMode.performance:
        modeIcon = Icons.speed_rounded;
        iconColor = warningColor;
        thresholdBadge = 'No limit';
        break;
    }

    return Tooltip(
      message: 'Select ${mode.name} ($thresholdBadge)',
      child: Semantics(
        button: true,
        selected: isSelected,
        label: '${mode.name}, threshold $thresholdBadge. ${mode.description}',
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(8.0),
            child: Ink(
              decoration: FluentTheme.fluentCardDecoration(
                context,
                isSelected: isSelected,
              ),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(8.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 145),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 16.0,
                      horizontal: 12.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  modeIcon,
                                  color: iconColor,
                                  size: 24,
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: iconColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    thresholdBadge,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: iconColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (isSelected)
                              Icon(
                                Icons.check_circle,
                                color: accentColor,
                                size: 18,
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          mode.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          mode.description,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
