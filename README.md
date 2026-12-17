# VibeXP

<a href="https://github.com/gabrielhuav"><img src="https://avatars.githubusercontent.com/u/71236850?v=4&amp;s=160" width="84" height="84" alt="GitHub profile photo of Gabriel Hurtado Avilés" loading="lazy"></a>

**Project by [M. en C. Gabriel Hurtado Avilés](https://github.com/gabrielhuav)** · IPN · ESCOM

<a href="README.es.md"><img src="https://img.shields.io/badge/Espa%C3%B1ol-6F1D46?style=for-the-badge" alt="Español" loading="lazy"></a>

Retro music player for Android, built with **Flutter**, that **vibrates with the bass of each song**. It rebuilds the design of [PROYECTOReproductorMus](https://github.com/bloodalemin-ctrl/PROYECTOReproductorMus) by [bloodalemin-ctrl](https://github.com/bloodalemin-ctrl) from scratch and adds music-driven vibration.

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.50-116466?style=for-the-badge&amp;logo=flutter&amp;logoColor=white" alt="Flutter 3.50" loading="lazy">
  <img src="https://img.shields.io/badge/Android-7.0%2B-6F1D46?style=for-the-badge&amp;logo=android&amp;logoColor=white" alt="Android 7.0 or later" loading="lazy">
  <img src="https://img.shields.io/badge/License-MIT-116466?style=for-the-badge" alt="MIT license" loading="lazy">
  <a href="https://github.com/gabrielhuav/VibeXP/raw/apk/VibeXP.apk"><img src="https://img.shields.io/badge/APK-Download-6F1D46?style=for-the-badge&amp;logo=githubactions&amp;logoColor=white" alt="Download the test APK" loading="lazy"></a>
</p>

<p align="center">
  <img src="docs/screenshots/phone.png" width="200" alt="Classic phone mode" loading="lazy">
  <img src="docs/screenshots/phone-cassette.png" width="200" alt="Classic phone mode with the cassette" loading="lazy">
  <img src="docs/screenshots/desk.png" width="200" alt="Classic PC player mode" loading="lazy">
  <img src="docs/screenshots/desk-cassette.png" width="200" alt="Classic PC player mode with the cassette" loading="lazy">
</p>

## Features

- **Your own music:** pick songs from the phone. They stay in the library after the app closes.
- **Background playback** with a media notification.
- **Controls:** play, pause, previous, next, seek bar, volume, shuffle and repeat one.
- **Retro modes** with the original design: *Classic Phone* (cassette with spinning reels, equalizer bars, Options and Back keys) and *Classic PC Player* (silver chassis, spinning disc, scrolling title). *Classic Wheel* and *Gaming* stay under construction, as in the original.
- **Vibration with the music:** the app analyzes each song **before** it plays, so the phone vibrates in time with the bass.
- **Settings:** vibration on or off, intensity, Bluetooth delay, and vibration on button taps.
- **About screen** with credits to the original project.

## How the vibration works

<details>
<summary>Short version</summary>

1. Android decodes the song and keeps only the low part of the sound.
2. Dart filters the **bass (20 to 150 Hz)** and measures its strength every 20 ms.
3. The result is a **vibration map**, saved on the phone so each song is analyzed only once.
4. While the song plays, the app sends the motor 6-second blocks of that map with variable strength (`VibrationEffect` amplitudes), so there is no lag.
5. The **Bluetooth delay** setting moves the vibration later, because wireless headphones play the sound a bit late.

For now the phone vibrates only while the app is open. The music keeps playing in the background.
</details>

## Build

<details>
<summary>Requirements and commands</summary>

- Flutter **3.50** (stable) and the Android SDK.
- An Android phone with Android 7.0 or later.

```bash
flutter pub get
flutter test
flutter build apk --release
```

The APK is in `build/app/outputs/flutter-apk/app-release.apk`. It is signed with the debug key, so it is for testing only, not for the store.

Each push to `main` also builds the APK in [GitHub Actions](https://github.com/gabrielhuav/VibeXP/actions/workflows/build-apk.yml) and leaves the latest one in the `apk` branch: [download VibeXP.apk](https://github.com/gabrielhuav/VibeXP/raw/apk/VibeXP.apk).

To change the app name or its id, edit only [`app_identity.properties`](app_identity.properties).
</details>

## Project structure

<details>
<summary>Main folders</summary>

| Folder | What it holds |
| --- | --- |
| `lib/audio` | Bass analysis and vibration map (pure Dart, with tests) |
| `lib/player` | Player, library and settings |
| `lib/ui` | Screens and the retro modes |
| `android/.../kotlin` | Vibration motor, audio decoding and song tags |
| `test` | Unit and screen tests |
</details>

## Credits

- Original design and idea: [PROYECTOReproductorMus](https://github.com/bloodalemin-ctrl/PROYECTOReproductorMus) by [bloodalemin-ctrl](https://github.com/bloodalemin-ctrl), under the MIT license. VibeXP is a new implementation in Flutter; it does not copy its code, and it is used with the author's permission.
- The retro modes are inspired by classic devices, without using any brand names.

## License

[MIT](LICENSE). Copyright © 2026 @gabrielhuav.
