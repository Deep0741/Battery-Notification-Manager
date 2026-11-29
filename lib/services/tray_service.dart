import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

class TrayService with TrayListener {
  VoidCallback? _onOpenDashboard;
  VoidCallback? _onEnablePerformanceMode;
  VoidCallback? _onDisablePerformanceMode;
  VoidCallback? _onSnoozeWarning;
  VoidCallback? _onDismissWarning;
  VoidCallback? _onExitApp;

  bool _isInitialized = false;
  Timer? _flashTimer;
  bool _isFlashOn = false;
  bool _isFlashing = false;
  bool _isPerformanceMode = false;
  bool _showAlertActions = false;
  bool _isSnoozed = false;

  // Paths to icons
  static const String _normalIconPath = 'assets/app_icon.ico';
  static const String _alertIconPath = 'assets/app_icon_alert.ico';
  String? _cachedNormalIconPath;
  String? _cachedAlertIconPath;
  
  // Windows-specific resource path fallback
  static const String _winIconPath = 'windows/runner/resources/app_icon.ico';

  Future<void> initTray({
    required VoidCallback onOpenDashboard,
    required VoidCallback onEnablePerformanceMode,
    required VoidCallback onDisablePerformanceMode,
    VoidCallback? onSnoozeWarning,
    VoidCallback? onDismissWarning,
    required VoidCallback onExitApp,
  }) async {
    if (!Platform.isWindows) return;

    _onOpenDashboard = onOpenDashboard;
    _onEnablePerformanceMode = onEnablePerformanceMode;
    _onDisablePerformanceMode = onDisablePerformanceMode;
    _onSnoozeWarning = onSnoozeWarning;
    _onDismissWarning = onDismissWarning;
    _onExitApp = onExitApp;

    try {
      if (!_isInitialized) {
        trayManager.addListener(this);
        _isInitialized = true;
      }

      // Pre-resolve and cache icon paths once to avoid disk I/O in timers
      _cachedNormalIconPath ??= resolveIconPath(_normalIconPath);
      _cachedAlertIconPath ??= resolveIconPath(_alertIconPath);
      
      // Set the initial icon using cached path
      await _setIcon(_normalIconPath);

      // Create context menu
      await _updateContextMenu(
        isPerformanceMode: _isPerformanceMode,
        showAlertActions: _showAlertActions,
        isSnoozed: _isSnoozed,
      );
    } catch (e) {
      debugPrint('Error initializing tray: $e');
    }
  }

  String? resolveNormalIconPath() =>
      _cachedNormalIconPath ??= resolveIconPath(_normalIconPath);

  String? _getCachedOrResolveIconPath(String path) {
    if (path == _normalIconPath) {
      return _cachedNormalIconPath ??= resolveIconPath(_normalIconPath);
    }
    if (path == _alertIconPath) {
      return _cachedAlertIconPath ??= resolveIconPath(_alertIconPath);
    }
    return resolveIconPath(path);
  }

  String? resolveIconPath(String path) {
    try {
      // 1. Direct file
      final f = File(path);
      if (f.existsSync()) return f.absolute.path;

      // 2. Relative to executable parent (Release bundle)
      final exeDir = File(Platform.resolvedExecutable).parent.path;
      final candidates = [
        '$exeDir\\$path',
        '$exeDir\\data\\flutter_assets\\$path',
        '$exeDir\\resources\\$path',
        '$exeDir\\app_icon.ico',
        '$exeDir\\data\\flutter_assets\\assets\\app_icon.ico',
      ];
      for (final c in candidates) {
        if (File(c).existsSync()) return c;
      }

      // 3. Current working directory fallback
      final cwdPath = '${Directory.current.path}\\$path';
      if (File(cwdPath).existsSync()) return cwdPath;

      // 4. Windows runner resources fallback
      if (File(_winIconPath).existsSync()) return File(_winIconPath).absolute.path;
    } catch (_) {}
    return null;
  }

  Future<void> _setIcon(String path) async {
    try {
      final resolved = _getCachedOrResolveIconPath(path);
      await _setResolvedIcon(resolved ?? path);
    } catch (e) {
      debugPrint('Error setting tray icon: $e');
    }
  }

  Future<void> _setResolvedIcon(String resolvedPath) async {
    try {
      await trayManager.setIcon(resolvedPath);
    } catch (e) {
      debugPrint('Error setting tray icon: $e');
    }
  }

