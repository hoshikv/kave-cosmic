enum TouchSamplingRate {
  hz240('hz240', '240 Hz', '4.16 ms', 'Balanced response and power'),
  hz500('hz500', '500 Hz', '2.00 ms', 'Ultra-fast competitive polling');

  const TouchSamplingRate(this.wire, this.label, this.interval, this.subtitle);
  final String wire;
  final String label;
  final String interval;
  final String subtitle;

  static TouchSamplingRate fromWire(String? v) => values.firstWhere(
    (e) => e.wire == v,
    orElse: () => TouchSamplingRate.hz240,
  );
}

enum TapMode {
  standard(
    'standard',
    'Standard',
    'Default system debounce and gesture timing',
  ),
  fastTap('fast_tap', 'Fast Tap', 'Shortened tap-up commit for rapid inputs'),
  singleTap(
    'single_tap',
    'Single Tap',
    'Immediate single-touch trigger without wait',
  ),
  precision('precision', 'Precision', 'Stabilized release for micro-controls');

  const TapMode(this.wire, this.label, this.description);
  final String wire;
  final String label;
  final String description;

  static TapMode fromWire(String? v) =>
      values.firstWhere((e) => e.wire == v, orElse: () => TapMode.standard);
}

enum EdgeFilterLevel {
  off('off', 'Off', 0.0),
  narrow('narrow', 'Narrow', 0.04),
  medium('medium', 'Medium', 0.075),
  wide('wide', 'Wide', 0.115),
  gamingLock('gaming_lock', 'Game Lock', 0.15);

  const EdgeFilterLevel(this.wire, this.label, this.edgeFraction);
  final String wire;
  final String label;
  final double edgeFraction;

  static EdgeFilterLevel fromWire(String? v) => values.firstWhere(
    (e) => e.wire == v,
    orElse: () => EdgeFilterLevel.medium,
  );
}

enum TouchExpertPreset {
  balanced('balanced', 'Balanced'),
  fpsFlick('fps_flick', 'FPS Flick'),
  mobaDrag('moba_drag', 'MOBA Drag'),
  custom('custom', 'Custom');

  const TouchExpertPreset(this.wire, this.label);
  final String wire;
  final String label;

  static TouchExpertPreset fromWire(String? v) => values.firstWhere(
    (e) => e.wire == v,
    orElse: () => TouchExpertPreset.balanced,
  );
}

enum PerformanceProfile {
  battery(
    'battery',
    'Battery',
    '60 Hz · Max 36°C',
    'Minimizes power draw and heat',
  ),
  balanced(
    'balanced',
    'Balanced',
    '120 Hz · Max 41°C',
    'Cool adaptive daily scheduling',
  ),
  performance(
    'performance',
    'Performance',
    '120 Hz · Max 46°C',
    'Sustained fluidity under load',
  ),
  proGamer(
    'pro_gamer',
    'Pro Gamer',
    '120 Hz · Max 50°C',
    'Maximum clocks and touch sync',
  );

  const PerformanceProfile(
    this.wire,
    this.label,
    this.summary,
    this.description,
  );
  final String wire;
  final String label;
  final String summary;
  final String description;

  static PerformanceProfile fromWire(String? v) => values.firstWhere(
    (e) => e.wire == v,
    orElse: () => PerformanceProfile.balanced,
  );
}

enum ThermalCeiling {
  cool42('cool42', 'Cool 42°C'),
  standard46('standard46', 'Standard 46°C'),
  performance50('performance50', 'High 50°C');

  const ThermalCeiling(this.wire, this.label);
  final String wire;
  final String label;

  static ThermalCeiling fromWire(String? v) => values.firstWhere(
    (e) => e.wire == v,
    orElse: () => ThermalCeiling.standard46,
  );
}

enum ChargingSpeed {
  auto('auto', 'Auto'),
  w18('18w', '18W'),
  w33('33w', '33W'),
  max('max', 'MAX');

  const ChargingSpeed(this.wire, this.label);
  final String wire;
  final String label;

  static ChargingSpeed fromWire(String? v) => switch (v) {
    '18w' || 'slow_18w' => ChargingSpeed.w18,
    '33w' || 'normal_33w' => ChargingSpeed.w33,
    'max' || 'fast_67w' || 'max_90w' => ChargingSpeed.max,
    _ => ChargingSpeed.auto,
  };
}

enum ChargingSpeedScope {
  screenOff('screen_off', 'Screen Off'),
  both('both', 'Both');

