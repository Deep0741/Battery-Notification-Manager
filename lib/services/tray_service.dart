import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

class TrayService with TrayListener {
  VoidCallback? _onOpenDashboard;
  VoidCallback? _onEnablePerformanceMode;
  VoidCallback? _onDisablePerformanceMode;
  VoidCallback? _onExitApp;

  bool _isInitialized = false;
  Timer? _flashTimer;
  bool _isFlashOn = false;
  bool _isFlashing = false;

  // Paths to icons
  static const String _normalIconPath = 'assets/app_icon.ico';
  static const String _alertIconPath = 'assets/app_icon_alert.ico';
  
  // Windows-specific resource path fallback
  static const String _winIconPath = 'windows/runner/resources/app_icon.ico';

  Future<void> initTray({
    required VoidCallback onOpenDashboard,
    required VoidCallback onEnablePerformanceMode,
    required VoidCallback onDisablePerformanceMode,
    required VoidCallback onExitApp,
  }) async {
    if (!Platform.isWindows) return;

    _onOpenDashboard = onOpenDashboard;
    _onEnablePerformanceMode = onEnablePerformanceMode;
    _onDisablePerformanceMode = onDisablePerformanceMode;
    _onExitApp = onExitApp;

    try {
      if (!_isInitialized) {
        trayManager.addListener(this);
        _isInitialized = true;
      }
      
      // Set the initial icon using robust path resolution
      await _setIcon(_normalIconPath);

      // Create context menu
      await _updateContextMenu(isPerformanceMode: false);
    } catch (e) {
      debugPrint('Error initializing tray: $e');
    }
  }

  String? resolveNormalIconPath() => resolveIconPath(_normalIconPath);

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
      final resolved = resolveIconPath(path);
      if (resolved != null) {
        await trayManager.setIcon(resolved);
      } else {
        await trayManager.setIcon(path);
      }
    } catch (e) {
      debugPrint('Error setting tray icon: $e');
    }
  }

  Future<void> updateTooltip(int percentage, String modeName, bool isCharging) async {
    if (!Platform.isWindows) return;
    try {
      final status = isCharging ? 'Charging' : 'Discharging';
      final tooltip = 'Battery: $percentage% ($status)\nMode: $modeName';
      await trayManager.setToolTip(tooltip);
    } catch (e) {
      debugPrint('Error setting tray tooltip: $e');
    }
  }

  Future<void> _updateContextMenu({required bool isPerformanceMode}) async {
    try {
      final menu = Menu(
        items: [
          MenuItem(
            key: 'open_dashboard',
            label: 'Open Dashboard',
          ),
          MenuItem.separator(),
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
        ],
      );
      await trayManager.setContextMenu(menu);
    } catch (e) {
      debugPrint('Error updating tray menu: $e');
    }
  }

  void updateMenuState(bool isPerformanceMode) {
    if (!Platform.isWindows) return;
    _updateContextMenu(isPerformanceMode: isPerformanceMode);
  }

  // --- Flashing Tray Icon ---
  void startFlashing() {
    if (!Platform.isWindows || _isFlashing) return;
    _isFlashing = true;
    _isFlashOn = false;

    _flashTimer?.cancel();
    _flashTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) async {
      if (!_isFlashing) {
        timer.cancel();
        return;
      }
      _isFlashOn = !_isFlashOn;
      await _setIcon(_isFlashOn ? _alertIconPath : _normalIconPath);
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
      case 'enable_perf':
        // Toggle performance mode from tray
        final isChecked = menuItem.checked ?? false;
        if (isChecked) {
          _onDisablePerformanceMode?.call();
          _updateContextMenu(isPerformanceMode: false);
        } else {
          _onEnablePerformanceMode?.call();
          _updateContextMenu(isPerformanceMode: true);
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
