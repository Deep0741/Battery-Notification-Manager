import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import '../widgets/battery_status_card.dart';
import '../widgets/mode_selector_card.dart';
import '../widgets/settings_card.dart';
import '../widgets/logs_card.dart';
import '../core/theme.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with WindowListener {
  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowClose() async {
    // Overriding close to minimize to tray instead
    final isMinimizedToTray = await windowManager.isPreventClose();
    if (isMinimizedToTray) {
      await windowManager.hide();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = FluentTheme.accentColorFor(context);

    return Scaffold(
      body: Container(
        color: isDark ? FluentTheme.darkBackground : FluentTheme.lightBackground,
        child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Column(
            children: [
              // Custom Fluent-style Window Header / Title Bar
              DragToMoveArea(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Container(
                    padding: const EdgeInsets.only(left: 16.0),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: isDark ? FluentTheme.darkBorder : FluentTheme.lightBorder,
                          width: 0.5,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.battery_saver_rounded,
                          color: accentColor,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Battery Notification Manager',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                              color: isDark ? FluentTheme.darkTextPrimary : FluentTheme.lightTextPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Fluent-style rectangular window caption buttons
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _WindowCaptionButton(
                              icon: Icons.remove_rounded,
                              tooltip: 'Minimize',
                              onPressed: () => windowManager.minimize(),
                            ),
                            _WindowCaptionButton(
                              icon: Icons.vertical_align_bottom_rounded,
                              tooltip: 'Minimize to Tray',
                              onPressed: () => windowManager.hide(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Scrollable Main Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Battery Status Card
                      const BatteryStatusCard(),
                      const SizedBox(height: 20),

                      // Battery Health Mode Cards
                      const ModeSelectorCard(),
                      const SizedBox(height: 20),

                      // Settings and Logs: Responsive two-column or stacked
                      LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth < 760) {
                            return const Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SettingsCard(),
                                SizedBox(height: 16),
                                LogsCard(),
                              ],
                            );
                          }
                          return const IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: SettingsCard(),
                                ),
                                SizedBox(width: 16),
                                Expanded(
                                  child: LogsCard(),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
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

class _WindowCaptionButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _WindowCaptionButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  State<_WindowCaptionButton> createState() => _WindowCaptionButtonState();
}

class _WindowCaptionButtonState extends State<_WindowCaptionButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hoverBg = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        label: widget.tooltip,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: Material(
            color: _isHovered ? hoverBg : Colors.transparent,
            child: InkWell(
              onTap: widget.onPressed,
              hoverColor: hoverBg,
              child: SizedBox(
                width: 46,
                height: 48,
                child: Icon(
                  widget.icon,
                  size: 16,
                  color: isDark ? FluentTheme.darkTextPrimary : FluentTheme.lightTextPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
