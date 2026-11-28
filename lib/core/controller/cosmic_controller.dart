import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/cosmic_theme.dart';
import '../bridge/cosmic_bridge.dart';
import '../models/cosmic_state.dart';

class CosmicController extends ChangeNotifier {
  CosmicController({CosmicBridge? bridge})
    : _bridge = bridge ?? CosmicBridge.create() {
    _state = _bridge.getState();
    _telemetry = _bridge.getTelemetry();
  }

  static const _colorOsChannel = MethodChannel('com.kave.cosmic/coloros_power');

  final CosmicBridge _bridge;
  late CosmicState _state;
  late TelemetrySnapshot _telemetry;

  ThemeMode _themeMode = ThemeMode.system;
  CosmicAccent _accent = CosmicAccent.oplusBlue;
  bool _hapticsEnabled = true;

  CosmicState get state => _state;
  TouchConfig get touch => _state.touch;
  ProfilerConfig get profiler => _state.profiler;
  TelemetrySnapshot get telemetry => _telemetry;

  bool get isNativeRustActive => _bridge.isNativeLoaded;
  String get coreVersion => _bridge.coreVersion;
  String get libraryPath => _bridge.libraryPath;

  ThemeMode get themeMode => _themeMode;
  CosmicAccent get accent => _accent;
  bool get hapticsEnabled => _hapticsEnabled;

  String get prettyStateJson =>
      const JsonEncoder.withIndent('  ').convert(_state.toJson());

  void refreshTelemetry() {
    final next = _bridge.getTelemetry();
    if (_telemetryEquals(_telemetry, next)) return;
    _telemetry = next;
    notifyListeners();
  }

  static bool _telemetryEquals(TelemetrySnapshot a, TelemetrySnapshot b) {
    return a.cpuLoadPct == b.cpuLoadPct &&
        a.gpuBusyPct == b.gpuBusyPct &&
        (a.boardTempC - b.boardTempC).abs() < 0.05 &&
        (a.displayTempC - b.displayTempC).abs() < 0.05 &&
        a.activeSconfig == b.activeSconfig &&
        a.frozenProcs == b.frozenProcs &&
        a.halConnected == b.halConnected &&
        a.touchIoctlOk == b.touchIoctlOk;
  }

  /// Reverse-sync: reads ColorOS native power mode (`low_power`,
  /// `high_performance_mode_on`, `gt_mode_state_setting`) and aligns profile.
  Future<void> syncFromColorOs() async {
    try {
      final mode = await _colorOsChannel.invokeMethod<String>('getPowerMode');
      if (mode == null) return;
      final detected = PerformanceProfile.fromWire(mode);
      if (detected != _state.profiler.profile) {
        _state = _bridge.applyAction({
          'type': 'set_performance_profile',
          'value': detected.wire,
        });
        _telemetry = _bridge.getTelemetry();
        notifyListeners();
      }
    } catch (_) {
      // Ignore on Linux desktop / widget tests where platform channel isn't mounted.
    }
  }

  Future<void> _pushToColorOs(PerformanceProfile profile) async {
    try {
      await _colorOsChannel.invokeMethod<bool>('setPowerMode', {
        'mode': profile.wire,
      });
    } catch (_) {
      // Handled by ICosmic AIDL HAL when running.
    }
  }

