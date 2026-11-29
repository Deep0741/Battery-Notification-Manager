# Battery Notification Manager — System Architecture & Flow Diagrams

## 1. Layered System Architecture

The application follows a **Provider-based layered architecture** separating the Flutter UI, reactive state management, platform services, and Windows native integrations.

```mermaid
flowchart TD
    subgraph UI["Presentation Layer (lib/screens & lib/widgets)"]
        App["MyApp (MaterialApp + FluentTheme)"]
        Dash["DashboardScreen (WindowListener)"]
        BSC["BatteryStatusCard"]
        MSC["ModeSelectorCard"]
        SC["SettingsCard"]
        LC["LogsCard"]

        App --> Dash
        Dash --> BSC
        Dash --> MSC
        Dash --> SC
        Dash --> LC
    end

    subgraph State["State & Business Logic Layer (lib/providers)"]
        BP["BatteryProvider"]
        SP["SettingsProvider"]
        LP["LogProvider"]

        SP -->|"Mode & alert settings"| BP
        BP -->|"Add battery/alert events"| LP
    end

    subgraph Services["Platform Services Layer (lib/services)"]
        BS["BatteryService (battery_plus)"]
        SS["StorageService (shared_preferences)"]
        ST["StartupService (launch_at_startup)"]
        NS["NotificationService (local_notifier)"]
        SND["SoundService (win32 FFI + WAV)"]
        TS["TrayService (tray_manager)"]
    end

    subgraph OS["Windows Native Layer & Assets"]
        WinAPI["Windows OS APIs (Win32, Registry, Toast, Tray)"]
        WM["window_manager"]
        Assets["Bundled Assets (icons .ico/.png, high_alert.wav)"]
    end

    BSC -.->|"watches"| BP
    BSC -.->|"watches"| SP
    MSC -.->|"watches / updates"| SP
    SC -.->|"watches / updates"| SP
    SC -->|"Test Alert Sound"| SND
    LC -.->|"watches / clears"| LP
    Dash <-->|"minimize / hide / close"| WM

    BP --> BS
    BP --> NS
    BP --> SND
    BP --> TS

    SP --> SS
    SP --> ST
    SP --> TS
    LP --> SS

    BS --> WinAPI
    SS --> WinAPI
    ST --> WinAPI
    NS --> WinAPI
    SND --> WinAPI
    SND --> Assets
    TS --> WinAPI
    TS --> Assets
```

---

## 2. Battery Monitoring & Alert Flow

`BatteryProvider` evaluates battery state on startup, on `battery_plus` state-change stream events, on a 30-second periodic timer, and whenever settings change.

```mermaid
flowchart TD
    Trigger["Triggers: Init / Stream Event / 30s Timer / Settings Change"] --> Poll["Poll BatteryService: level & charging"]
    Poll --> Tooltip["Update TrayService tooltip"]
    Tooltip --> LogState["Log charger connect/disconnect & level milestones"]
    LogState --> PerfCheck{"Mode == Performance?"}

    PerfCheck -- Yes --> ResetSilent["Reset alerts silently & notify UI"]
    PerfCheck -- No --> ChargeCheck{"Is Charging?"}

    ChargeCheck -- No --> ResetLoud["Reset alerts, stop tray flash & notify UI"]
    ChargeCheck -- Yes --> ThreshCheck{"Level >= Mode Threshold? (80% Health / 90% Balanced)"}

    ThreshCheck -- No --> ResetSilent
    ThreshCheck -- Yes --> FirstNotify{"Already Notified?"}

    FirstNotify -- Yes --> NotifyUI["Notify UI listeners"]
    FirstNotify -- No --> FireFirst["Set notified flag & log threshold reached"]
    FireFirst --> FirstToast["Show 'Battery Charged' Toast (if enabled)"]
    FirstToast --> FirstSound["Play Notification Sound (if enabled)"]
    FirstSound --> Countdown["Start 1s UI Tick Countdown (warningDelay min)"]

    Countdown --> Expired{"Countdown == 0?"}
    Expired -- No --> WaitTick["Update timeRemaining every 1s"]
    WaitTick --> Expired
    Expired -- Yes --> TriggerWarn["Activate Warning (_isWarningActive = true)"]

    TriggerWarn --> FireEffects["Fire Warning Effects"]
    FireEffects --> RepeatTimer["Start 15s Repeat Warning Timer"]
    RepeatTimer --> StillCharging{"Still Charging & Not Performance?"}
    StillCharging -- Yes --> FireEffects
    StillCharging -- No --> StopRepeat["Cancel Repeat Timer"]
```

### Warning Effects (`_fireWarningEffects`)
When the countdown expires (and every 15 seconds thereafter while plugged in):
1. **Toast Notification**: Displays `Charging Warning` via `NotificationService` (tapping restores window).
2. **Audio Alert**: Plays `playHighIntensityAlertSound()` (if `highIntensityAlert` is enabled) or `playWarningSound()` via `SoundService`.
3. **Tray Flashing**: Toggles `app_icon_alert.ico` / `app_icon.ico` every 500ms via `TrayService`.
4. **Window Focus**: Restores and focuses the dashboard window via `windowManager`.

---

## 3. Startup & Background Tray Lifecycle

```mermaid
sequenceDiagram
    participant Main as "main(args)"
    participant WM as "windowManager"
    participant Services as "Storage / Startup / Notifier / Tray"
    participant Providers as "Settings / Log / Battery Providers"
    participant UI as "DashboardScreen"

    Main->>WM: ensureInitialized() & setPreventClose(true)
    Main->>Services: init() (Storage, Startup, Notification)
    Main->>Providers: Instantiate SettingsProvider, LogProvider, BatteryProvider
    Providers->>Services: BatteryProvider starts polling & stream listener
    Main->>Services: trayService.initTray(callbacks)
    Main->>WM: waitUntilReadyToShow()
    alt Launched with --minimized or -m
        Main->>WM: hide() (runs silently in system tray)
    else Normal launch
        Main->>WM: show() & focus()
    end
    Main->>UI: runApp(MultiProvider -> MyApp -> DashboardScreen)

    Note over UI,WM: User clicks Close (X) button
    UI->>WM: onWindowClose() -> hide() to system tray
    Note over Services,WM: User clicks Tray Icon or 'Open Dashboard'
    Services->>WM: restore(), show(), focus()
```
