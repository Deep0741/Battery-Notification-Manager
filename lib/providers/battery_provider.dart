import 'dart:async';
import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import '../models/battery_mode.dart';
import '../services/battery_service.dart';
import '../services/notification_service.dart';
import '../services/sound_service.dart';
import '../services/tray_service.dart';
import 'settings_provider.dart';
import 'log_provider.dart';

class BatteryProvider with ChangeNotifier {
  final BatteryService _batteryService;
  final NotificationService _notificationService;
  final SoundService _soundService;
  final TrayService _trayService;
  final SettingsProvider _settingsProvider;
  final LogProvider _logProvider;

  // State Variables
  int _batteryLevel = 100;
  bool _isCharging = false;
  DateTime? _lastUpdated;
  String? _errorMessage;

  bool _hasNotifiedThreshold = false;
  bool _isWarningActive = false;
  DateTime? _warningStartTime;
  Duration? _timeRemaining;
  DateTime? _snoozeUntil;

  Timer? _checkTimer;
  Timer? _uiTickTimer;
  Timer? _repeatWarningTimer;
  StreamSubscription<BatteryState>? _batterySubscription;

  // Track previous states to avoid spamming logs
  bool? _prevChargingState;
  int? _prevBatteryLevel;

  BatteryProvider(
    this._batteryService,
    this._notificationService,
    this._soundService,
    this._trayService,
    this._settingsProvider,
    this._logProvider,
  ) {
    _init();
  }

  // Getters
  int get batteryLevel => _batteryLevel;
  bool get isCharging => _isCharging;
  DateTime? get lastUpdated => _lastUpdated;
  bool get isLoading => _lastUpdated == null;
  String? get errorMessage => _errorMessage;
  bool get isWarningActive => _isWarningActive;
  DateTime? get warningStartTime => _warningStartTime;
  Duration? get timeRemaining => _timeRemaining;
  DateTime? get snoozeUntil => _snoozeUntil;
  bool get isSnoozed => _snoozeUntil != null && DateTime.now().isBefore(_snoozeUntil!);

  Future<void> refreshStatus() => checkBatteryStatus();

  void snoozeWarning({Duration duration = const Duration(minutes: 10)}) {
    _snoozeUntil = DateTime.now().add(duration);
    _isWarningActive = false;
    _warningStartTime = null;
    _timeRemaining = null;
    _uiTickTimer?.cancel();
    _uiTickTimer = null;
    _repeatWarningTimer?.cancel();
    _repeatWarningTimer = null;
    _trayService.stopFlashing();

    _logProvider.addLog(
      'Alerts snoozed for ${duration.inMinutes} minutes.',
      'info',
    );
    _syncTrayStatus();
    notifyListeners();
  }

  void dismissWarning() {
    _isWarningActive = false;
    _warningStartTime = null;
    _timeRemaining = null;
    _snoozeUntil = null;
    _hasNotifiedThreshold = true;
    _uiTickTimer?.cancel();
    _uiTickTimer = null;
    _repeatWarningTimer?.cancel();
    _repeatWarningTimer = null;
    _trayService.stopFlashing();

    _logProvider.addLog('Warning dismissed.', 'info');
    _syncTrayStatus();
    notifyListeners();
  }

