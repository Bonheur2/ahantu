# Ahantu phone app (Android + iOS)

A small tracker. Install it on every phone you want to follow, pair it once, and it sends that
phone's location to your server. Everything else (viewing, renaming, removing devices) happens in
the **web admin panel** (the Next.js app in the parent folder, under **Devices**).

The phone never holds your admin password. It only keeps a secret token for itself, and it needs no
Google Maps key.

## Pair a phone

1. In the web admin panel open **Devices > Add device**, give it a name. A pairing code appears
   (valid for 60 minutes, usable once).
2. Open the app on the phone, enter the **server address** and the **code**, tap **Connect**.
3. Allow location (choose "Allow all the time" so sharing continues in the background).

To disconnect: tap **Disconnect this phone** in the app, or remove the device in the admin panel.
A removed phone stops sending and returns to the pairing screen. Generating a new code for a device
disconnects the phone that was paired before.

Tracking is never hidden. Android shows a permanent "Ahantu is sharing this device's location"
notification, and iOS shows the blue location indicator.

## Run it

```
cd mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=https://your-app.onrender.com
```

`API_BASE_URL` just pre-fills the server address; it can also be typed on the pairing screen.

Testing against `npm run dev` on your computer: on a real phone use your computer's LAN address
(for example `http://192.168.1.20:3000`); in the Android emulator use `http://10.0.2.2:3000`. Set the
**Base URL** in the web Settings to that address too, so the admin panel shows it next to the code.
Plain `http://` only works in debug builds. Release builds need https (Render gives you that).

## Build

**Android** (works on Windows): install Android Studio, then SDK Manager > SDK Tools >
"Android SDK Command-line Tools", then `flutter doctor --android-licenses`.

```
flutter build apk --release --dart-define=API_BASE_URL=https://your-app.onrender.com
```

**iOS** needs a Mac with Xcode (Apple does not allow iOS builds on Windows). On the Mac:
`flutter pub get`, `cd ios && pod install`, open `ios/Runner.xcworkspace`, choose your team under
Signing & Capabilities, then `flutter build ipa`. Test on a real iPhone: the simulator has no
real background location.

## Before publishing to the stores

- Change the app id from `com.example.ahantu_tracker` (Android: `android/app/build.gradle.kts`,
  iOS: Xcode > Runner > Bundle Identifier). It must be unique and yours.
- Sign the Android release build with your own keystore (see `android/app/build.gradle.kts`).
- Google Play and the App Store both require a clear explanation of background location use.
  The in-app text and the permission prompts are written for that, but you must still fill in the
  store forms (Play: "Location permissions" declaration; App Store: review notes).

## Background tracking, honestly

- **Android**: sharing keeps running with the screen off or the app in the background, through a
  foreground service. Some brands (Xiaomi, Huawei, Samsung power saving) kill apps aggressively:
  set the app to "Unrestricted" battery use.
- **iOS**: sharing continues in the background once started. If the user force-quits the app,
  iOS stops it until the app is opened again.
- A phone that is switched off, offline, or has location turned off cannot be located. The
  admin panel shows its last known position and "Offline".
