use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TouchSamplingRate {
    Hz240,
    Hz500,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TapMode {
    Standard,
    FastTap,
    SingleTap,
    Precision,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum EdgeFilterLevel {
    Off,
    Narrow,
    Medium,
    Wide,
    GamingLock,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TouchExpertPreset {
    Balanced,
    FpsFlick,
    MobaDrag,
    Custom,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum PerformanceProfile {
    Battery,
    Balanced,
    Performance,
    ProGamer,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum ThermalCeiling {
    Cool42,
    Standard46,
    Performance50,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum RefreshRateMode {
    Auto,
    Hz60,
    Hz90,
    Hz120,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct TouchConfig {
    pub double_tap_to_wake: bool,
    pub pocket_mistouch_guard: bool,
    pub sampling_rate: TouchSamplingRate,
    pub tap_mode: TapMode,
    pub edge_filter_enabled: bool,
    pub edge_filter_level: EdgeFilterLevel,
    pub touch_aim_enabled: bool,
    pub touch_aim_strength: u8,
    pub touch_game_enabled: bool,
    pub touch_active_enabled: bool,
    pub touch_expert_enabled: bool,
    pub touch_expert_preset: TouchExpertPreset,
    pub expert_response: u8,
    pub expert_sensitivity: u8,
    pub expert_stability: u8,
    pub touch_tolerance: u8,
}

impl Default for TouchConfig {
    fn default() -> Self {
        Self {
            double_tap_to_wake: true,
            pocket_mistouch_guard: true,
            sampling_rate: TouchSamplingRate::Hz240,
            tap_mode: TapMode::Standard,
            edge_filter_enabled: true,
            edge_filter_level: EdgeFilterLevel::Medium,
            touch_aim_enabled: false,
            touch_aim_strength: 0,
            touch_game_enabled: false,
            touch_active_enabled: false,
            touch_expert_enabled: false,
            touch_expert_preset: TouchExpertPreset::Balanced,
            expert_response: 3,
            expert_sensitivity: 3,
            expert_stability: 3,
            touch_tolerance: 3,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ProfilerConfig {
    pub profile: PerformanceProfile,
    pub profiler_enabled: bool,
    pub fps_overlay_enabled: bool,
    pub touch_latency_overlay_enabled: bool,
    pub thermal_power_overlay_enabled: bool,
    pub cpu_boost_enabled: bool,
    pub gpu_freq_lock_enabled: bool,
    pub thermal_override_enabled: bool,
    pub thermal_ceiling: ThermalCeiling,
    pub bypass_charging_enabled: bool,
    pub refresh_rate_mode: RefreshRateMode,
    /// hoshikv-thermal sconfig (0=Normal, 5=PowerSave, 10=Game, 50=HighPerf)
    #[serde(default)]
    pub thermal_sconfig: i32,
    /// kave-thermalized idle_fps auto 120->60Hz drop
    #[serde(default = "default_true")]
    pub idle_fps_enabled: bool,
    #[serde(default = "default_idle_timeout")]
    pub idle_fps_timeout_ms: u32,
    /// OplusUrccHal-rs RAM / ZRAM / UFS tuning
    #[serde(default = "default_true")]
    pub ram_tuning_enabled: bool,
    /// OplusUrccHal-rs screen-off idle app freezer
    #[serde(default = "default_true")]
    pub freezer_enabled: bool,
    #[serde(default = "default_freezer_grace")]
    pub freezer_grace_secs: u32,
    /// Charging control speed (`auto`, `18w`, `33w`, `max`)
    #[serde(default = "default_charging_speed")]
    pub charging_speed: String,
    /// Charging speed scope (`screen_off` or `both`)
    #[serde(default = "default_charging_scope")]
    pub charging_speed_scope: String,
    /// Legacy fields kept for state compatibility
    #[serde(default)]
    pub charging_control_enabled: bool,
    #[serde(default = "default_charge_limit")]
    pub charge_limit_pct: u8,
    #[serde(default)]
    pub charging_paused: bool,
}

fn default_true() -> bool {
    true
}
fn default_idle_timeout() -> u32 {
    3000
}
fn default_freezer_grace() -> u32 {
    15
}
fn default_charge_limit() -> u8 {
    90
}
fn default_charging_speed() -> String {
    "auto".to_string()
}
fn default_charging_scope() -> String {
    "screen_off".to_string()
}

impl Default for ProfilerConfig {
    fn default() -> Self {
        Self {
            profile: PerformanceProfile::Balanced,
            profiler_enabled: false,
            fps_overlay_enabled: false,
            touch_latency_overlay_enabled: false,
            thermal_power_overlay_enabled: false,
            cpu_boost_enabled: false,
            gpu_freq_lock_enabled: false,
            thermal_override_enabled: false,
            thermal_ceiling: ThermalCeiling::Standard46,
            bypass_charging_enabled: false,
            refresh_rate_mode: RefreshRateMode::Auto,
            thermal_sconfig: 0,
            idle_fps_enabled: false,
            idle_fps_timeout_ms: 1500,
            ram_tuning_enabled: true,
            freezer_enabled: true,
            freezer_grace_secs: 15,
            charging_speed: "auto".to_string(),
            charging_speed_scope: "screen_off".to_string(),
            charging_control_enabled: false,
            charge_limit_pct: 90,
            charging_paused: false,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct TelemetrySnapshot {
    pub cpu_load_pct: i32,
    pub gpu_busy_pct: i32,
    pub board_temp_c: f32,
    pub display_temp_c: f32,
    pub active_sconfig: i32,
    pub frozen_procs: i32,
    pub touch_ioctl_ok: bool,
    pub hal_connected: bool,
    pub hal_version: String,
}

impl Default for TelemetrySnapshot {
    fn default() -> Self {
        Self {
            cpu_load_pct: 0,
            gpu_busy_pct: 0,
            board_temp_c: 0.0,
            display_temp_c: 0.0,
            active_sconfig: 0,
            frozen_procs: 0,
            touch_ioctl_ok: false,
            hal_connected: false,
            hal_version: "none".to_string(),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct CosmicState {
    pub touch: TouchConfig,
    pub profiler: ProfilerConfig,
    pub backend_mode: String,
    pub revision: u64,
}

impl Default for CosmicState {
    fn default() -> Self {
        Self {
            touch: TouchConfig::default(),
            profiler: ProfilerConfig::default(),
            backend_mode: "simulated_stub".to_string(),
            revision: 1,
        }
    }
}

#[derive(Debug, Clone, Deserialize)]
#[serde(tag = "type", rename_all = "snake_case")]
pub enum CosmicAction {
    SetDoubleTapToWake { value: bool },
    SetPocketMistouchGuard { value: bool },
    SetSamplingRate { value: TouchSamplingRate },
    SetTapMode { value: TapMode },
    SetEdgeFilterEnabled { value: bool },
    SetEdgeFilterLevel { value: EdgeFilterLevel },
    SetTouchAimEnabled { value: bool },
    SetTouchAimStrength { value: u8 },
    SetTouchGameEnabled { value: bool },
    SetTouchActiveEnabled { value: bool },
    SetTouchExpertEnabled { value: bool },
    SetTouchExpertPreset { value: TouchExpertPreset },
    SetExpertResponse { value: u8 },
    SetExpertSensitivity { value: u8 },
    SetExpertStability { value: u8 },
    SetTouchTolerance { value: u8 },
    SetPerformanceProfile { value: PerformanceProfile },
    SetProfilerEnabled { value: bool },
    SetFpsOverlayEnabled { value: bool },
    SetTouchLatencyOverlayEnabled { value: bool },
    SetThermalPowerOverlayEnabled { value: bool },
    SetCpuBoostEnabled { value: bool },
    SetGpuFreqLockEnabled { value: bool },
    SetThermalOverrideEnabled { value: bool },
    SetThermalCeiling { value: ThermalCeiling },
    SetBypassChargingEnabled { value: bool },
    SetRefreshRateMode { value: RefreshRateMode },
    SetThermalSconfig { value: i32 },
    SetIdleFpsEnabled { value: bool },
    SetIdleFpsTimeoutMs { value: u32 },
    SetRamTuningEnabled { value: bool },
    SetFreezerEnabled { value: bool },
    SetFreezerGraceSecs { value: u32 },
    SetChargingControlEnabled { value: bool },
    SetChargeLimitPct { value: u8 },
    SetChargingPaused { value: bool },
    SetChargingSpeed { value: String },
    SetChargingSpeedScope { value: String },
    ImportStateJson { json: String },
    ApplyPreset { name: String },
    ResetDefaults,
}

impl CosmicState {
    pub fn apply(&mut self, action: CosmicAction) {
        match action {
            CosmicAction::SetDoubleTapToWake { value } => {
                self.touch.double_tap_to_wake = value;
            }
            CosmicAction::SetPocketMistouchGuard { value } => {
                self.touch.pocket_mistouch_guard = value;
            }
            CosmicAction::SetSamplingRate { value } => {
                self.touch.sampling_rate = value;
            }
            CosmicAction::SetTapMode { value } => {
                self.touch.tap_mode = value;
            }
            CosmicAction::SetEdgeFilterEnabled { value } => {
                self.touch.edge_filter_enabled = value;
                if value && self.touch.edge_filter_level == EdgeFilterLevel::Off {
                    self.touch.edge_filter_level = EdgeFilterLevel::Medium;
                }
            }
            CosmicAction::SetEdgeFilterLevel { value } => {
                self.touch.edge_filter_level = value;
                self.touch.edge_filter_enabled = value != EdgeFilterLevel::Off;
            }
            CosmicAction::SetTouchAimEnabled { value } => {
                self.touch.touch_aim_enabled = value;
            }
            CosmicAction::SetTouchAimStrength { value } => {
                let clamped = value.min(100);
                self.touch.touch_aim_strength = clamped;
                self.touch.touch_aim_enabled = clamped > 0;
            }
            CosmicAction::SetTouchGameEnabled { value } => {
                self.touch.touch_game_enabled = value;
                if value {
                    self.touch.touch_active_enabled = true;
                }
            }
            CosmicAction::SetTouchActiveEnabled { value } => {
                self.touch.touch_active_enabled = value;
            }
            CosmicAction::SetTouchExpertEnabled { value } => {
                self.touch.touch_expert_enabled = value;
            }
            CosmicAction::SetTouchExpertPreset { value } => {
                self.touch.touch_expert_preset = value;
                match value {
                    TouchExpertPreset::Balanced => {
                        self.touch.expert_response = 3;
                        self.touch.expert_sensitivity = 3;
                        self.touch.expert_stability = 3;
                    }
                    TouchExpertPreset::FpsFlick => {
                        self.touch.expert_response = 5;
                        self.touch.expert_sensitivity = 5;
                        self.touch.expert_stability = 4;
                    }
                    TouchExpertPreset::MobaDrag => {
                        self.touch.expert_response = 4;
                        self.touch.expert_sensitivity = 4;
                        self.touch.expert_stability = 5;
                    }
                    TouchExpertPreset::Custom => {}
                }
            }
            CosmicAction::SetExpertResponse { value } => {
                self.touch.expert_response = value.clamp(1, 5);
                self.touch.touch_expert_preset = TouchExpertPreset::Custom;
            }
            CosmicAction::SetExpertSensitivity { value } => {
                self.touch.expert_sensitivity = value.clamp(1, 5);
                self.touch.touch_expert_preset = TouchExpertPreset::Custom;
            }
            CosmicAction::SetExpertStability { value } => {
                self.touch.expert_stability = value.clamp(1, 5);
                self.touch.touch_expert_preset = TouchExpertPreset::Custom;
            }
            CosmicAction::SetTouchTolerance { value } => {
                self.touch.touch_tolerance = value.min(10);
            }
            CosmicAction::SetPerformanceProfile { value } => {
                self.profiler.profile = value;
                match value {
                    PerformanceProfile::Battery => {
                        self.profiler.cpu_boost_enabled = false;
                        self.profiler.gpu_freq_lock_enabled = false;
                        self.profiler.thermal_ceiling = ThermalCeiling::Cool42;
                        self.profiler.thermal_sconfig = 5;
                        self.profiler.refresh_rate_mode = RefreshRateMode::Hz60;
                        self.touch.sampling_rate = TouchSamplingRate::Hz240;
                    }
                    PerformanceProfile::Balanced => {
                        self.profiler.cpu_boost_enabled = false;
                        self.profiler.gpu_freq_lock_enabled = false;
                        self.profiler.thermal_ceiling = ThermalCeiling::Standard46;
                        self.profiler.thermal_sconfig = 0;
                        self.profiler.refresh_rate_mode = RefreshRateMode::Auto;
                        self.touch.sampling_rate = TouchSamplingRate::Hz240;
                    }
                    PerformanceProfile::Performance => {
                        self.profiler.cpu_boost_enabled = true;
                        self.profiler.gpu_freq_lock_enabled = false;
                        self.profiler.thermal_ceiling = ThermalCeiling::Standard46;
                        self.profiler.thermal_sconfig = 50;
                        self.profiler.refresh_rate_mode = RefreshRateMode::Hz120;
                        self.touch.sampling_rate = TouchSamplingRate::Hz500;
                    }
                    PerformanceProfile::ProGamer => {
                        self.profiler.cpu_boost_enabled = true;
                        self.profiler.gpu_freq_lock_enabled = true;
                        self.profiler.thermal_override_enabled = true;
                        self.profiler.thermal_ceiling = ThermalCeiling::Performance50;
                        self.profiler.thermal_sconfig = 50;
                        self.profiler.refresh_rate_mode = RefreshRateMode::Hz120;
                        self.touch.sampling_rate = TouchSamplingRate::Hz500;
                        self.touch.touch_game_enabled = true;
                        self.touch.touch_active_enabled = true;
                    }
                }
            }
            CosmicAction::SetProfilerEnabled { value } => {
                self.profiler.profiler_enabled = value;
                if !value {
                    self.profiler.fps_overlay_enabled = false;
                    self.profiler.touch_latency_overlay_enabled = false;
                    self.profiler.thermal_power_overlay_enabled = false;
                }
            }
            CosmicAction::SetFpsOverlayEnabled { value } => {
                self.profiler.fps_overlay_enabled = value;
                if value {
                    self.profiler.profiler_enabled = true;
                }
            }
            CosmicAction::SetTouchLatencyOverlayEnabled { value } => {
                self.profiler.touch_latency_overlay_enabled = value;
                if value {
                    self.profiler.profiler_enabled = true;
                }
            }
            CosmicAction::SetThermalPowerOverlayEnabled { value } => {
                self.profiler.thermal_power_overlay_enabled = value;
                if value {
                    self.profiler.profiler_enabled = true;
                }
            }
            CosmicAction::SetCpuBoostEnabled { value } => {
                self.profiler.cpu_boost_enabled = value;
            }
            CosmicAction::SetGpuFreqLockEnabled { value } => {
                self.profiler.gpu_freq_lock_enabled = value;
            }
            CosmicAction::SetThermalOverrideEnabled { value } => {
                self.profiler.thermal_override_enabled = value;
            }
            CosmicAction::SetThermalCeiling { value } => {
                self.profiler.thermal_ceiling = value;
                self.profiler.thermal_sconfig = match value {
                    ThermalCeiling::Cool42 => 5,
                    ThermalCeiling::Standard46 => 0,
                    ThermalCeiling::Performance50 => 50,
                };
            }
            CosmicAction::SetBypassChargingEnabled { value } => {
                self.profiler.bypass_charging_enabled = value;
            }
            CosmicAction::SetRefreshRateMode { value } => {
                self.profiler.refresh_rate_mode = value;
            }
            CosmicAction::SetThermalSconfig { value } => {
                self.profiler.thermal_sconfig = value.clamp(0, 2048);
            }
            CosmicAction::SetIdleFpsEnabled { value } => {
                self.profiler.idle_fps_enabled = value;
            }
            CosmicAction::SetIdleFpsTimeoutMs { value } => {
                self.profiler.idle_fps_timeout_ms = value.clamp(500, 30000);
            }
            CosmicAction::SetRamTuningEnabled { value } => {
                self.profiler.ram_tuning_enabled = value;
            }
            CosmicAction::SetFreezerEnabled { value } => {
                self.profiler.freezer_enabled = value;
            }
            CosmicAction::SetFreezerGraceSecs { value } => {
                self.profiler.freezer_grace_secs = value.clamp(5, 120);
            }
            CosmicAction::SetChargingControlEnabled { value } => {
                self.profiler.charging_control_enabled = value;
                if !value {
                    self.profiler.charging_paused = false;
                }
            }
            CosmicAction::SetChargeLimitPct { value } => {
                self.profiler.charge_limit_pct = value.clamp(60, 100);
            }
            CosmicAction::SetChargingPaused { value } => {
                self.profiler.charging_paused = value;
                if value {
                    self.profiler.charging_control_enabled = true;
                }
            }
            CosmicAction::SetChargingSpeed { value } => {
                self.profiler.charging_speed = value;
            }
            CosmicAction::SetChargingSpeedScope { value } => {
                self.profiler.charging_speed_scope = value;
            }
            CosmicAction::ImportStateJson { json } => {
                if let Ok(imported) = serde_json::from_str::<CosmicState>(&json) {
                    let backend = self.backend_mode.clone();
                    let rev = self.revision;
                    self.touch = imported.touch;
                    self.profiler = imported.profiler;
                    self.backend_mode = backend;
                    self.revision = rev;
                }
            }
            CosmicAction::ApplyPreset { name } => match name.as_str() {
                "daily" => {
                    self.touch = TouchConfig::default();
                    self.profiler = ProfilerConfig::default();
                }
                "competitive_fps" => {
                    self.touch = TouchConfig {
                        double_tap_to_wake: true,
                        pocket_mistouch_guard: true,
                        sampling_rate: TouchSamplingRate::Hz500,
                        tap_mode: TapMode::FastTap,
                        edge_filter_enabled: true,
                        edge_filter_level: EdgeFilterLevel::GamingLock,
                        touch_aim_enabled: true,
                        touch_aim_strength: 85,
                        touch_game_enabled: true,
                        touch_active_enabled: true,
                        touch_expert_enabled: true,
                        touch_expert_preset: TouchExpertPreset::FpsFlick,
                        expert_response: 5,
                        expert_sensitivity: 5,
                        expert_stability: 4,
                        touch_tolerance: 1,
                    };
                    self.profiler = ProfilerConfig {
                        profile: PerformanceProfile::ProGamer,
                        profiler_enabled: true,
                        fps_overlay_enabled: true,
                        touch_latency_overlay_enabled: true,
                        thermal_power_overlay_enabled: false,
                        cpu_boost_enabled: true,
                        gpu_freq_lock_enabled: true,
                        thermal_override_enabled: true,
                        thermal_ceiling: ThermalCeiling::Performance50,
                        bypass_charging_enabled: true,
                        refresh_rate_mode: RefreshRateMode::Hz120,
                        thermal_sconfig: 50,
                        idle_fps_enabled: false,
                        idle_fps_timeout_ms: 3000,
                        ram_tuning_enabled: true,
                        freezer_enabled: true,
                        freezer_grace_secs: 15,
                        charging_speed: "auto".to_string(),
                        charging_speed_scope: "screen_off".to_string(),
                        charging_control_enabled: false,
                        charge_limit_pct: 90,
                        charging_paused: false,
                    };
                }
                "moba_control" => {
                    self.touch = TouchConfig {
                        double_tap_to_wake: true,
                        pocket_mistouch_guard: true,
                        sampling_rate: TouchSamplingRate::Hz500,
                        tap_mode: TapMode::Precision,
                        edge_filter_enabled: true,
                        edge_filter_level: EdgeFilterLevel::Wide,
                        touch_aim_enabled: true,
                        touch_aim_strength: 70,
                        touch_game_enabled: true,
                        touch_active_enabled: true,
                        touch_expert_enabled: true,
                        touch_expert_preset: TouchExpertPreset::MobaDrag,
                        expert_response: 4,
                        expert_sensitivity: 4,
                        expert_stability: 5,
                        touch_tolerance: 2,
                    };
                    self.profiler = ProfilerConfig {
                        profile: PerformanceProfile::Performance,
                        profiler_enabled: true,
                        fps_overlay_enabled: true,
                        touch_latency_overlay_enabled: false,
                        thermal_power_overlay_enabled: false,
                        cpu_boost_enabled: true,
                        gpu_freq_lock_enabled: true,
                        thermal_override_enabled: false,
                        thermal_ceiling: ThermalCeiling::Standard46,
                        bypass_charging_enabled: false,
                        refresh_rate_mode: RefreshRateMode::Hz120,
                        thermal_sconfig: 50,
                        idle_fps_enabled: true,
                        idle_fps_timeout_ms: 5000,
                        ram_tuning_enabled: true,
                        freezer_enabled: true,
                        freezer_grace_secs: 15,
                        charging_speed: "auto".to_string(),
                        charging_speed_scope: "screen_off".to_string(),
                        charging_control_enabled: false,
                        charge_limit_pct: 90,
                        charging_paused: false,
                    };
                }
                "battery_saver" => {
                    self.touch = TouchConfig {
                        double_tap_to_wake: false,
                        pocket_mistouch_guard: true,
                        sampling_rate: TouchSamplingRate::Hz240,
                        tap_mode: TapMode::Standard,
                        edge_filter_enabled: true,
                        edge_filter_level: EdgeFilterLevel::Narrow,
                        touch_aim_enabled: false,
                        touch_aim_strength: 30,
                        touch_game_enabled: false,
                        touch_active_enabled: false,
                        touch_expert_enabled: false,
                        touch_expert_preset: TouchExpertPreset::Balanced,
                        expert_response: 2,
                        expert_sensitivity: 3,
                        expert_stability: 3,
                        touch_tolerance: 4,
                    };
                    self.profiler = ProfilerConfig {
                        profile: PerformanceProfile::Battery,
                        profiler_enabled: false,
                        fps_overlay_enabled: false,
                        touch_latency_overlay_enabled: false,
                        thermal_power_overlay_enabled: false,
                        cpu_boost_enabled: false,
                        gpu_freq_lock_enabled: false,
                        thermal_override_enabled: false,
                        thermal_ceiling: ThermalCeiling::Cool42,
                        bypass_charging_enabled: false,
                        refresh_rate_mode: RefreshRateMode::Hz60,
                        thermal_sconfig: 5,
                        idle_fps_enabled: true,
                        idle_fps_timeout_ms: 1500,
                        ram_tuning_enabled: true,
                        freezer_enabled: true,
                        freezer_grace_secs: 10,
                        charging_speed: "18w".to_string(),
                        charging_speed_scope: "screen_off".to_string(),
                        charging_control_enabled: false,
                        charge_limit_pct: 85,
                        charging_paused: false,
                    };
                }
                _ => {}
            },
            CosmicAction::ResetDefaults => {
                let backend = self.backend_mode.clone();
                let rev = self.revision;
                *self = Self::default();
                self.backend_mode = backend;
                self.revision = rev;
            }
        }
        self.revision = self.revision.saturating_add(1);
    }
}
