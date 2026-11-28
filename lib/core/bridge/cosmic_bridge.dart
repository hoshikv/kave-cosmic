import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

import '../models/cosmic_state.dart';

typedef _CosmicVersionNative = Pointer<Utf8> Function();
typedef _CosmicVersionDart = Pointer<Utf8> Function();

typedef _CosmicGetStateNative = Pointer<Utf8> Function();
typedef _CosmicGetStateDart = Pointer<Utf8> Function();

typedef _CosmicGetTelemetryNative = Pointer<Utf8> Function();
typedef _CosmicGetTelemetryDart = Pointer<Utf8> Function();

typedef _CosmicApplyActionNative = Pointer<Utf8> Function(Pointer<Utf8>);
typedef _CosmicApplyActionDart = Pointer<Utf8> Function(Pointer<Utf8>);

typedef _CosmicFreeStringNative = Void Function(Pointer<Utf8>);
typedef _CosmicFreeStringDart = void Function(Pointer<Utf8>);

class CosmicBridge {
  CosmicBridge._(
    this._getState,
    this._getTelemetry,
    this._applyAction,
    this._freeString, {
    required this.isNativeLoaded,
    required this.coreVersion,
    required this.libraryPath,
  });

  final bool isNativeLoaded;
  final String coreVersion;
  final String libraryPath;

  final _CosmicGetStateDart? _getState;
  final _CosmicGetTelemetryDart? _getTelemetry;
  final _CosmicApplyActionDart? _applyAction;
  final _CosmicFreeStringDart? _freeString;

  CosmicState _fallbackState = const CosmicState(
    backendMode: 'dart_fallback_stub',
  );

  static CosmicBridge create() {
    final loaded = _tryOpenNative();
    if (loaded == null) {
      return CosmicBridge._(
        null,
        null,
        null,
        null,
        isNativeLoaded: false,
        coreVersion: '0.2.0-fallback',
        libraryPath: 'none (pure Dart mirror)',
      );
    }

    final (lib, path) = loaded;
    try {
      final versionFn = lib
          .lookupFunction<_CosmicVersionNative, _CosmicVersionDart>(
            'cosmic_version',
          );
      final getStateFn = lib
          .lookupFunction<_CosmicGetStateNative, _CosmicGetStateDart>(
            'cosmic_get_state_json',
          );
      final getTelemetryFn = lib
          .lookupFunction<_CosmicGetTelemetryNative, _CosmicGetTelemetryDart>(
            'cosmic_get_telemetry_json',
          );
      final applyActionFn = lib
          .lookupFunction<_CosmicApplyActionNative, _CosmicApplyActionDart>(
            'cosmic_apply_action_json',
          );
      final freeStringFn = lib
          .lookupFunction<_CosmicFreeStringNative, _CosmicFreeStringDart>(
            'cosmic_free_string',
          );

      final vPtr = versionFn();
      final version = vPtr.toDartString();
      freeStringFn(vPtr);

      return CosmicBridge._(
        getStateFn,
        getTelemetryFn,
        applyActionFn,
        freeStringFn,
        isNativeLoaded: true,
        coreVersion: version,
        libraryPath: path,
      );
    } catch (_) {
      return CosmicBridge._(
        null,
        null,
        null,
        null,
        isNativeLoaded: false,
        coreVersion: '0.2.0-fallback',
        libraryPath: 'symbol lookup failed',
      );
    }
  }

  static (DynamicLibrary, String)? _tryOpenNative() {
    final candidates = <String>[
      if (Platform.isAndroid) 'libkave_cosmic_core.so',
      if (Platform.isLinux) ...[
        'libkave_cosmic_core.so',
        '${Directory.current.path}/rust/target/release/libkave_cosmic_core.so',
        '${Directory.current.path}/rust/target/debug/libkave_cosmic_core.so',
      ],
    ];

    for (final candidate in candidates) {
      try {
        final lib = DynamicLibrary.open(candidate);
        return (lib, candidate);
      } catch (_) {
        // Try next candidate.
      }
    }
    return null;
  }