  const ChargingSpeedScope(this.wire, this.label);
  final String wire;
  final String label;

  static ChargingSpeedScope fromWire(String? v) => values.firstWhere(
    (e) => e.wire == v,
    orElse: () => ChargingSpeedScope.screenOff,
  );
}

enum RefreshRateMode {
  auto('auto', 'Auto'),
  hz60('hz60', '60 Hz'),
  hz90('hz90', '90 Hz'),
  hz120('hz120', '120 Hz');

  const RefreshRateMode(this.wire, this.label);
  final String wire;
  final String label;

  static RefreshRateMode fromWire(String? v) =>
      values.firstWhere((e) => e.wire == v, orElse: () => RefreshRateMode.auto);
}

class TouchConfig {
  const TouchConfig({
    this.doubleTapToWake = true,
    this.pocketMistouchGuard = true,
    this.samplingRate = TouchSamplingRate.hz240,
    this.tapMode = TapMode.standard,
    this.edgeFilterEnabled = true,
    this.edgeFilterLevel = EdgeFilterLevel.medium,
    this.touchAimEnabled = false,
    this.touchAimStrength = 0,
    this.touchGameEnabled = false,
    this.touchActiveEnabled = false,
    this.touchExpertEnabled = false,
    this.touchExpertPreset = TouchExpertPreset.balanced,
    this.expertResponse = 3,
    this.expertSensitivity = 3,
    this.expertStability = 3,
    this.touchTolerance = 3,
  });

  final bool doubleTapToWake;
  final bool pocketMistouchGuard;
  final TouchSamplingRate samplingRate;
  final TapMode tapMode;
  final bool edgeFilterEnabled;
  final EdgeFilterLevel edgeFilterLevel;
  final bool touchAimEnabled;
  final int touchAimStrength;
  final bool touchGameEnabled;
  final bool touchActiveEnabled;
  final bool touchExpertEnabled;
  final TouchExpertPreset touchExpertPreset;
  final int expertResponse;
  final int expertSensitivity;
  final int expertStability;
  final int touchTolerance;

