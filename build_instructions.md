# Build & Setup Instructions

Since local command execution is unavailable on the agent's runner, follow these simple terminal commands to initialize the project, copy the generated premium asset icons, and run the desktop utility.

---

## Step 1: Initialize Flutter Windows Project

Open your terminal (PowerShell or Command Prompt) in the directory `c:\Users\Deep\OneDrive\Documents\Projects\Battery Notification Manager` and run:

```powershell
flutter create --platforms=windows .
```

This generates the standard native Windows directory (`windows/`) and template files.

---

## Step 2: Restore Custom Configurations

The `flutter create` command will have created default versions of `pubspec.yaml` and `lib/main.dart`. Overwrite them with our custom code using these commands:

```powershell
# Restore custom pubspec.yaml
copy pubspec.yaml.backup pubspec.yaml /Y

# Restore custom lib/main.dart
copy lib\main.dart.backup lib\main.dart /Y
```

---

## Step 3: Set Up Assets and Custom App Icons

The custom multi-resolution battery icons (`app_icon.ico`, `app_icon.png`, `app_icon_alert.ico`, `app_icon_alert.png`) and alert sound (`high_alert.wav`) are placed in `assets/`. Copy the icon to the native Windows runner resource folder:

```powershell
# Copy the custom multi-res battery icon to Windows runner resources
copy assets\app_icon.ico windows\runner\resources\app_icon.ico /Y
```

---

## Step 4: Install Dependencies

Fetch all the plugins (like `window_manager`, `tray_manager`, `win32`, etc.) defined in `pubspec.yaml`:

```powershell
flutter pub get
```

---

## Step 5: Run the Application

Launch the application in debug mode on Windows:

```powershell
flutter run -d windows
```

---

## Step 6: Build for Production

To compile a highly optimized, production-ready release build:

```powershell
flutter build windows
```

The compiled executable and supporting files will be located at:
`build\windows\x64\runner\Release\`