  CosmicState getState() {
    if (isNativeLoaded && _getState != null && _freeString != null) {
      final ptr = _getState();
      try {
        final raw = ptr.toDartString();
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        return CosmicState.fromJson(decoded);
      } finally {
        _freeString(ptr);
      }
    }
    return _fallbackState;
  }

  TelemetrySnapshot getTelemetry() {
    if (isNativeLoaded && _getTelemetry != null && _freeString != null) {
      final ptr = _getTelemetry();
      try {
        final raw = ptr.toDartString();
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        return TelemetrySnapshot.fromJson(decoded);
      } finally {
        _freeString(ptr);
      }
    }
    return const TelemetrySnapshot();
  }

  CosmicState applyAction(Map<String, dynamic> action) {
    if (isNativeLoaded && _applyAction != null && _freeString != null) {
      final payload = jsonEncode(action).toNativeUtf8();
      try {
        final ptr = _applyAction(payload);
        try {
          final raw = ptr.toDartString();
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          return CosmicState.fromJson(decoded);
        } finally {
          _freeString(ptr);
        }
      } finally {
        malloc.free(payload);
      }
    }

    _fallbackState = _reduceFallback(_fallbackState, action);
    return _fallbackState;
  }

  static CosmicState _reduceFallback(
    CosmicState current,
    Map<String, dynamic> action,
  ) {
    final type = action['type'] as String? ?? '';
    final value = action['value'];
    var touch = current.touch;
    var profiler = current.profiler;

    switch (type) {
      case 'set_double_tap_to_wake':
        touch = touch.copyWith(doubleTapToWake: value as bool);
      case 'set_pocket_mistouch_guard':
        touch = touch.copyWith(pocketMistouchGuard: value as bool);
      case 'set_sampling_rate':
        touch = touch.copyWith(
          samplingRate: TouchSamplingRate.fromWire(value as String?),
        );
      case 'set_tap_mode':
        touch = touch.copyWith(tapMode: TapMode.fromWire(value as String?));
      case 'set_edge_filter_enabled':
        final enabled = value as bool;
        touch = touch.copyWith(
          edgeFilterEnabled: enabled,
          edgeFilterLevel:
              enabled && touch.edgeFilterLevel == EdgeFilterLevel.off
              ? EdgeFilterLevel.medium
              : touch.edgeFilterLevel,
        );
      case 'set_edge_filter_level':
        final level = EdgeFilterLevel.fromWire(value as String?);
        touch = touch.copyWith(
          edgeFilterLevel: level,
          edgeFilterEnabled: level != EdgeFilterLevel.off,
        );
      case 'set_touch_aim_enabled':
        touch = touch.copyWith(touchAimEnabled: value as bool);
      case 'set_touch_aim_strength':
        final clamped = (value as num).toInt().clamp(0, 100);
        touch = touch.copyWith(
          touchAimStrength: clamped,
          touchAimEnabled: clamped > 0,
        );
      case 'set_touch_game_enabled':
        final enabled = value as bool;
        touch = touch.copyWith(
          touchGameEnabled: enabled,
          touchActiveEnabled: enabled ? true : touch.touchActiveEnabled,
        );
      case 'set_touch_active_enabled':
        touch = touch.copyWith(touchActiveEnabled: value as bool);
      case 'set_touch_expert_enabled':
        touch = touch.copyWith(touchExpertEnabled: value as bool);
      case 'set_touch_expert_preset':
        final preset = TouchExpertPreset.fromWire(value as String?);
        touch = switch (preset) {
          TouchExpertPreset.balanced => touch.copyWith(
            touchExpertPreset: preset,
            expertResponse: 3,
            expertSensitivity: 3,
            expertStability: 3,
          ),
          TouchExpertPreset.fpsFlick => touch.copyWith(
            touchExpertPreset: preset,
            expertResponse: 5,
            expertSensitivity: 5,
            expertStability: 4,
          ),
          TouchExpertPreset.mobaDrag => touch.copyWith(
            touchExpertPreset: preset,
            expertResponse: 4,
            expertSensitivity: 4,
            expertStability: 5,
          ),
          TouchExpertPreset.custom => touch.copyWith(touchExpertPreset: preset),
        };
      case 'set_expert_response':
        touch = touch.copyWith(
          expertResponse: (value as num).toInt().clamp(1, 5),
          touchExpertPreset: TouchExpertPreset.custom,
        );
      case 'set_expert_sensitivity':
        touch = touch.copyWith(
          expertSensitivity: (value as num).toInt().clamp(1, 5),
          touchExpertPreset: TouchExpertPreset.custom,
        );
      case 'set_expert_stability':
        touch = touch.copyWith(
          expertStability: (value as num).toInt().clamp(1, 5),
          touchExpertPreset: TouchExpertPreset.custom,
        );
      case 'set_touch_tolerance':
        touch = touch.copyWith(
          touchTolerance: (value as num).toInt().clamp(0, 10),
        );
      case 'set_performance_profile':
        final profile = PerformanceProfile.fromWire(value as String?);
        switch (profile) {
          case PerformanceProfile.battery:
            profiler = profiler.copyWith(
              profile: profile,
              cpuBoostEnabled: false,
              gpuFreqLockEnabled: false,
              thermalCeiling: ThermalCeiling.cool42,
              thermalSconfig: 5,
              refreshRateMode: RefreshRateMode.hz60,
            );
            touch = touch.copyWith(samplingRate: TouchSamplingRate.hz240);
          case PerformanceProfile.balanced:
            profiler = profiler.copyWith(
              profile: profile,
              cpuBoostEnabled: false,
              gpuFreqLockEnabled: false,
              thermalCeiling: ThermalCeiling.standard46,
              thermalSconfig: 0,
              refreshRateMode: RefreshRateMode.auto,
            );
            touch = touch.copyWith(samplingRate: TouchSamplingRate.hz240);
          case PerformanceProfile.performance:
            profiler = profiler.copyWith(
              profile: profile,
              cpuBoostEnabled: true,
              gpuFreqLockEnabled: false,
              thermalCeiling: ThermalCeiling.standard46,
              thermalSconfig: 50,
              refreshRateMode: RefreshRateMode.hz120,
            );
            touch = touch.copyWith(samplingRate: TouchSamplingRate.hz500);
          case PerformanceProfile.proGamer:
            profiler = profiler.copyWith(
              profile: profile,
              cpuBoostEnabled: true,
              gpuFreqLockEnabled: true,
              thermalOverrideEnabled: true,
              thermalCeiling: ThermalCeiling.performance50,
              thermalSconfig: 50,
              refreshRateMode: RefreshRateMode.hz120,
            );
            touch = touch.copyWith(
              samplingRate: TouchSamplingRate.hz500,
              touchGameEnabled: true,
              touchActiveEnabled: true,
            );
        }
      case 'set_profiler_enabled':
        final enabled = value as bool;
        profiler = profiler.copyWith(
          profilerEnabled: enabled,
          fpsOverlayEnabled: enabled ? profiler.fpsOverlayEnabled : false,
          touchLatencyOverlayEnabled: enabled
              ? profiler.touchLatencyOverlayEnabled
              : false,
          thermalPowerOverlayEnabled: enabled
              ? profiler.thermalPowerOverlayEnabled
              : false,
        );
      case 'set_fps_overlay_enabled':
        final enabled = value as bool;
        profiler = profiler.copyWith(
          fpsOverlayEnabled: enabled,
          profilerEnabled: enabled ? true : profiler.profilerEnabled,
        );
      case 'set_touch_latency_overlay_enabled':
        final enabled = value as bool;
        profiler = profiler.copyWith(
          touchLatencyOverlayEnabled: enabled,
          profilerEnabled: enabled ? true : profiler.profilerEnabled,
        );
      case 'set_thermal_power_overlay_enabled':
        final enabled = value as bool;
        profiler = profiler.copyWith(
          thermalPowerOverlayEnabled: enabled,
          profilerEnabled: enabled ? true : profiler.profilerEnabled,
        );
      case 'set_cpu_boost_enabled':
        profiler = profiler.copyWith(cpuBoostEnabled: value as bool);
      case 'set_gpu_freq_lock_enabled':
        profiler = profiler.copyWith(gpuFreqLockEnabled: value as bool);
      case 'set_thermal_override_enabled':
        profiler = profiler.copyWith(thermalOverrideEnabled: value as bool);
      case 'set_thermal_ceiling':
        final ceiling = ThermalCeiling.fromWire(value as String?);
        profiler = profiler.copyWith(
          thermalCeiling: ceiling,
          thermalSconfig: switch (ceiling) {
            ThermalCeiling.cool42 => 5,
            ThermalCeiling.standard46 => 0,
            ThermalCeiling.performance50 => 50,
          },
        );
      case 'set_bypass_charging_enabled':
        profiler = profiler.copyWith(bypassChargingEnabled: value as bool);
      case 'set_refresh_rate_mode':
        profiler = profiler.copyWith(
          refreshRateMode: RefreshRateMode.fromWire(value as String?),
        );
      case 'set_thermal_sconfig':
        profiler = profiler.copyWith(
          thermalSconfig: (value as num).toInt().clamp(0, 2048),
        );
      case 'set_idle_fps_enabled':
        profiler = profiler.copyWith(idleFpsEnabled: value as bool);
      case 'set_idle_fps_timeout_ms':
        profiler = profiler.copyWith(
          idleFpsTimeoutMs: (value as num).toInt().clamp(500, 30000),
        );
      case 'set_ram_tuning_enabled':
        profiler = profiler.copyWith(ramTuningEnabled: value as bool);
      case 'set_freezer_enabled':
        profiler = profiler.copyWith(freezerEnabled: value as bool);
      case 'set_freezer_grace_secs':
        profiler = profiler.copyWith(
          freezerGraceSecs: (value as num).toInt().clamp(5, 120),
        );
      case 'set_charging_control_enabled':
        final enabled = value as bool;
        profiler = profiler.copyWith(
          chargingControlEnabled: enabled,
          chargingPaused: enabled ? profiler.chargingPaused : false,
        );
      case 'set_charge_limit_pct':
        profiler = profiler.copyWith(
          chargeLimitPct: (value as num).toInt().clamp(60, 100),
        );
      case 'set_charging_paused':
        final paused = value as bool;
        profiler = profiler.copyWith(
          chargingPaused: paused,
          chargingControlEnabled: paused
              ? true
              : profiler.chargingControlEnabled,
        );
      case 'set_charging_speed':
        profiler = profiler.copyWith(
          chargingSpeed: ChargingSpeed.fromWire(value as String?),
        );
      case 'set_charging_speed_scope':
        profiler = profiler.copyWith(
          chargingSpeedScope: ChargingSpeedScope.fromWire(value as String?),
        );
      case 'import_state_json':
        final raw = action['json'] as String? ?? '';
        try {
          final parsed = CosmicState.fromJson(
            jsonDecode(raw) as Map<String, dynamic>,
          );
          touch = parsed.touch;
          profiler = parsed.profiler;
        } catch (_) {}
      case 'apply_preset':
        final name = action['name'] as String? ?? '';
        switch (name) {
          case 'daily':
            touch = const TouchConfig();
            profiler = const ProfilerConfig();
          case 'competitive_fps':
            touch = const TouchConfig(
              doubleTapToWake: true,
              pocketMistouchGuard: true,
              samplingRate: TouchSamplingRate.hz500,
              tapMode: TapMode.fastTap,
              edgeFilterEnabled: true,
              edgeFilterLevel: EdgeFilterLevel.gamingLock,
              touchAimEnabled: true,
              touchAimStrength: 85,
              touchGameEnabled: true,
              touchActiveEnabled: true,
              touchExpertEnabled: true,
              touchExpertPreset: TouchExpertPreset.fpsFlick,
              expertResponse: 5,
              expertSensitivity: 5,
              expertStability: 4,
              touchTolerance: 1,
            );
            profiler = const ProfilerConfig(
              profile: PerformanceProfile.proGamer,
              profilerEnabled: true,
              fpsOverlayEnabled: true,
              touchLatencyOverlayEnabled: true,
              thermalPowerOverlayEnabled: false,
              cpuBoostEnabled: true,
              gpuFreqLockEnabled: true,
              thermalOverrideEnabled: true,
              thermalCeiling: ThermalCeiling.performance50,
              bypassChargingEnabled: true,
              refreshRateMode: RefreshRateMode.hz120,
              thermalSconfig: 50,
              idleFpsEnabled: false,
            );
          case 'moba_control':
            touch = const TouchConfig(
              doubleTapToWake: true,
              pocketMistouchGuard: true,
              samplingRate: TouchSamplingRate.hz500,
              tapMode: TapMode.precision,
              edgeFilterEnabled: true,
              edgeFilterLevel: EdgeFilterLevel.wide,
              touchAimEnabled: true,
              touchAimStrength: 70,
              touchGameEnabled: true,
              touchActiveEnabled: true,
              touchExpertEnabled: true,
              touchExpertPreset: TouchExpertPreset.mobaDrag,
              expertResponse: 4,
              expertSensitivity: 4,
              expertStability: 5,
              touchTolerance: 2,
            );
            profiler = const ProfilerConfig(
              profile: PerformanceProfile.performance,
              profilerEnabled: true,
              fpsOverlayEnabled: true,
              touchLatencyOverlayEnabled: false,
              thermalPowerOverlayEnabled: false,
              cpuBoostEnabled: true,
              gpuFreqLockEnabled: true,
              thermalOverrideEnabled: false,
              thermalCeiling: ThermalCeiling.standard46,
              bypassChargingEnabled: false,
              refreshRateMode: RefreshRateMode.hz120,
              thermalSconfig: 50,
              idleFpsTimeoutMs: 5000,
            );
          case 'battery_saver':
            touch = const TouchConfig(
              doubleTapToWake: false,
              pocketMistouchGuard: true,
              samplingRate: TouchSamplingRate.hz240,
              tapMode: TapMode.standard,
              edgeFilterEnabled: true,
              edgeFilterLevel: EdgeFilterLevel.narrow,
              touchAimEnabled: false,
              touchAimStrength: 30,
              touchGameEnabled: false,
              touchActiveEnabled: false,
              touchExpertEnabled: false,
              touchExpertPreset: TouchExpertPreset.balanced,
              expertResponse: 2,
              expertSensitivity: 3,
              expertStability: 3,
              touchTolerance: 4,
            );
            profiler = const ProfilerConfig(
              profile: PerformanceProfile.battery,
              profilerEnabled: false,
              fpsOverlayEnabled: false,
              touchLatencyOverlayEnabled: false,
              thermalPowerOverlayEnabled: false,
              cpuBoostEnabled: false,
              gpuFreqLockEnabled: false,
              thermalOverrideEnabled: false,
              thermalCeiling: ThermalCeiling.cool42,
              bypassChargingEnabled: false,
              refreshRateMode: RefreshRateMode.hz60,
              thermalSconfig: 5,
              idleFpsTimeoutMs: 1500,
              freezerGraceSecs: 10,
            );
        }
      case 'reset_defaults':
        touch = const TouchConfig();
        profiler = const ProfilerConfig();
    }

    return current.copyWith(
      touch: touch,
      profiler: profiler,
      revision: current.revision + 1,
    );
  }
}