  factory TouchConfig.fromJson(Map<String, dynamic> json) {
    return TouchConfig(
      doubleTapToWake: json['double_tap_to_wake'] as bool? ?? true,
      pocketMistouchGuard: json['pocket_mistouch_guard'] as bool? ?? true,
      samplingRate: TouchSamplingRate.fromWire(
        json['sampling_rate'] as String?,
      ),
      tapMode: TapMode.fromWire(json['tap_mode'] as String?),
      edgeFilterEnabled: json['edge_filter_enabled'] as bool? ?? true,
      edgeFilterLevel: EdgeFilterLevel.fromWire(
        json['edge_filter_level'] as String?,
      ),
      touchAimEnabled: json['touch_aim_enabled'] as bool? ?? false,
      touchAimStrength: (json['touch_aim_strength'] as num? ?? 55).toInt(),
      touchGameEnabled: json['touch_game_enabled'] as bool? ?? false,
      touchActiveEnabled: json['touch_active_enabled'] as bool? ?? false,
      touchExpertEnabled: json['touch_expert_enabled'] as bool? ?? false,
      touchExpertPreset: TouchExpertPreset.fromWire(
        json['touch_expert_preset'] as String?,
      ),
      expertResponse: (json['expert_response'] as num? ?? 3).toInt(),
      expertSensitivity: (json['expert_sensitivity'] as num? ?? 3).toInt(),
      expertStability: (json['expert_stability'] as num? ?? 3).toInt(),
      touchTolerance: (json['touch_tolerance'] as num? ?? 3).toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
    'double_tap_to_wake': doubleTapToWake,
    'pocket_mistouch_guard': pocketMistouchGuard,
    'sampling_rate': samplingRate.wire,
    'tap_mode': tapMode.wire,
    'edge_filter_enabled': edgeFilterEnabled,
    'edge_filter_level': edgeFilterLevel.wire,
    'touch_aim_enabled': touchAimEnabled,
    'touch_aim_strength': touchAimStrength,
    'touch_game_enabled': touchGameEnabled,
    'touch_active_enabled': touchActiveEnabled,
    'touch_expert_enabled': touchExpertEnabled,
    'touch_expert_preset': touchExpertPreset.wire,
    'expert_response': expertResponse,
    'expert_sensitivity': expertSensitivity,
    'expert_stability': expertStability,
    'touch_tolerance': touchTolerance,
  };

  TouchConfig copyWith({
    bool? doubleTapToWake,
    bool? pocketMistouchGuard,
    TouchSamplingRate? samplingRate,
    TapMode? tapMode,
    bool? edgeFilterEnabled,
    EdgeFilterLevel? edgeFilterLevel,
    bool? touchAimEnabled,
    int? touchAimStrength,
    bool? touchGameEnabled,
    bool? touchActiveEnabled,
    bool? touchExpertEnabled,
    TouchExpertPreset? touchExpertPreset,
    int? expertResponse,
    int? expertSensitivity,
    int? expertStability,
    int? touchTolerance,
  }) {
    return TouchConfig(
      doubleTapToWake: doubleTapToWake ?? this.doubleTapToWake,
      pocketMistouchGuard: pocketMistouchGuard ?? this.pocketMistouchGuard,
      samplingRate: samplingRate ?? this.samplingRate,
      tapMode: tapMode ?? this.tapMode,
      edgeFilterEnabled: edgeFilterEnabled ?? this.edgeFilterEnabled,
      edgeFilterLevel: edgeFilterLevel ?? this.edgeFilterLevel,
      touchAimEnabled: touchAimEnabled ?? this.touchAimEnabled,
      touchAimStrength: touchAimStrength ?? this.touchAimStrength,
      touchGameEnabled: touchGameEnabled ?? this.touchGameEnabled,
      touchActiveEnabled: touchActiveEnabled ?? this.touchActiveEnabled,
      touchExpertEnabled: touchExpertEnabled ?? this.touchExpertEnabled,
      touchExpertPreset: touchExpertPreset ?? this.touchExpertPreset,
      expertResponse: expertResponse ?? this.expertResponse,
      expertSensitivity: expertSensitivity ?? this.expertSensitivity,
      expertStability: expertStability ?? this.expertStability,
      touchTolerance: touchTolerance ?? this.touchTolerance,
    );
  }
}

class ProfilerConfig {
  const ProfilerConfig({
    this.profile = PerformanceProfile.balanced,
    this.profilerEnabled = false,
    this.fpsOverlayEnabled = false,
    this.touchLatencyOverlayEnabled = false,
    this.thermalPowerOverlayEnabled = false,
    this.cpuBoostEnabled = false,
    this.gpuFreqLockEnabled = false,
    this.thermalOverrideEnabled = false,
    this.thermalCeiling = ThermalCeiling.standard46,
    this.bypassChargingEnabled = false,
    this.refreshRateMode = RefreshRateMode.auto,
    this.thermalSconfig = 0,
    this.idleFpsEnabled = false,
    this.idleFpsTimeoutMs = 1500,
    this.ramTuningEnabled = true,
    this.freezerEnabled = true,
    this.freezerGraceSecs = 15,
    this.chargingSpeed = ChargingSpeed.auto,
    this.chargingSpeedScope = ChargingSpeedScope.screenOff,
    this.chargingControlEnabled = false,
    this.chargeLimitPct = 90,
    this.chargingPaused = false,
  });

  final PerformanceProfile profile;
  final bool profilerEnabled;
  final bool fpsOverlayEnabled;
  final bool touchLatencyOverlayEnabled;
  final bool thermalPowerOverlayEnabled;
  final bool cpuBoostEnabled;
  final bool gpuFreqLockEnabled;
  final bool thermalOverrideEnabled;
  final ThermalCeiling thermalCeiling;
  final bool bypassChargingEnabled;
  final RefreshRateMode refreshRateMode;
  final int thermalSconfig;
  final bool idleFpsEnabled;
  final int idleFpsTimeoutMs;
  final bool ramTuningEnabled;
  final bool freezerEnabled;
  final int freezerGraceSecs;
  final ChargingSpeed chargingSpeed;
  final ChargingSpeedScope chargingSpeedScope;
  final bool chargingControlEnabled;
  final int chargeLimitPct;
  final bool chargingPaused;

