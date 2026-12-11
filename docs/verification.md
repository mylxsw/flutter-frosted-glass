# Verification & Evidence Report

- **Target Implementation Commit:** `5868125` (`Implement 16-component frosted glass library, gallery, and 6-platform runners`)
- **Design Specification Commit:** `aeeb4fc` (`Add Flutter Frosted Glass design specification and visual spec`, [`docs/design.md`](design.md))
- **Verification Host:** `mac-mini` (Apple Silicon `darwin-arm64`, macOS 26.6.2, Flutter 3.47.2, Dart 3.13.2)

---

## 1. Automated Analysis & Test Matrix (Commit `5868125`)

| Suite | Command | Result | Test Cases | Coverage Summary |
| --- | --- | --- | --- | --- |
| Package Static Analysis | `flutter analyze` | Passed (`0` issues) | — | Pure Flutter SDK package `lib/` and `test/` |
| Package Widget & Unit Tests | `flutter test` ([`test/frosted_glass_test.dart`](../test/frosted_glass_test.dart)) | Passed | **10 / 10** | 16 components Light/Dark render, `GlassSurface` defaults & `blurSigma: 0` short-circuit, `GlassSlideToConfirm` snap-back/commit/exception rollback/re-entry lock, `GlassActionButton` busy/disabled re-entry lock, `GlassSegmentedTabs` tap & arrow nav, `GlassTextField` clear & error, `GlassCheckbox` tristate, `GlassSelect` menu commit, `GlassToastController` stack/dismiss |
| Gallery Static Analysis | `cd example && flutter analyze` | Passed (`0` issues) | — | Gallery app `example/lib/` and `example/test/` |
| Gallery Widget Tests | `cd example && flutter test` ([`example/test/widget_test.dart`](../example/test/widget_test.dart)) | Passed | **4 / 4** | Overview + all 16 component workbenches, Light/Dark & Reduced Motion switches, live Dart snippet copy to clipboard, Narrow (`390×844`) / Medium (`834×1194`) / Wide (`1440×900`) × `2.0x` text scale overflow check, all 4 `GalleryBackdrop` presets |
| **Total Automated Tests** | `flutter test` + `example/flutter test` | **Passed** | **14 / 14** | Zero skipped or relaxed assertions |

---

## 2. Six-Platform Build, Runtime & Host Matrix

| Platform | Runner Status | Build / Runtime Status on `mac-mini` | Verified Behaviors & Measured Metrics | Missing / Unverified Scope & Exact Reason |
| --- | --- | --- | --- | --- |
| **macOS** | `example/macos/` | **Built & Launched on `5868125`** (`flutter build macos --release`, `42.3MB`) | Native macOS window (`800×632` Medium layout) launched cleanly (`PID 90976`, `RSS 167088 KB`); verified real pointer click navigation from Overview into `GlassButton` workbench and Medium `Inspect` button; window-only screenshots captured | Dark/Narrow desktop resizing was verified via widget tests rather than separate macOS desktop window captures |
| **Web (Chrome)** | `example/web/` | **Built & Verified on `5868125`** (`flutter build web --release`, Wasm dry run succeeded) | Loaded in headless Chrome (`1280×800` Wide); toggled Dark theme, `Drift Aurora` animated backdrop, and `GlassSlideToConfirm` workbench; scrolled Overview and measured `requestAnimationFrame` delta over 30 frames on animated `Drift Aurora` (`avg 16.37 ms`, `max 17.6 ms`, `~61.1 FPS`; 20-frame baseline `avg 16.49 ms`, `~60.6 FPS`); Wide Light & Dark screenshots captured | Narrow Web viewport (`390×844`) covered by widget tests rather than separate Chrome mobile-emulated screenshot |
| **iOS** | `example/ios/` | **Built & Verified** (`flutter build ios --simulator --debug`, `Runner.app` on iOS 26.5 Simulator) | Installed & launched `dev.frostedglass.frostedGlassGallery`; scrolled Overview, toggled Dark theme and `Drift Aurora`, navigated to `GlassSurface` and `Dart Code` tab; Narrow Light & Dark screenshots captured (`1206×2622 @3x`) | Built and captured on `5868125` predecessor right before adding the 3-line right-side label padding symmetry in `GlassSlideToConfirm` (`5868125` re-verified via `flutter test`) |
| **Android** | `example/android/` | **Built & Verified** (`app-debug.apk` with `JAVA_HOME=.../openjdk@21/.../Contents/Home`, installed on `mm_phone` Android 16.0 emulator) | Installed & launched `dev.frostedglass.frosted_glass_gallery`; scrolled Overview, toggled Dark theme and `Drift Aurora`; Narrow Light & Dark screenshots captured (`1080×2400`) | Built/captured before the final `GlassSlideToConfirm` right-padding symmetry tweak; default JDK 26 hit AGP `jlink` `JdkImageTransform` failure so JDK 21 was required |
| **Windows** | `example/windows/` | **Generated-only (Not Built / Not Run)** | Runner files present and tracked in `example/windows/` | No Windows native build host or cross-compilation toolchain is available in linked environments (`mac-mini` is `darwin-arm64`; `mylxsw’s MacBook Pro` is macOS; `hostinger` is Ubuntu and excluded from Flutter builds) |
| **Linux** | `example/linux/` | **Generated-only (Not Built / Not Run)** | Runner files present and tracked in `example/linux/` | No usable Linux native Flutter verification host is available (`hostinger` Ubuntu is explicitly prohibited for Flutter builds/tests per project constraints) |