  // Initialize service
  Future<void> _init() async {
    // Initial check
    await checkBatteryStatus();

    // Listen to charger state changes via stream (immediate response)
    _batterySubscription = _batteryService.onBatteryStateChanged.listen(
      (state) {
        checkBatteryStatus();
      },
      onError: (err) {
        _logProvider.addLog('Battery state stream error: $err', 'warning');
      },
      cancelOnError: false,
    );

    // Check battery every 30 seconds (periodic poll fallback)
    _checkTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      checkBatteryStatus();
    });

    // Watch for mode/settings changes
    _settingsProvider.addListener(_onSettingsChanged);
  }

  void _onSettingsChanged() {
    if (_warningStartTime != null && !_isWarningActive) {
      final delay = Duration(minutes: _settingsProvider.warningDelay);
      final elapsed = DateTime.now().difference(_warningStartTime!);
      final remaining = delay - elapsed;
      _timeRemaining = remaining.isNegative ? Duration.zero : remaining;
      
      if (_timeRemaining == Duration.zero && !isSnoozed) {
        _uiTickTimer?.cancel();
        _uiTickTimer = null;
        _triggerWarningAlert();
      }
    }
    // Re-check status if mode or settings change
    checkBatteryStatus();
  }

  /// Polls the battery and drives the warning logic.
  Future<void> checkBatteryStatus() async {
    try {
      final level = await _batteryService.getBatteryLevel();
      final charging = await _batteryService.getChargingStatus();

      _batteryLevel = level;
      _isCharging = charging;
      _lastUpdated = DateTime.now();
      _errorMessage = null;

      if (_snoozeUntil != null && !isSnoozed) {
        _snoozeUntil = null;
      }

      final activeMode = _settingsProvider.selectedMode;

      // 1. Update Tooltip & Menu State in System Tray
      _syncTrayStatus();

      // 2. Log changes in battery level or charging status
      if (_prevChargingState != _isCharging) {
        final msg = _isCharging ? 'Charger connected.' : 'Charger disconnected.';
        _logProvider.addLog(msg, 'info');
        _prevChargingState = _isCharging;
      }
      if (_prevBatteryLevel != _batteryLevel) {
        if (_batteryLevel % 5 == 0 || _batteryLevel == activeMode.thresholdPercentage || _batteryLevel == 100) {
          _logProvider.addLog('Battery percentage: $_batteryLevel%', 'info');
        }
        _prevBatteryLevel = _batteryLevel;
      }

      // 3. Performance Mode Bypass
      if (activeMode == BatteryHealthMode.performance) {
        _resetAlerts(silent: true);
        _syncTrayStatus();
        notifyListeners();
        return;
      }

      final threshold = activeMode.thresholdPercentage;

      // 4. Charger is Disconnected - Reset Alerts
      if (!_isCharging) {
        _resetAlerts();
        _syncTrayStatus();
        notifyListeners();
        return;
      }

      // 5. Charger is Connected and Charging
      if (_batteryLevel >= threshold) {
        if (isSnoozed) {
          _syncTrayStatus();
          notifyListeners();
          return;
        }

        // Step A: Trigger First-Time Alert
        if (!_hasNotifiedThreshold) {
          _hasNotifiedThreshold = true;
          _logProvider.addLog('Battery reached threshold level ($threshold% in ${activeMode.name}).', 'success');

          if (_settingsProvider.enableNotifications) {
            _notificationService.showNotification(
              title: 'Battery Charged — $_batteryLevel%',
              body: 'Battery reached $_batteryLevel% (${activeMode.name}). Unplug charger — warning in ${_settingsProvider.warningDelay}m.',
              silent: _settingsProvider.enableSounds,
              onTap: _restoreAppWindow,
              actions: const ['Snooze 10m', 'Dismiss'],
              onAction: (action) {
                if (action == 'Snooze 10m') {
                  snoozeWarning();
                } else if (action == 'Dismiss') {
                  dismissWarning();
                }
              },
            );
          }
          if (_settingsProvider.enableSounds) {
            _soundService.playNotificationSound();
          }

          // Start Countdown Warning Timer
          _startWarningCountdown(_settingsProvider.warningDelay);
        }
      } else {
        // Charging but has dropped below the threshold percentage (e.g. heavy use)
        _resetAlerts(silent: true);
        _syncTrayStatus();
      }

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Unable to read battery status: $e';
      _logProvider.addLog('Error checking battery status: $e', 'warning');
      notifyListeners();
    }
  }

  void _startWarningCountdown(int initialDelayMinutes) {
    _warningStartTime = DateTime.now();
    _timeRemaining = Duration(minutes: initialDelayMinutes);

    // Cancel existing UI ticker
    _uiTickTimer?.cancel();

    // Start 1-second ticker for UI countdown display
    _uiTickTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_warningStartTime == null) {
        timer.cancel();
        return;
      }

      final delay = Duration(minutes: _settingsProvider.warningDelay);
      final elapsed = DateTime.now().difference(_warningStartTime!);
      final remaining = delay - elapsed;

      if (remaining.isNegative || remaining.inSeconds <= 0) {
        _timeRemaining = Duration.zero;
        timer.cancel();
        _triggerWarningAlert();
      } else {
        _timeRemaining = remaining;
      }
      notifyListeners();
    });

    _logProvider.addLog('Warning countdown started: $initialDelayMinutes minutes until alert.', 'info');
    _syncTrayStatus();
  }

  void _triggerWarningAlert() {
    if (_isWarningActive || isSnoozed) return;
    _isWarningActive = true;
    _timeRemaining = Duration.zero;

    _logProvider.addLog('Warning triggered! Charger remains connected after full charge.', 'warning');
    _syncTrayStatus();

    _fireWarningEffects();

    // Start Repeating Warnings every 15 seconds
    _repeatWarningTimer?.cancel();
    _repeatWarningTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      if (!_isCharging ||
          _settingsProvider.selectedMode == BatteryHealthMode.performance ||
          isSnoozed ||
          !_isWarningActive) {
        timer.cancel();
        return;
      }
      _logProvider.addLog('Warning repeated: disconnect the charger.', 'warning');
      _fireWarningEffects();
    });
  }

  void _fireWarningEffects() {
    if (isSnoozed) return;

    if (_settingsProvider.enableNotifications) {
      final activeMode = _settingsProvider.selectedMode;
      final delayMinutes = _settingsProvider.warningDelay;
      _notificationService.showNotification(
        title: 'Charging Warning — $_batteryLevel%',
        body: 'Battery at $_batteryLevel% (${activeMode.name}) after ${delayMinutes}m delay. Disconnect the charger to preserve battery health.',
        silent: _settingsProvider.enableSounds,
        onTap: _restoreAppWindow,
        actions: const ['Snooze 10m', 'Dismiss'],
        onAction: (action) {
          if (action == 'Snooze 10m') {
            snoozeWarning();
          } else if (action == 'Dismiss') {
            dismissWarning();
          }
        },
      );
    }

    if (_settingsProvider.enableSounds) {
      if (_settingsProvider.highIntensityAlert) {
        _soundService.playHighIntensityAlertSound();
      } else {
        _soundService.playWarningSound();
      }
    }

    if (_settingsProvider.flashTrayIcon) {
      _trayService.startFlashing();
    }

    if (_settingsProvider.bringToFrontOnWarning) {
      _restoreAppWindow();
    }
  }

  void _restoreAppWindow() async {
    try {
      if (await windowManager.isMinimized()) {
        await windowManager.restore();
      }
      await windowManager.show();
      await windowManager.focus();
    } catch (_) {}
  }

  void _resetAlerts({bool silent = false}) {
    // Log resetting of alerts
    if (!silent && (_isWarningActive || _warningStartTime != null)) {
      _logProvider.addLog('Resetting alarm state.', 'info');
    }

    _hasNotifiedThreshold = false;
    _isWarningActive = false;
    _warningStartTime = null;
    _timeRemaining = null;
    _snoozeUntil = null;

    _uiTickTimer?.cancel();
    _uiTickTimer = null;

    _repeatWarningTimer?.cancel();
    _repeatWarningTimer = null;

    _trayService.stopFlashing();
  }

  void _syncTrayStatus() {
    final activeMode = _settingsProvider.selectedMode;
    String? statusNote;
    if (isSnoozed) {
      final mins = _snoozeUntil!.difference(DateTime.now()).inMinutes + 1;
      statusNote = 'Alerts snoozed (${mins}m remaining)';
    } else if (_isWarningActive) {
      statusNote = 'Warning active: disconnect charger';
    } else if (_timeRemaining != null && _timeRemaining! > Duration.zero) {
      final m = _timeRemaining!.inMinutes;
      final s = (_timeRemaining!.inSeconds % 60).toString().padLeft(2, '0');
      statusNote = 'Warning in ${m}m ${s}s';
    }

    _trayService.updateTooltip(
      _batteryLevel,
      activeMode.name,
      _isCharging,
      statusNote: statusNote,
    );
    _trayService.updateMenuState(
      activeMode == BatteryHealthMode.performance,
      showAlertActions: _isWarningActive || _warningStartTime != null || isSnoozed,
      isSnoozed: isSnoozed,
    );
  }

  @override
  void dispose() {
    _batterySubscription?.cancel();
    _checkTimer?.cancel();
    _uiTickTimer?.cancel();
    _repeatWarningTimer?.cancel();
    _settingsProvider.removeListener(_onSettingsChanged);
    super.dispose();
  }
}

// Extension to bridge helper for charging status check
extension on BatteryService {
  Future<bool> getChargingStatus() async {
    return await isCharging();
  }
}
