import 'dart:io';
import 'dart:ffi';
import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

class SoundService {
  DynamicLibrary? _user32Lib;
  int Function(int)? _messageBeepFunc;

  void _safeMessageBeep(int uType) {
    if (!Platform.isWindows) return;
    try {
      _user32Lib ??= DynamicLibrary.open('user32.dll');
      _messageBeepFunc ??= _user32Lib!.lookupFunction<Int32 Function(Uint32), int Function(int)>('MessageBeep');
      _messageBeepFunc!(uType);
    } catch (_) {}
  }

  List<String> _resolveBundledSound(String relativePath) {
    final candidates = <String>[];
    try {
      if (File(relativePath).existsSync()) {
        candidates.add(File(relativePath).absolute.path);
      }
      final exeDir = File(Platform.resolvedExecutable).parent.path;
      final inBundle = [
        '$exeDir\\data\\flutter_assets\\$relativePath',
        '$exeDir\\$relativePath',
      ];
      for (final p in inBundle) {
        if (File(p).existsSync()) {
          candidates.add(p);
        }
      }
    } catch (_) {}
    return candidates;
  }

  /// Plays a standard Windows notification chime asynchronously.
  void playNotificationSound() {
    _play([
      r'C:\Windows\Media\Windows Background.wav',
      r'C:\Windows\Media\notify.wav',
      'Notification.Default',
      'SystemAsterisk'
    ], MB_ICONASTERISK);
  }

  /// Plays a standard Windows warning chime asynchronously.
  void playWarningSound() {
    _play([
      r'C:\Windows\Media\Windows Exclamation.wav',
      r'C:\Windows\Media\chimes.wav',
      r'C:\Windows\Media\chord.wav',
      'SystemExclamation',
      'SystemHand'
    ], MB_ICONEXCLAMATION);
  }

  /// Plays a high-intensity, high-urgency alert sequence to aggressively notify the user.
  void playHighIntensityAlertSound() {
    final bundled = _resolveBundledSound(r'assets\sounds\high_alert.wav');
    _play([
      ...bundled,
      r'C:\Windows\Media\Alarm01.wav',
      r'C:\Windows\Media\Alarm02.wav',
      r'C:\Windows\Media\Alarm03.wav',
      r'C:\Windows\Media\Windows Battery Critical.wav',
      r'C:\Windows\Media\Windows Critical Stop.wav',
      r'C:\Windows\Media\Windows Hardware Fail.wav',
      r'C:\Windows\Media\Ring01.wav',
      r'C:\Windows\Media\Windows Exclamation.wav',
      'SystemHand',
    ], MB_ICONHAND);
  }

  /// Plays a specific system sound alias (e.g., 'SystemHand', 'Notification.Default')
  void playSystemSound(String soundAlias) {
    if (!Platform.isWindows) return;
    try {
      using((arena) {
        final soundName = soundAlias.toNativeUtf16(allocator: arena);
        PlaySound(
          soundName,
          NULL,
          SND_ALIAS | SND_ASYNC,
        );
      });
    } catch (_) {
      _safeMessageBeep(MB_ICONEXCLAMATION);
    }
  }

  /// Plays a list of sound options (files/aliases) in order, falling back to MessageBeep if all fail.
  void _play(List<String> options, int uTypeFallback) {
    if (!Platform.isWindows) return;
    try {
      using((arena) {
        for (final option in options) {
          final isFile = option.toLowerCase().endsWith('.wav');
          final flag = isFile ? SND_FILENAME : SND_ALIAS;
          final result = PlaySound(
            option.toNativeUtf16(allocator: arena),
            NULL,
            flag | SND_ASYNC | SND_NODEFAULT,
          );
          if (result != 0) {
            return; // Successfully played
          }
        }
        // If PlaySound failed for all options, use MessageBeep as ultimate fallback
        _safeMessageBeep(uTypeFallback);
      });
    } catch (_) {
      _safeMessageBeep(uTypeFallback);
    }
  }
}
