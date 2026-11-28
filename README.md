# Kave Cosmic

**Kave Cosmic** is a hardware-native Android Touch, Thermal, and Performance controller designed with a **Material You × ColorOS** aesthetic, powered by **Flutter**, a **Rust FFI core**, and a privileged **Rust AIDL HAL service** (`vendor.hoshikv.cosmic.ICosmic/default`).

Built and verified on **POCO F6 (`peridot` / SM8635)** running ColorOS, Kave Cosmic bridges directly to Linux kernel interfaces (`/dev/xiaomi-touch`, `/dev/mi_display/disp_feature`, KGSL devfreq, WALT/uclamp, and `kave-thermalized`) with **zero background polling and zero screen-off wakelocks**.

---

## Architecture

```text
Flutter UI (Material 3 / Impeller 2-pass Progressive Blur Shader)
        │  dart:ffi (JSON action/state protocol)
        ▼
Rust Core Bridge (libkave_cosmic_core.so)
        │  Android Binder NDK (AIBinder)
        ▼
AIDL HAL Service (vendor.hoshikv.cosmic.ICosmic/default)
        ├── TouchDriver         -> /dev/xiaomi-touch (CommonData ioctl, cached fd + auto-recover)
        ├── DisplayMon          -> /dev/mi_display/disp_feature (blocking poll(-1), 0 wakeups)
        └── SystemCtrl          -> KGSL devfreq, WALT/uclamp, power_supply, ColorOS settings,
                                   /data/vendor/kave_cosmic/{state.json, idle_fps.conf, charging_override}
                                         ▲  inotify (0 polling)
                                         │
                                   kave-thermalized (hoshikv-thermal)
```

---

## Key Features

### 1. Touch Engine (`/dev/xiaomi-touch`)
- **Touch Sampling Rate**: Switch between `240 Hz` and `500 Hz` (`MODE_HTSR`), automatically synced with Thermal profiles (Battery/Balanced → 240 Hz, Performance/Pro Gamer → 500 Hz).
- **Double Tap to Wake (DT2W)**: Hardware `MODE_DOUBLETAP` with boot-time initialization.
- **Touch Game (`MODE_GAME`)**: Independent low-latency gaming touch pipeline synced with active `240/500 Hz` polling.
- **Fine-Grained Tuning**: Touch Aim (`MODE_AIM_SENSITIVITY`), Touch Tolerance (`MODE_TOLERANCE`), Tracking Sensitivity (`MODE_UP_THRESHOLD`), Tap Mode (`MODE_TAP_SENSITIVITY`), and Edge Filter (`MODE_EDGE_FILTER`).
- **Live Calibration Pad**: Real-time interactive touch visualizer.

### 2. Thermal & Performance (`kave-thermalized` Integration)
- **Live Hardware Telemetry**: Real-time CPU load, GPU busy %, Board & Display temperatures with animated rings (polling pauses automatically when backgrounded or on non-Thermal tabs).
- **4-Mode Thermal Profiles** (2-way synced with ColorOS Power Modes):
  - **Battery** (`sconfig=5`, 42°C ceiling, 60 Hz, 240 Hz touch)
  - **Balanced** (`sconfig=0`, 46°C ceiling, Auto refresh rate, 240 Hz touch)
  - **Performance** (`sconfig=20`, 48°C ceiling, 120 Hz, 500 Hz touch)
  - **Pro Gamer** (`sconfig=6`, 51°C ceiling, 120 Hz, 500 Hz touch, WALT frame-pacing)
- **Screen-Aware GPU Frequency Lock**: Locks Adreno KGSL devfreq (`684–1000 MHz`) while Screen ON and automatically releases back to `255–900 MHz` on Screen OFF (zero `force_*` flags, zero idle drain).
- **Screen-Aware WALT & uclamp**: 3-cluster SM8635 migration thresholds, uclamp floors, and `down_rate_limit_us` frame-pacing during active gaming, restored to stock on Screen OFF.
- **Idle FPS Auto-Drop**: Defaults to `1.5s` (`1500 ms`) from boot (`1.5s / 3.0s / 5.0s / 10.0s`), communicating with `kave-thermalized` via `inotify` on `idle_fps.conf`.
- **Refresh Rate Lock**: `Auto`, `60 Hz`, `90 Hz`, or `120 Hz`.
- **Charging Control Speed**:
  - `Auto` (Screen ON = **15W**, Screen OFF = **MAX**)
  - `18W`, `33W`, `MAX` with `Screen Off` / `Both` scope (when `Screen Off` is selected on 33W/MAX, Screen ON caps safely at 18W)
  - Coordinates with `kave-thermalized` via `charging_override` with a strict **45.0°C battery hardware safety guard**.

### 3. System, UI & Efficiency
- **2-Pass Separable Progressive Blur**: Custom Impeller GLSL fragment shader (`shaders/progressive_blur.frag`) delivering a seamless ColorOS-style top edge-to-edge blur at ~11% GPU load during 120 Hz scrolling.
- **Quick Presets (2×2 Grid)**: Daily Balanced, Competitive FPS, MOBA Control, Battery Saver.
- **Config Export & Import**: Full JSON snapshot backup/restore with validation and atomic file persistence (`*.tmp` → `rename`).
- **Zero Idle Drain**: Verified `0` CPU jiffies, `0` context switches, and `0` wakelocks on Screen OFF.

---

## Repository Layout

| Path | Description |
| --- | --- |
| `lib/` | Flutter UI (Material 3, ColorOS card groups, custom shaders, FFI bridge) |
| `shaders/` | Impeller GLSL fragment shader (`progressive_blur.frag`) |
| `rust/` | Rust `cdylib` (`libkave_cosmic_core.so`) FFI & Binder client |
| `hal/` | Privileged Rust AIDL HAL service (`vendor.hoshikv.cosmic.ICosmic/default`) |
| `deploy/` | Init `.rc`, privileged app permissions `.xml`, and SELinux `.te` templates |
| `test/` | Flutter widget & state tests |

---

## Building from Source

### Prerequisites
- Flutter SDK (`>= 3.50`, Dart `>= 3.14`)
- Rust toolchain with `aarch64-linux-android` target and Android NDK
- Android SDK (`ANDROID_HOME`)

### 1. Build Rust Core (`libkave_cosmic_core.so`)
```bash
cd rust
cargo build --release --target aarch64-linux-android
cp target/aarch64-linux-android/release/libkave_cosmic_core.so \
   ../android/app/src/main/jniLibs/arm64-v8a/libkave_cosmic_core.so
```

### 2. Build AIDL HAL (`vendor.hoshikv.cosmic-service`)
```bash
cd hal
cargo build --release --target aarch64-linux-android
# Output: hal/target/aarch64-linux-android/release/kave-cosmic-hal
# Install to /odm/bin/hw/vendor.hoshikv.cosmic-service with deploy/odm/etc/init/vendor.hoshikv.cosmic-service.rc
```

### 3. Build Release APK
```bash
dart analyze --fatal-infos lib test
flutter test
flutter build apk --release --target-platform android-arm64
```

---

## Maintainer & License

- **Maintainer**: [@hoshikv](https://github.com/hoshikv)
- **Core Service**: `vendor.hoshikv.cosmic.ICosmic/default`
- **License**: [MIT License](LICENSE)
