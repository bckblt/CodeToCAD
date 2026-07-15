# CodeToCAD

This repository contains the source code for CodeToCAD, a Flutter application I've been building.

## About this project

I want to be upfront about this: the entire project was built through **vibe coding** — working hand-in-hand with AI throughout the development process. Most of the codebase, from the architecture down to the `starter.sh` script, came out of an AI-assisted workflow that I actively directed and shaped. I don't see this as a shortcut — I see it as a skill in its own right: knowing how to prompt effectively, evaluate and refine what gets generated, and keep a project moving forward coherently is a real competency in how software gets built today.

## What it's built with

- **Framework:** Flutter (Dart)
- **Native side:** platform folders for Android, iOS, Linux, macOS, and Windows
- **Helper script:** `starter.sh` — a menu-driven script that makes it easy to run the project on different platforms

## Recommended environment

If you want to try this project out, I'd recommend using a **Linux (Ubuntu) machine**. `starter.sh` was written with an Ubuntu/Linux environment in mind and runs smoothly there. macOS is also supported, but you'll get the smoothest experience on Ubuntu.

## Setup

### 1. Install the required tools

On Ubuntu, you'll need the following installed:

- **Flutter SDK** — [official install guide](https://docs.flutter.dev/get-started/install/linux)
- **Android SDK / adb** — comes bundled with Android Studio, or can be installed separately with `sudo apt install android-tools-adb`

After installing, verify everything's working:

```bash
flutter doctor
adb version
```

### 2. Clone the repository

```bash
git clone https://github.com/bckblt/CodeToCAD.git
cd CodeToCAD
```

### 3. Fetch dependencies

```bash
flutter pub get
```

## How to use starter.sh

`starter.sh` is a script I wrote so I could manage running the project across different targets from a single menu. It automatically checks whether Flutter and adb are installed, then presents a simple menu asking where you want to deploy.

### Make it executable (first time only)

```bash
chmod +x starter.sh
```

### Run it

```bash
./starter.sh
```

Once it runs, you'll see this menu:

```
Flutter Calistirma Menusu
--------------------------
1) Masaustu Uygulamasi
2) Emulator
3) USB Baglanti
4) Wi-Fi Baglanti
```

Here's what each option does:

**1) Desktop App**
Launches the app directly on your current desktop environment. On Ubuntu it runs `flutter run -d linux`, on macOS it runs `flutter run -d macos`. This is the quickest way to try things out without connecting any device.

**2) Emulator**
Looks for a running Android emulator in the `adb devices` output and installs the app on the first one it finds. You'll need to start an emulator via Android Studio first if one isn't already running.

**3) USB Connection**
Detects physical Android devices connected via USB (excluding emulators), sets up port forwarding (`adb reverse tcp:8000 tcp:8000`) for each one, and runs the app. USB debugging needs to be enabled on your phone for this to work.

**4) Wi-Fi Connection**
Lets you deploy to devices over Wi-Fi. It first asks whether you want to pair a new device:
- If you say yes, it asks for the pairing IP:Port shown on your device and the 6-digit pairing code (`adb pair`), then asks for the connection port and connects via `adb connect`.
- After that, it finds all wirelessly connected devices currently on the network, sets up port forwarding for each, and deploys to all of them at once with `flutter run -d all` if there's more than one, or to the single device if there's only one.

> To pair over Wi-Fi, you'll need to enable **Settings → Developer Options → Wireless Debugging** on your Android device and use the info shown on the "Pair device" screen.

## Project structure

| Folder | Description |
|---|---|
| `lib/` | Main Dart/Flutter source code |
| `android/` | Android platform files |
| `ios/` | iOS platform files |
| `linux/` | Linux desktop platform files |
| `macos/` | macOS desktop platform files |
| `windows/` | Windows desktop platform files |
| `web/` | Web platform files |
| `test/` | Test files |
| `starter.sh` | Multi-platform run menu script |
| `pubspec.yaml` | Flutter project dependencies and configuration |

## Author

[bckblt](https://github.com/bckblt)