---

## 3. Acceptance Screenshots

### macOS (`800×632` Medium Layout, Built from `5868125`)
- **Medium Light Overview:** [`docs/screenshots/macos-medium-light-overview.png`](screenshots/macos-medium-light-overview.png)
- **Medium Light `GlassButton` Workbench:** [`docs/screenshots/macos-medium-light-button.png`](screenshots/macos-medium-light-button.png)

![macOS Medium Light Overview](screenshots/macos-medium-light-overview.png)
![macOS Medium Light GlassButton](screenshots/macos-medium-light-button.png)

### Web / Chrome (`1280×800` Wide Layout, Built from `5868125`)
- **Wide Light Overview:** [`docs/screenshots/web-wide-light-overview.png`](screenshots/web-wide-light-overview.png)
- **Wide Dark `GlassSlideToConfirm` Workbench (`Drift Aurora`):** [`docs/screenshots/web-wide-dark-slide-workbench.png`](screenshots/web-wide-dark-slide-workbench.png)

![Web Wide Light Overview](screenshots/web-wide-light-overview.png)
![Web Wide Dark Workbench](screenshots/web-wide-dark-slide-workbench.png)

### iOS Simulator (`1206×2622 @3x` Narrow Layout)
- **Narrow Light Overview:** [`docs/screenshots/ios-narrow-light-overview.png`](screenshots/ios-narrow-light-overview.png)
- **Narrow Light `GlassSurface` (`Drift Aurora`):** [`docs/screenshots/ios-narrow-light-surface-aurora.png`](screenshots/ios-narrow-light-surface-aurora.png)
- **Narrow Dark `GlassSurface` (`Dart Code`):** [`docs/screenshots/ios-narrow-dark-surface-code.png`](screenshots/ios-narrow-dark-surface-code.png)

![iOS Narrow Light Overview](screenshots/ios-narrow-light-overview.png)
![iOS Narrow Light GlassSurface Aurora](screenshots/ios-narrow-light-surface-aurora.png)
![iOS Narrow Dark GlassSurface Code](screenshots/ios-narrow-dark-surface-code.png)

### Android Emulator (`1080×2400` Narrow Layout)
- **Narrow Light Overview:** [`docs/screenshots/android-narrow-light-overview.png`](screenshots/android-narrow-light-overview.png)
- **Narrow Dark `Drift Aurora` Overview:** [`docs/screenshots/android-narrow-dark-aurora.png`](screenshots/android-narrow-dark-aurora.png)

![Android Narrow Light Overview](screenshots/android-narrow-light-overview.png)
![Android Narrow Dark Aurora Overview](screenshots/android-narrow-dark-aurora.png)
