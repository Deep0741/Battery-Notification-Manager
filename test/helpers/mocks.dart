import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:battery_notification_manager/models/battery_mode.dart';
import 'package:battery_notification_manager/models/log_entry.dart';
import 'package:battery_notification_manager/services/battery_service.dart';
import 'package:battery_notification_manager/services/notification_service.dart';
import 'package:battery_notification_manager/services/sound_service.dart';
import 'package:battery_notification_manager/services/startup_service.dart';
import 'package:battery_notification_manager/services/storage_service.dart';
import 'package:battery_notification_manager/services/tray_service.dart';

class FakeBatteryService implements BatteryService {
  int level = 100;
  bool charging = false;
  final StreamController<BatteryState> _controller = StreamController<BatteryState>.broadcast();

  @override
  Future<int> getBatteryLevel() async => level;

  @override
  Future<bool> isCharging() async => charging;

  @override
  Stream<BatteryState> get onBatteryStateChanged => _controller.stream;

  void emitState(BatteryState state) {
    _controller.add(state);
  }

  void dispose() {
    _controller.close();
  }
}

class FakeNotificationService implements NotificationService {
  final List<Map<String, dynamic>> notifications = [];

  @override
  Future<void> init() async {}

  @override
  Future<void> showNotification({
    required String title,
    required String body,
    VoidCallback? onTap,
    bool silent = false,
    List<String>? actions,
    void Function(String action)? onAction,
  }) async {
    notifications.add({
      'title': title,
      'body': body,
      'onTap': onTap,
      'silent': silent,
      'actions': actions,
      'onAction': onAction,
    });
  }
}

class FakeSoundService implements SoundService {
  int notificationSoundCount = 0;
  int warningSoundCount = 0;
  int highIntensityAlertCount = 0;
  final List<String> playedAliases = [];

  @override
  void playNotificationSound() {
    notificationSoundCount++;
  }

  @override
  void playWarningSound() {
    warningSoundCount++;
  }

  @override
  void playHighIntensityAlertSound() {
    highIntensityAlertCount++;
  }

  @override
  void playSystemSound(String soundAlias) {
    playedAliases.add(soundAlias);
  }
}

class FakeStartupService implements StartupService {
  bool launchAtStartupEnabled = false;

  @override
  Future<void> init() async {}

  @override
  Future<bool> isEnabled() async => launchAtStartupEnabled;

  @override
  Future<void> setLaunchAtStartup(bool enable) async {
    launchAtStartupEnabled = enable;
  }
}

class FakeTrayService implements TrayService {
  bool isFlashing = false;
  int? lastReportedLevel;
  String? lastReportedModeName;
  bool? lastReportedCharging;
  bool isPerformanceMenuChecked = false;
  bool showAlertActionsMenu = false;
  bool isSnoozedMenu = false;
  String? lastStatusNote;
  bool isDestroyed = false;

  @override
  String? resolveNormalIconPath() => 'assets/app_icon.ico';

  @override
  String? resolveIconPath(String path) => path;

  @override
  Future<void> initTray({
    required VoidCallback onOpenDashboard,
    required VoidCallback onEnablePerformanceMode,
    required VoidCallback onDisablePerformanceMode,
    required VoidCallback onExitApp,
    VoidCallback? onSnoozeWarning,
    VoidCallback? onDismissWarning,
  }) async {}

  @override
  Future<void> updateTooltip(
    int percentage,
    String modeName,
    bool isCharging, {
    String? statusNote,
  }) async {
    lastReportedLevel = percentage;
    lastReportedModeName = modeName;
    lastReportedCharging = isCharging;
    lastStatusNote = statusNote;
  }

  @override
  void updateMenuState(
    bool isPerformanceMode, {
    bool showAlertActions = false,
    bool isSnoozed = false,
  }) {
    isPerformanceMenuChecked = isPerformanceMode;
    showAlertActionsMenu = showAlertActions;
    isSnoozedMenu = isSnoozed;
  }

  @override
  void startFlashing() {
    isFlashing = true;
  }

  @override
  void stopFlashing() {
    isFlashing = false;
  }

  @override
  void destroy() {
    isDestroyed = true;
  }

  @override
  void onTrayIconMouseDown() {}

  @override
  void onTrayIconMouseUp() {}

  @override
  void onTrayIconRightMouseDown() {}

  @override
  void onTrayIconRightMouseUp() {}

  @override
  void onTrayMenuItemClick(dynamic menuItem) {}
}

class FakeStorageService implements StorageService {
  BatteryHealthMode selectedMode = BatteryHealthMode.balanced;
  bool startWithWindows = false;
  bool enableSounds = true;
  bool highIntensityAlert = true;
  bool enableNotifications = true;
  bool flashTrayIcon = true;
  bool bringToFrontOnWarning = false;
  int warningDelay = 5;
  List<LogEntry> logs = [];

  @override
  Future<void> init() async {}

  @override
  BatteryHealthMode getSelectedMode() => selectedMode;

  @override
  Future<void> setSelectedMode(BatteryHealthMode mode) async {
    selectedMode = mode;
  }

  @override
  bool getStartWithWindows() => startWithWindows;

  @override
  Future<void> setStartWithWindows(bool value) async {
    startWithWindows = value;
  }

  @override
  bool getEnableSounds() => enableSounds;

  @override
  Future<void> setEnableSounds(bool value) async {
    enableSounds = value;
  }

  @override
  bool getHighIntensityAlert() => highIntensityAlert;

  @override
  Future<void> setHighIntensityAlert(bool value) async {
    highIntensityAlert = value;
  }

  @override
  bool getEnableNotifications() => enableNotifications;

  @override
  Future<void> setEnableNotifications(bool value) async {
    enableNotifications = value;
  }

  @override
  bool getFlashTrayIcon() => flashTrayIcon;

  @override
  Future<void> setFlashTrayIcon(bool value) async {
    flashTrayIcon = value;
  }

  @override
  bool getBringToFrontOnWarning() => bringToFrontOnWarning;

  @override
  Future<void> setBringToFrontOnWarning(bool value) async {
    bringToFrontOnWarning = value;
  }

  @override
  int getWarningDelay() => warningDelay;

  @override
  Future<void> setWarningDelay(int minutes) async {
    warningDelay = minutes;
  }

  @override
  List<LogEntry> getLogs() => List.from(logs);

  @override
  Future<void> saveLogs(List<LogEntry> newLogs) async {
    logs = List.from(newLogs.length > 100 ? newLogs.sublist(0, 100) : newLogs);
  }

  @override
  Future<void> addLog(LogEntry entry) async {
    logs.insert(0, entry);
    if (logs.length > 100) {
      logs = logs.sublist(0, 100);
    }
  }
}