  factory ProfilerConfig.fromJson(Map<String, dynamic> json) {
    return ProfilerConfig(
      profile: PerformanceProfile.fromWire(json['profile'] as String?),
      profilerEnabled: json['profiler_enabled'] as bool? ?? false,
      fpsOverlayEnabled: json['fps_overlay_enabled'] as bool? ?? false,
      touchLatencyOverlayEnabled:
          json['touch_latency_overlay_enabled'] as bool? ?? false,
      thermalPowerOverlayEnabled:
          json['thermal_power_overlay_enabled'] as bool? ?? false,
      cpuBoostEnabled: json['cpu_boost_enabled'] as bool? ?? false,
      gpuFreqLockEnabled: json['gpu_freq_lock_enabled'] as bool? ?? false,
      thermalOverrideEnabled:
          json['thermal_override_enabled'] as bool? ?? false,
      thermalCeiling: ThermalCeiling.fromWire(
        json['thermal_ceiling'] as String?,
      ),
      bypassChargingEnabled: json['bypass_charging_enabled'] as bool? ?? false,
      refreshRateMode: RefreshRateMode.fromWire(
        json['refresh_rate_mode'] as String?,
      ),
      thermalSconfig: (json['thermal_sconfig'] as num? ?? 0).toInt(),
      idleFpsEnabled: json['idle_fps_enabled'] as bool? ?? false,
      idleFpsTimeoutMs: (json['idle_fps_timeout_ms'] as num? ?? 1500).toInt(),
      ramTuningEnabled: json['ram_tuning_enabled'] as bool? ?? true,
      freezerEnabled: json['freezer_enabled'] as bool? ?? true,
      freezerGraceSecs: (json['freezer_grace_secs'] as num? ?? 15).toInt(),
      chargingSpeed: ChargingSpeed.fromWire(json['charging_speed'] as String?),
      chargingSpeedScope: ChargingSpeedScope.fromWire(
        json['charging_speed_scope'] as String?,
      ),
      chargingControlEnabled:
          json['charging_control_enabled'] as bool? ?? false,
      chargeLimitPct: (json['charge_limit_pct'] as num? ?? 90).toInt(),
      chargingPaused: json['charging_paused'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'profile': profile.wire,
    'profiler_enabled': profilerEnabled,
    'fps_overlay_enabled': fpsOverlayEnabled,
    'touch_latency_overlay_enabled': touchLatencyOverlayEnabled,
    'thermal_power_overlay_enabled': thermalPowerOverlayEnabled,
    'cpu_boost_enabled': cpuBoostEnabled,
    'gpu_freq_lock_enabled': gpuFreqLockEnabled,
    'thermal_override_enabled': thermalOverrideEnabled,
    'thermal_ceiling': thermalCeiling.wire,
    'bypass_charging_enabled': bypassChargingEnabled,
    'refresh_rate_mode': refreshRateMode.wire,
    'thermal_sconfig': thermalSconfig,
    'idle_fps_enabled': idleFpsEnabled,
    'idle_fps_timeout_ms': idleFpsTimeoutMs,
    'ram_tuning_enabled': ramTuningEnabled,
    'freezer_enabled': freezerEnabled,
    'freezer_grace_secs': freezerGraceSecs,
    'charging_speed': chargingSpeed.wire,
    'charging_speed_scope': chargingSpeedScope.wire,
    'charging_control_enabled': chargingControlEnabled,
    'charge_limit_pct': chargeLimitPct,
    'charging_paused': chargingPaused,
  };

  ProfilerConfig copyWith({
    PerformanceProfile? profile,
    bool? profilerEnabled,
    bool? fpsOverlayEnabled,
    bool? touchLatencyOverlayEnabled,
    bool? thermalPowerOverlayEnabled,
    bool? cpuBoostEnabled,
    bool? gpuFreqLockEnabled,
    bool? thermalOverrideEnabled,
    ThermalCeiling? thermalCeiling,
    bool? bypassChargingEnabled,
    RefreshRateMode? refreshRateMode,
    int? thermalSconfig,
    bool? idleFpsEnabled,
    int? idleFpsTimeoutMs,
    bool? ramTuningEnabled,
    bool? freezerEnabled,
    int? freezerGraceSecs,
    ChargingSpeed? chargingSpeed,
    ChargingSpeedScope? chargingSpeedScope,
    bool? chargingControlEnabled,
    int? chargeLimitPct,
    bool? chargingPaused,
  }) {
    return ProfilerConfig(
      profile: profile ?? this.profile,
      profilerEnabled: profilerEnabled ?? this.profilerEnabled,
      fpsOverlayEnabled: fpsOverlayEnabled ?? this.fpsOverlayEnabled,
      touchLatencyOverlayEnabled:
          touchLatencyOverlayEnabled ?? this.touchLatencyOverlayEnabled,
      thermalPowerOverlayEnabled:
          thermalPowerOverlayEnabled ?? this.thermalPowerOverlayEnabled,
      cpuBoostEnabled: cpuBoostEnabled ?? this.cpuBoostEnabled,
      gpuFreqLockEnabled: gpuFreqLockEnabled ?? this.gpuFreqLockEnabled,
      thermalOverrideEnabled:
          thermalOverrideEnabled ?? this.thermalOverrideEnabled,
      thermalCeiling: thermalCeiling ?? this.thermalCeiling,
      bypassChargingEnabled:
          bypassChargingEnabled ?? this.bypassChargingEnabled,
      refreshRateMode: refreshRateMode ?? this.refreshRateMode,
      thermalSconfig: thermalSconfig ?? this.thermalSconfig,
      idleFpsEnabled: idleFpsEnabled ?? this.idleFpsEnabled,
      idleFpsTimeoutMs: idleFpsTimeoutMs ?? this.idleFpsTimeoutMs,
      ramTuningEnabled: ramTuningEnabled ?? this.ramTuningEnabled,
      freezerEnabled: freezerEnabled ?? this.freezerEnabled,
      freezerGraceSecs: freezerGraceSecs ?? this.freezerGraceSecs,
      chargingSpeed: chargingSpeed ?? this.chargingSpeed,
      chargingSpeedScope: chargingSpeedScope ?? this.chargingSpeedScope,
      chargingControlEnabled:
          chargingControlEnabled ?? this.chargingControlEnabled,
      chargeLimitPct: chargeLimitPct ?? this.chargeLimitPct,
      chargingPaused: chargingPaused ?? this.chargingPaused,
    );
  }
}

class TelemetrySnapshot {
  const TelemetrySnapshot({
    this.cpuLoadPct = 0,
    this.gpuBusyPct = 0,
    this.boardTempC = 0.0,
    this.displayTempC = 0.0,
    this.activeSconfig = 0,
    this.frozenProcs = 0,
    this.touchIoctlOk = false,
    this.halConnected = false,
    this.halVersion = 'none',
  });

  final int cpuLoadPct;
  final int gpuBusyPct;
  final double boardTempC;
  final double displayTempC;
  final int activeSconfig;
  final int frozenProcs;
  final bool touchIoctlOk;
  final bool halConnected;
  final String halVersion;

  factory TelemetrySnapshot.fromJson(Map<String, dynamic> json) {
    return TelemetrySnapshot(
      cpuLoadPct: (json['cpu_load_pct'] as num? ?? 0).toInt(),
      gpuBusyPct: (json['gpu_busy_pct'] as num? ?? 0).toInt(),
      boardTempC: (json['board_temp_c'] as num? ?? 0.0).toDouble(),
      displayTempC: (json['display_temp_c'] as num? ?? 0.0).toDouble(),
      activeSconfig: (json['active_sconfig'] as num? ?? 0).toInt(),
      frozenProcs: (json['frozen_procs'] as num? ?? 0).toInt(),
      touchIoctlOk: json['touch_ioctl_ok'] as bool? ?? false,
      halConnected: json['hal_connected'] as bool? ?? false,
      halVersion: json['hal_version'] as String? ?? 'none',
    );
  }
}

class CosmicState {
  const CosmicState({
    this.touch = const TouchConfig(),
    this.profiler = const ProfilerConfig(),
    this.backendMode = 'simulated_stub',
    this.revision = 1,
  });

  final TouchConfig touch;
  final ProfilerConfig profiler;
  final String backendMode;
  final int revision;

  factory CosmicState.fromJson(Map<String, dynamic> json) {
    return CosmicState(
      touch: TouchConfig.fromJson(
        (json['touch'] as Map<String, dynamic>?) ?? const {},
      ),
      profiler: ProfilerConfig.fromJson(
        (json['profiler'] as Map<String, dynamic>?) ?? const {},
      ),
      backendMode: json['backend_mode'] as String? ?? 'simulated_stub',
      revision: (json['revision'] as num? ?? 1).toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
    'touch': touch.toJson(),
    'profiler': profiler.toJson(),
    'backend_mode': backendMode,
    'revision': revision,
  };

  CosmicState copyWith({
    TouchConfig? touch,
    ProfilerConfig? profiler,
    String? backendMode,
    int? revision,
  }) {
    return CosmicState(
      touch: touch ?? this.touch,
      profiler: profiler ?? this.profiler,
      backendMode: backendMode ?? this.backendMode,
      revision: revision ?? this.revision,
    );
  }
}