  void _haptic({bool heavy = false}) {
    if (!_hapticsEnabled) return;
    if (heavy) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  void _dispatch(Map<String, dynamic> action, {bool heavyHaptic = false}) {
    _haptic(heavy: heavyHaptic);
    _state = _bridge.applyAction(action);
    _telemetry = _bridge.getTelemetry();
    notifyListeners();
  }

  // --- Appearance ---

  void setThemeMode(ThemeMode mode) {
    _haptic();
    _themeMode = mode;
    notifyListeners();
  }

  void setAccent(CosmicAccent accent) {
    _haptic();
    _accent = accent;
    notifyListeners();
  }

  void setHapticsEnabled(bool enabled) {
    _hapticsEnabled = enabled;
    if (enabled) HapticFeedback.selectionClick();
    notifyListeners();
  }

  // --- Touch controls ---

  void setDoubleTapToWake(bool value) =>
      _dispatch({'type': 'set_double_tap_to_wake', 'value': value});

  void setPocketMistouchGuard(bool value) =>
      _dispatch({'type': 'set_pocket_mistouch_guard', 'value': value});

  void setSamplingRate(TouchSamplingRate rate) => _dispatch({
    'type': 'set_sampling_rate',
    'value': rate.wire,
  }, heavyHaptic: true);

  void setTapMode(TapMode mode) =>
      _dispatch({'type': 'set_tap_mode', 'value': mode.wire});

  void setEdgeFilterEnabled(bool value) =>
      _dispatch({'type': 'set_edge_filter_enabled', 'value': value});

  void setEdgeFilterLevel(EdgeFilterLevel level) =>
      _dispatch({'type': 'set_edge_filter_level', 'value': level.wire});

  void setTouchAimEnabled(bool value) =>
      _dispatch({'type': 'set_touch_aim_enabled', 'value': value});

  void setTouchAimStrength(int value) =>
      _dispatch({'type': 'set_touch_aim_strength', 'value': value});

  void setTouchGameEnabled(bool value) => _dispatch({
    'type': 'set_touch_game_enabled',
    'value': value,
  }, heavyHaptic: true);

  void setTouchActiveEnabled(bool value) =>
      _dispatch({'type': 'set_touch_active_enabled', 'value': value});

  void setTouchExpertEnabled(bool value) =>
      _dispatch({'type': 'set_touch_expert_enabled', 'value': value});

  void setTouchExpertPreset(TouchExpertPreset preset) =>
      _dispatch({'type': 'set_touch_expert_preset', 'value': preset.wire});

  void setExpertResponse(int value) =>
      _dispatch({'type': 'set_expert_response', 'value': value});

  void setExpertSensitivity(int value) =>
      _dispatch({'type': 'set_expert_sensitivity', 'value': value});

  void setExpertStability(int value) =>
      _dispatch({'type': 'set_expert_stability', 'value': value});

  void setTouchTolerance(int value) =>
      _dispatch({'type': 'set_touch_tolerance', 'value': value});

  // --- Profiler, Thermal & URCC controls ---

  void setPerformanceProfile(PerformanceProfile profile) {
    _dispatch({
      'type': 'set_performance_profile',
      'value': profile.wire,
    }, heavyHaptic: true);
    _pushToColorOs(profile);
  }

  void setProfilerEnabled(bool value) =>
      _dispatch({'type': 'set_profiler_enabled', 'value': value});

  void setFpsOverlayEnabled(bool value) =>
      _dispatch({'type': 'set_fps_overlay_enabled', 'value': value});

  void setTouchLatencyOverlayEnabled(bool value) =>
      _dispatch({'type': 'set_touch_latency_overlay_enabled', 'value': value});

  void setThermalPowerOverlayEnabled(bool value) =>
      _dispatch({'type': 'set_thermal_power_overlay_enabled', 'value': value});

  void setCpuBoostEnabled(bool value) =>
      _dispatch({'type': 'set_cpu_boost_enabled', 'value': value});

  void setGpuFreqLockEnabled(bool value) =>
      _dispatch({'type': 'set_gpu_freq_lock_enabled', 'value': value});

  void setThermalOverrideEnabled(bool value) =>
      _dispatch({'type': 'set_thermal_override_enabled', 'value': value});

  void setThermalCeiling(ThermalCeiling ceiling) =>
      _dispatch({'type': 'set_thermal_ceiling', 'value': ceiling.wire});

  void setBypassChargingEnabled(bool value) =>
      _dispatch({'type': 'set_bypass_charging_enabled', 'value': value});

  void setRefreshRateMode(RefreshRateMode mode) =>
      _dispatch({'type': 'set_refresh_rate_mode', 'value': mode.wire});

  void setThermalSconfig(int sconfig) =>
      _dispatch({'type': 'set_thermal_sconfig', 'value': sconfig});

  void setIdleFpsEnabled(bool value) =>
      _dispatch({'type': 'set_idle_fps_enabled', 'value': value});

  void setIdleFpsTimeoutMs(int ms) =>
      _dispatch({'type': 'set_idle_fps_timeout_ms', 'value': ms});

  void setRamTuningEnabled(bool value) =>
      _dispatch({'type': 'set_ram_tuning_enabled', 'value': value});

  void setFreezerEnabled(bool value) =>
      _dispatch({'type': 'set_freezer_enabled', 'value': value});

  void setFreezerGraceSecs(int secs) =>
      _dispatch({'type': 'set_freezer_grace_secs', 'value': secs});

  void setChargingControlEnabled(bool value) =>
      _dispatch({'type': 'set_charging_control_enabled', 'value': value});

  void setChargeLimitPct(int pct) =>
      _dispatch({'type': 'set_charge_limit_pct', 'value': pct});

  void setChargingPaused(bool value) =>
      _dispatch({'type': 'set_charging_paused', 'value': value});

  void setChargingSpeed(ChargingSpeed speed) =>
      _dispatch({'type': 'set_charging_speed', 'value': speed.wire});

  void setChargingSpeedScope(ChargingSpeedScope scope) =>
      _dispatch({'type': 'set_charging_speed_scope', 'value': scope.wire});

  bool importConfigJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return false;
      if (!decoded.containsKey('touch') && !decoded.containsKey('profiler')) {
        return false;
      }
      _dispatch({'type': 'import_state_json', 'json': raw}, heavyHaptic: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  // --- Presets & Reset ---

  void applyPreset(String name) =>
      _dispatch({'type': 'apply_preset', 'name': name}, heavyHaptic: true);

  void resetDefaults() =>
      _dispatch({'type': 'reset_defaults'}, heavyHaptic: true);
}