  Future<void> updateTooltip(
    int percentage,
    String modeName,
    bool isCharging, {
    String? statusNote,
  }) async {
    if (!Platform.isWindows) return;
    try {
      final status = isCharging ? 'Charging' : 'Discharging';
      final buffer = StringBuffer('Battery: $percentage% ($status)\nMode: $modeName');
      if (statusNote != null && statusNote.isNotEmpty) {
        buffer.write('\n$statusNote');
      }
      await trayManager.setToolTip(buffer.toString());
    } catch (e) {
      debugPrint('Error setting tray tooltip: $e');
    }
  }

  Future<void> _updateContextMenu({
    required bool isPerformanceMode,
    bool showAlertActions = false,
    bool isSnoozed = false,
  }) async {
    try {
      final items = <MenuItem>[
        MenuItem(
          key: 'open_dashboard',
          label: 'Open Dashboard',
        ),
        MenuItem.separator(),
        if (showAlertActions) ...[
          MenuItem(
            key: 'snooze_warning',
            label: isSnoozed ? 'Alerts Snoozed (10m)' : 'Snooze Alerts (10m)',
            disabled: isSnoozed,
          ),
          MenuItem(
            key: 'dismiss_warning',
            label: 'Dismiss Warning',
          ),
          MenuItem.separator(),
        ],
        MenuItem.checkbox(
          key: 'enable_perf',
          label: 'Performance Mode Active',
          checked: isPerformanceMode,
        ),
        MenuItem.separator(),
        MenuItem(
          key: 'exit_app',
          label: 'Exit',
        ),
      ];
      final menu = Menu(items: items);
      await trayManager.setContextMenu(menu);
    } catch (e) {
      debugPrint('Error updating tray menu: $e');
    }
  }

  void updateMenuState(
    bool isPerformanceMode, {
    bool showAlertActions = false,
    bool isSnoozed = false,
  }) {
    if (!Platform.isWindows) return;
    _isPerformanceMode = isPerformanceMode;
    _showAlertActions = showAlertActions;
    _isSnoozed = isSnoozed;
    _updateContextMenu(
      isPerformanceMode: isPerformanceMode,
      showAlertActions: showAlertActions,
      isSnoozed: isSnoozed,
    );
  }

  // --- Flashing Tray Icon ---
  void startFlashing() {
    if (!Platform.isWindows || _isFlashing) return;
    _isFlashing = true;
    _isFlashOn = false;

    // Resolve once before starting the periodic timer so the 500ms tick does zero disk I/O.
    final normalPath = _cachedNormalIconPath ??=
        resolveIconPath(_normalIconPath) ?? _normalIconPath;
    final alertPath = _cachedAlertIconPath ??=
        resolveIconPath(_alertIconPath) ?? normalPath;

    _flashTimer?.cancel();
    _flashTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) async {
      if (!_isFlashing) {
        timer.cancel();
        return;
      }
      _isFlashOn = !_isFlashOn;
      await _setResolvedIcon(_isFlashOn ? alertPath : normalPath);
    });
  }

  void stopFlashing() {
    if (!Platform.isWindows || !_isFlashing) return;
    _isFlashing = false;
    _isFlashOn = false;
    _flashTimer?.cancel();
    _flashTimer = null;
    _setIcon(_normalIconPath);
  }

  // --- TrayListener Event Handlers ---
  @override
  void onTrayIconMouseDown() {
    // Left-click restores the window
    _restoreWindow();
  }

  @override
  void onTrayIconRightMouseDown() {
    // trayManager displays the context menu automatically on Windows
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'open_dashboard':
        _restoreWindow();
        _onOpenDashboard?.call();
        break;
      case 'snooze_warning':
        _onSnoozeWarning?.call();
        break;
      case 'dismiss_warning':
        _onDismissWarning?.call();
        break;
      case 'enable_perf':
        // Toggle performance mode from tray
        final isChecked = menuItem.checked ?? false;
        _isPerformanceMode = !isChecked;
        if (isChecked) {
          _onDisablePerformanceMode?.call();
          _updateContextMenu(
            isPerformanceMode: false,
            showAlertActions: _showAlertActions,
            isSnoozed: _isSnoozed,
          );
        } else {
          _onEnablePerformanceMode?.call();
          _updateContextMenu(
            isPerformanceMode: true,
            showAlertActions: _showAlertActions,
            isSnoozed: _isSnoozed,
          );
        }
        break;
      case 'exit_app':
        _onExitApp?.call();
        break;
    }
  }

  void _restoreWindow() async {
    try {
      if (await windowManager.isMinimized()) {
        await windowManager.restore();
      }
      await windowManager.show();
      await windowManager.focus();
    } catch (e) {
      debugPrint('Error restoring window: $e');
    }
  }

  void destroy() {
    if (!Platform.isWindows) return;
    stopFlashing();
    trayManager.removeListener(this);
  }
}
