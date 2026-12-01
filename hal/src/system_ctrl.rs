use std::fs;
use std::path::Path;
use std::process::{Command, Stdio};
use std::sync::{Mutex, OnceLock};

use serde::{Deserialize, Serialize};

use crate::touch::{
    self, TouchDriver, MODE_AIM_SENSITIVITY, MODE_DOUBLETAP, MODE_EDGE_FILTER, MODE_GAME,
    MODE_HTSR, MODE_TAP_SENSITIVITY, MODE_TOLERANCE, MODE_UP_THRESHOLD,
};

pub const STATE_DIR: &str = "/data/vendor/kave_cosmic";
pub const STATE_FILE: &str = "/data/vendor/kave_cosmic/state.json";
pub const IDLE_FPS_CONF: &str = "/data/vendor/kave_cosmic/idle_fps.conf";
pub const CHARGING_OVERRIDE_CONF: &str = "/data/vendor/kave_cosmic/charging_override";
pub const FREEZER_CONF: &str = "/data/vendor/kave_cosmic/freezer.conf";
pub const FREEZER_WHITELIST_PATH: &str = "/data/vendor/urcc/freezer_whitelist.txt";

const SCONFIG_PATH: &str = "/sys/class/thermal/thermal_message/sconfig";
const BOARD_TEMP_PATH: &str = "/sys/class/thermal/thermal_message/board_sensor_temp";
const DISPLAY_TEMP_PATH: &str = "/sys/class/thermal/thermal_message/display_therm_temp";
const CPU_LOADING_PATH: &str = "/dev/urcc_cpu_loading";
const GPU_BUSY_PATH: &str = "/sys/class/kgsl/kgsl-3d0/gpu_busy_percentage";
const FREEZER_PROCS_PATH: &str = "/dev/freezer/idle_frozen/cgroup.procs";

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TelemetrySnapshot {
    pub cpu_load_pct: i32,
    pub gpu_busy_pct: i32,
    pub board_temp_c: f32,
    pub display_temp_c: f32,
    pub active_sconfig: i32,
    pub frozen_procs: i32,
    pub touch_ioctl_ok: bool,
    pub hal_version: String,
}

static BOARD_THERMAL_ZONE_PATH: OnceLock<Option<String>> = OnceLock::new();
static LAST_COLOROS_PROFILE: Mutex<Option<String>> = Mutex::new(None);
static LAST_REFRESH_MODE: Mutex<Option<String>> = Mutex::new(None);

fn write_node(path: &str, value: &str) {
    let _ = fs::write(path, value);
}

fn write_atomic(path: &str, content: &str) -> std::io::Result<()> {
    let tmp = format!("{path}.tmp");
    fs::write(&tmp, content)?;
    fs::rename(&tmp, path)
}

fn read_int_from_node(path: &str) -> Option<i32> {
    let raw = fs::read_to_string(path).ok()?;
    raw.split(|c: char| !c.is_ascii_digit() && c != '-')
        .find(|s| !s.is_empty())
        .and_then(|s| s.parse::<i32>().ok())
}

fn parse_temp_c(raw_val: Option<i32>) -> f32 {
    match raw_val {
        Some(v) if v > 1000 => (v as f32) / 1000.0,
        Some(v) if v > 100 => (v as f32) / 10.0,
        Some(v) if v > 0 => v as f32,
        _ => 0.0,
    }
}

fn resolve_board_thermal_zone() -> Option<String> {
    let preferred = ["quiet_therm", "xo-therm", "battery"];
    let entries = fs::read_dir("/sys/class/thermal").ok()?;
    let mut found: Vec<(usize, String)> = Vec::new();
    for entry in entries.flatten() {
        let name = entry.file_name();
        let Some(s) = name.to_str() else { continue };
        if !s.starts_with("thermal_zone") {
            continue;
        }
        let zpath = entry.path();
        let Ok(ztype) = fs::read_to_string(zpath.join("type")) else {
            continue;
        };
        let ztype = ztype.trim();
        if let Some(rank) = preferred.iter().position(|&t| t == ztype) {
            if let Some(p) = zpath.join("temp").to_str() {
                found.push((rank, p.to_string()));
            }
        }
    }
    found.sort_by_key(|(rank, _)| *rank);
    for (_, path) in found {
        let t = parse_temp_c(read_int_from_node(&path));
        if t > 5.0 && t < 120.0 {
            return Some(path);
        }
    }
    None
}

fn read_board_temp_c() -> f32 {
    let direct = parse_temp_c(read_int_from_node(BOARD_TEMP_PATH));
    if direct > 5.0 && direct < 120.0 {
        return direct;
    }
    if let Some(path) = BOARD_THERMAL_ZONE_PATH.get_or_init(resolve_board_thermal_zone) {
        let t = parse_temp_c(read_int_from_node(path));
        if t > 5.0 && t < 120.0 {
            return t;
        }
    }
    0.0
}

pub fn read_telemetry(touch: &TouchDriver) -> TelemetrySnapshot {
    let cpu_load_pct = read_int_from_node(CPU_LOADING_PATH)
        .unwrap_or(0)
        .clamp(0, 100);
    let gpu_busy_pct = read_int_from_node(GPU_BUSY_PATH)
        .unwrap_or(0)
        .clamp(0, 100);
    let board_temp_c = read_board_temp_c();
    let display_temp_c = parse_temp_c(read_int_from_node(DISPLAY_TEMP_PATH));
    let active_sconfig = read_int_from_node(SCONFIG_PATH).unwrap_or(0);
    let frozen_procs = fs::read_to_string(FREEZER_PROCS_PATH)
        .map(|s| s.lines().filter(|l| !l.trim().is_empty()).count() as i32)
        .unwrap_or(0);

    TelemetrySnapshot {
        cpu_load_pct,
        gpu_busy_pct,
        board_temp_c,
        display_temp_c,
        active_sconfig,
        frozen_procs,
        touch_ioctl_ok: touch.is_available(),
        hal_version: env!("CARGO_PKG_VERSION").to_string(),
    }
}

pub fn apply_touch_json(touch: &TouchDriver, state_val: &serde_json::Value) {
    let Some(t) = state_val.get("touch") else {
        return;
    };
    let dt2w = t
        .get("double_tap_to_wake")
        .and_then(|v| v.as_bool())
        .unwrap_or(true);
    let sampling = t
        .get("sampling_rate")
        .and_then(|v| v.as_str())
        .unwrap_or("hz240");
    let edge_en = t
        .get("edge_filter_enabled")
        .and_then(|v| v.as_bool())
        .unwrap_or(true);
    let edge_lvl = t
        .get("edge_filter_level")
        .and_then(|v| v.as_str())
        .unwrap_or("medium");
    let aim_en = t
        .get("touch_aim_enabled")
        .and_then(|v| v.as_bool())
        .unwrap_or(false);
    let aim_str = t
        .get("touch_aim_strength")
        .and_then(|v| v.as_i64())
        .unwrap_or(55) as i32;
    let game_en = t
        .get("touch_game_enabled")
        .and_then(|v| v.as_bool())
        .unwrap_or(false);
    let active_en = t
        .get("touch_active_enabled")
        .and_then(|v| v.as_bool())
        .unwrap_or(false);
    let expert_en = t
        .get("touch_expert_enabled")
        .and_then(|v| v.as_bool())
        .unwrap_or(false);
    let expert_sens = t
        .get("expert_sensitivity")
        .and_then(|v| v.as_i64())
        .unwrap_or(3) as i32;
    let tolerance = t
        .get("touch_tolerance")
        .and_then(|v| v.as_i64())
        .unwrap_or(3) as i32;
    let tap_mode = t
        .get("tap_mode")
        .and_then(|v| v.as_str())
        .unwrap_or("standard");

    let _ = touch.set_mode(MODE_DOUBLETAP, i32::from(dt2w));
    let _ = touch.set_mode(MODE_HTSR, i32::from(sampling == "hz500"));
    let _ = touch.set_mode(MODE_GAME, i32::from(game_en));

    let edge_val = if !edge_en {
        0
    } else {
        match edge_lvl {
            "off" => 0,
            "narrow" => 1,
            "medium" => 2,
            "wide" => 3,
            "gaming_lock" => 4,
            _ => 2,
        }
    };
    let _ = touch.set_mode(MODE_EDGE_FILTER, edge_val);

    let aim_val = if aim_en {
        ((aim_str.clamp(1, 100) + 19) / 20).clamp(1, 5)
    } else {
        0
    };
    let _ = touch.set_mode(MODE_AIM_SENSITIVITY, aim_val);

    let tap_val = match tap_mode {
        "standard" => 0,
        "single_tap" => 1,
        "fast_tap" => 2,
        "precision" => 3,
        _ => 0,
    };
    let _ = touch.set_mode(MODE_TAP_SENSITIVITY, tap_val);
    let _ = touch.set_mode(MODE_UP_THRESHOLD, expert_sens.clamp(1, 5));
    let _ = touch.set_mode(MODE_TOLERANCE, tolerance.clamp(0, 10));

    let _ = (active_en, expert_en, touch::TOUCH_PATH);
}

const CHARGE_CURRENT_PATH: &str = "/sys/class/power_supply/battery/constant_charge_current";
const CHARGE_CTRL_LIMIT_PATH: &str = "/sys/class/power_supply/battery/charge_control_limit";

// Verified peridot Adreno KGSL devfreq nodes (zero force_* flags to avoid active/idle drain!)
const GPU_MIN_FREQ_PATH: &str = "/sys/class/kgsl/kgsl-3d0/devfreq/min_freq";
const GPU_MAX_FREQ_PATH: &str = "/sys/class/kgsl/kgsl-3d0/devfreq/max_freq";
const GPU_DEF_PWRLEVEL_PATH: &str = "/sys/class/kgsl/kgsl-3d0/default_pwrlevel";
const GPU_MIN_FREQ_STOCK: &str = "255000000\n";
const GPU_MAX_FREQ_STOCK: &str = "900000000\n";
const GPU_MIN_FREQ_LOCKED: &str = "684000000\n";
const GPU_MAX_FREQ_LOCKED: &str = "1000000000\n";

fn put_setting(ns: &str, key: &str, val: &str) -> bool {
    Command::new("/system/bin/cmd")
        .args(["settings", "put", ns, key, val])
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status()
        .map(|s| s.success())
        .unwrap_or(false)
}

fn delete_setting(ns: &str, key: &str) {
    let _ = Command::new("/system/bin/cmd")
        .args(["settings", "delete", ns, key])
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status();
}

fn set_power_save_mode(enable: bool) -> bool {
    Command::new("/system/bin/cmd")
        .args(["power", "set-mode", if enable { "1" } else { "0" }])
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status()
        .map(|s| s.success())
        .unwrap_or(false)
}

fn apply_coloros_power_mode_now(profile: &str) -> bool {
    let _ = put_setting("system", "high_performance_mode_on_when_shutdown", "0");
    match profile {
        "battery" => {
            let a = put_setting("system", "high_performance_mode_on", "0");
            let b = put_setting("system", "gt_mode_state_setting", "0");
            let c = set_power_save_mode(true);
            let d = put_setting("global", "low_power", "1");
            a && b && c && d
        }
        "performance" => {
            let a = set_power_save_mode(false);
            let b = put_setting("global", "low_power", "0");
            let c = put_setting("system", "gt_mode_state_setting", "0");
            let d = put_setting("system", "high_performance_mode_on", "1");
            a && b && c && d
        }
        "pro_gamer" => {
            let a = set_power_save_mode(false);
            let b = put_setting("global", "low_power", "0");
            let c = put_setting("system", "high_performance_mode_on", "1");
            let d = put_setting("system", "gt_mode_state_setting", "1");
            a && b && c && d
        }
        _ => {
            let a = set_power_save_mode(false);
            let b = put_setting("global", "low_power", "0");
            let c = put_setting("system", "high_performance_mode_on", "0");
            let d = put_setting("system", "gt_mode_state_setting", "0");
            a && b && c && d
        }
    }
}

fn sync_coloros_power_mode(profile: &str) {
    if let Ok(last) = LAST_COLOROS_PROFILE.lock() {
        if last.as_deref() == Some(profile) {
            return;
        }
    }
    if apply_coloros_power_mode_now(profile) {
        if let Ok(mut last) = LAST_COLOROS_PROFILE.lock() {
            *last = Some(profile.to_string());
        }
    }
}

pub fn sync_coloros_power_mode_force(profile: &str) -> bool {
    let ok = apply_coloros_power_mode_now(profile);
    if ok {
        if let Ok(mut last) = LAST_COLOROS_PROFILE.lock() {
            *last = Some(profile.to_string());
        }
    }
    ok
}

const PLAYSTORE_IDLE_MARKER: &str = "/data/vendor/kave_cosmic/.playstore_idle_tuned";

pub fn restrict_play_store_idle() {
    if std::path::Path::new(PLAYSTORE_IDLE_MARKER).exists() {
        return;
    }
    let a = Command::new("/system/bin/cmd")
        .args(["appops", "set", "com.android.vending", "RUN_ANY_IN_BACKGROUND", "ignore"])
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status()
        .map(|s| s.success())
        .unwrap_or(false);
    let b = Command::new("/system/bin/cmd")
        .args(["appops", "set", "com.android.vending", "WAKE_LOCK", "ignore"])
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status()
        .map(|s| s.success())
        .unwrap_or(false);
    if a && b {
        let _ = std::fs::write(PLAYSTORE_IDLE_MARKER, "1\n");
    }
}

fn apply_refresh_rate(mode: &str, idle_fps_enabled: bool) {
    let key_state = format!("{mode}:{idle_fps_enabled}");
    if let Ok(mut last) = LAST_REFRESH_MODE.lock() {
        if last.as_deref() == Some(key_state.as_str()) {
            return;
        }
        *last = Some(key_state);
    }
    match mode {
        "hz60" => {
            put_setting("secure", "oplus_customize_screen_refresh_rate", "2");
            put_setting("system", "min_refresh_rate", "60.0");
            put_setting("system", "peak_refresh_rate", "60.0");
        }
        "hz90" => {
            put_setting("secure", "oplus_customize_screen_refresh_rate", "3");
            put_setting("system", "min_refresh_rate", "90.0");
            put_setting("system", "peak_refresh_rate", "90.0");
        }
        "hz120" => {
            // Exact b88dc9a gold pipeline: oplus_rr=0, min_refresh_rate=null (28.3ms ColorOS
            // pipelined 120fps choreographer -> 0.00% ring jank), peak_refresh_rate=120.0.
            put_setting("secure", "oplus_customize_screen_refresh_rate", "0");
            delete_setting("system", "min_refresh_rate");
            put_setting("system", "peak_refresh_rate", "120.0");
        }
        _ => {
            // Keep gold 120Hz DisplayManager pipeline (oplus_rr=0, min_refresh_rate=null,
            // peak_refresh_rate=120.0) even when Idle FPS Auto Drop is enabled, because
            // kave-thermalized idle_fps drives 60Hz idle drops directly via SF mode 1035
            // without letting DisplayManager randomly downclock mid-animation.
            put_setting("secure", "oplus_customize_screen_refresh_rate", "0");
            delete_setting("system", "min_refresh_rate");
            put_setting("system", "peak_refresh_rate", "120.0");
        }
    }
}

/// Applies screen-state-aware GPU Freq Lock & Charging Speed (called on config change
/// and on zero-wakeup display ON/OFF transitions).
pub fn apply_screen_dependent(state_val: &serde_json::Value, screen_on: bool) {
    let Some(p) = state_val.get("profiler") else {
        return;
    };
    let profile = p
        .get("profile")
        .and_then(|v| v.as_str())
        .unwrap_or("balanced");
    let gpu_lock = p
        .get("gpu_freq_lock_enabled")
        .and_then(|v| v.as_bool())
        .unwrap_or(false);
    let charging_speed = p
        .get("charging_speed")
        .and_then(|v| v.as_str())
        .unwrap_or("auto");
    let charging_scope = p
        .get("charging_speed_scope")
        .and_then(|v| v.as_str())
        .unwrap_or("screen_off");

    // 1. GPU Freq Lock: ONLY enforce sustained floor when screen is ON;
    //    always keep full 900 MHz burst headroom so ColorOS Recents blur stays <=7ms,
    //    and release floor back to 255 MHz on screen OFF for 0 idle drain!
    if gpu_lock && screen_on {
        write_node(GPU_MAX_FREQ_PATH, GPU_MAX_FREQ_LOCKED);
        write_node(GPU_MIN_FREQ_PATH, GPU_MIN_FREQ_LOCKED);
        write_node(GPU_DEF_PWRLEVEL_PATH, "6\n");
    } else {
        write_node(GPU_MIN_FREQ_PATH, GPU_MIN_FREQ_STOCK);
        write_node(GPU_MAX_FREQ_PATH, GPU_MAX_FREQ_STOCK);
        // Stock default_pwrlevel=10 (255 MHz) matching cool zero-jank b88dc9a baseline.
        write_node(GPU_DEF_PWRLEVEL_PATH, "10\n");
    }

    // 1b. Screen-aware WALT frame-pacing & top-app uclamp:
    //     - Balanced: exact peridot_cos_fix/gpu ui_smoothness.sh values
    //       (0ms WALT hold, top-app uclamp.min=25 on Screen ON -> <1% jank & cool).
    //     - Performance / Pro Gamer: 12-20ms Gold+Prime hold + higher hispeed.
    //     - Screen OFF: reset all holds & uclamp floor to 0 for 0 idle drain.
    if screen_on && matches!(profile, "pro_gamer" | "performance") {
        let hold_us = if profile == "pro_gamer" { "20000\n" } else { "12000\n" };
        write_node("/sys/devices/system/cpu/cpufreq/policy3/walt/down_rate_limit_us", hold_us);
        write_node("/sys/devices/system/cpu/cpufreq/policy7/walt/down_rate_limit_us", hold_us);
        write_node("/sys/devices/system/cpu/cpufreq/policy3/walt/hispeed_load", "60\n");
        write_node("/sys/devices/system/cpu/cpufreq/policy7/walt/hispeed_load", "60\n");
        write_node("/sys/devices/system/cpu/cpufreq/policy3/walt/hispeed_freq", "1900800\n");
        write_node("/sys/devices/system/cpu/cpufreq/policy7/walt/hispeed_freq", "2150400\n");
        write_node(
            "/sys/devices/system/cpu/cpu7/core_ctl/min_cpus",
            if profile == "pro_gamer" { "1\n" } else { "0\n" },
        );
        write_node(
            "/dev/cpuctl/top-app/cpu.uclamp.min",
            if profile == "pro_gamer" { "45\n" } else { "35\n" },
        );
    } else if screen_on && profile == "balanced" {
        write_node("/sys/devices/system/cpu/cpufreq/policy3/walt/down_rate_limit_us", "0\n");
        write_node("/sys/devices/system/cpu/cpufreq/policy7/walt/down_rate_limit_us", "0\n");
        write_node("/sys/devices/system/cpu/cpufreq/policy3/walt/hispeed_load", "85\n");
        write_node("/sys/devices/system/cpu/cpufreq/policy7/walt/hispeed_load", "85\n");
        write_node("/sys/devices/system/cpu/cpufreq/policy3/walt/hispeed_freq", "1190400\n");
        write_node("/sys/devices/system/cpu/cpufreq/policy7/walt/hispeed_freq", "1459200\n");
        write_node("/sys/devices/system/cpu/cpu7/core_ctl/min_cpus", "0\n");
        write_node("/dev/cpuctl/top-app/cpu.uclamp.min", "25\n");
    } else {
        write_node("/sys/devices/system/cpu/cpufreq/policy3/walt/down_rate_limit_us", "0\n");
        write_node("/sys/devices/system/cpu/cpufreq/policy7/walt/down_rate_limit_us", "0\n");
        write_node("/sys/devices/system/cpu/cpufreq/policy3/walt/hispeed_load", "85\n");
        write_node("/sys/devices/system/cpu/cpufreq/policy7/walt/hispeed_load", "85\n");
        write_node("/sys/devices/system/cpu/cpufreq/policy3/walt/hispeed_freq", "1190400\n");
        write_node("/sys/devices/system/cpu/cpufreq/policy7/walt/hispeed_freq", "1459200\n");
        write_node("/sys/devices/system/cpu/cpu7/core_ctl/min_cpus", "0\n");
        write_node("/dev/cpuctl/top-app/cpu.uclamp.min", "0\n");
    }

    // 2. Charging Control Speed (event-driven via cosmic-disp-mon, 0 wakeups):
    // - Auto:          Screen ON = 15W, Screen OFF = MAX
    // - 18W:           18W (both ON & OFF)
    // - 33W / MAX:     if scope == "screen_off" -> Screen ON = 18W, Screen OFF = 33W/MAX
    //                  if scope == "both"       -> 33W/MAX (both ON & OFF)
    let effective_speed = match (charging_speed, charging_scope, screen_on) {
        ("auto", _, true) => "15w",
        ("auto", _, false) => "max",
        ("33w" | "normal_33w", "screen_off", true) => "18w",
        ("max" | "fast_67w" | "max_90w", "screen_off", true) => "18w",
        (s, _, _) => s,
    };
    let _ = fs::create_dir_all(STATE_DIR);
    write_node(CHARGING_OVERRIDE_CONF, "1\n");
    match effective_speed {
        "15w" => {
            write_node(CHARGE_CTRL_LIMIT_PATH, "0\n");
            write_node(CHARGE_CURRENT_PATH, "4200000\n");
        }
        "18w" | "slow_18w" => {
            write_node(CHARGE_CTRL_LIMIT_PATH, "0\n");
            write_node(CHARGE_CURRENT_PATH, "5200000\n");
        }
        "33w" | "normal_33w" => {
            write_node(CHARGE_CTRL_LIMIT_PATH, "0\n");
            write_node(CHARGE_CURRENT_PATH, "9000000\n");
        }
        _ => {
            write_node(CHARGE_CTRL_LIMIT_PATH, "0\n");
            write_node(CHARGE_CURRENT_PATH, "16000000\n");
        }
    }
}

pub fn apply_profiler_json(state_val: &serde_json::Value) {
    let Some(p) = state_val.get("profiler") else {
        return;
    };
    let profile = p
        .get("profile")
        .and_then(|v| v.as_str())
        .unwrap_or("balanced");
    let cpu_boost = p
        .get("cpu_boost_enabled")
        .and_then(|v| v.as_bool())
        .unwrap_or(false);
    let idle_fps_enabled = p
        .get("idle_fps_enabled")
        .and_then(|v| v.as_bool())
        .unwrap_or(true);
    let idle_fps_timeout_ms = p
        .get("idle_fps_timeout_ms")
        .and_then(|v| v.as_u64())
        .unwrap_or(1500)
        .clamp(500, 30000);
    let refresh_rate_mode = p
        .get("refresh_rate_mode")
        .and_then(|v| v.as_str())
        .unwrap_or("auto");

    // 1. Sync ColorOS native power mode (triggers kave-thermalized ColorOsModeWatcher!)
    sync_coloros_power_mode(profile);
    if matches!(profile, "performance" | "pro_gamer") {
        // Clear any stale kernel cpu_limits cap left over from cooler profiles.
        for cpu in ["cpu0", "cpu3", "cpu7"] {
            write_node(
                "/sys/class/thermal/thermal_message/cpu_limits",
                &format!("{cpu} 2147483647"),
            );
        }
    }

    // 2. Refresh Rate Lock
    apply_refresh_rate(refresh_rate_mode, idle_fps_enabled);

    // 3. Screen-aware GPU Freq Lock & Charging Speed
    apply_screen_dependent(state_val, crate::display_mon::is_screen_on());

    // 4. WALT & uclamp scheduling tuning (matches peridot_cos_fix/gpu ui_smoothness.sh)
    write_node("/dev/cpuctl/background/cpu.uclamp.max", "max\n");
    write_node("/dev/cpuctl/system-background/cpu.uclamp.max", "max\n");
    write_node("/dev/cpuset/system-background/cpus", "0-7\n");
    write_node("/proc/sys/vm/page-cluster", "0\n");
    match (profile, cpu_boost) {
        ("pro_gamer", _) => {
            write_node("/dev/cpuctl/top-app/cpu.uclamp.latency_sensitive", "1\n");
            write_node("/dev/cpuctl/foreground/cpu.uclamp.latency_sensitive", "1\n");
            write_node("/dev/cpuctl/foreground/cpu.uclamp.min", "25\n");
            write_node("/proc/sys/walt/sched_upmigrate", "50 65 80\n");
            write_node("/proc/sys/walt/sched_downmigrate", "35 50 65\n");
            write_node("/proc/sys/walt/sched_conservative_pl", "0\n");
        }
        ("performance", _) | (_, true) => {
            write_node("/dev/cpuctl/top-app/cpu.uclamp.latency_sensitive", "1\n");
            write_node("/dev/cpuctl/foreground/cpu.uclamp.latency_sensitive", "1\n");
            write_node("/dev/cpuctl/foreground/cpu.uclamp.min", "15\n");
            write_node("/proc/sys/walt/sched_upmigrate", "58 72 88\n");
            write_node("/proc/sys/walt/sched_downmigrate", "42 58 75\n");
            write_node("/proc/sys/walt/sched_conservative_pl", "0\n");
        }
        ("battery", false) => {
            write_node("/dev/cpuctl/top-app/cpu.uclamp.latency_sensitive", "0\n");
            write_node("/dev/cpuctl/foreground/cpu.uclamp.latency_sensitive", "0\n");
            write_node("/dev/cpuctl/foreground/cpu.uclamp.min", "0\n");
            write_node("/dev/cpuctl/background/cpu.uclamp.max", "25\n");
            write_node("/proc/sys/walt/sched_upmigrate", "80 90 95\n");
            write_node("/proc/sys/walt/sched_downmigrate", "65 75 85\n");
            write_node("/proc/sys/walt/sched_conservative_pl", "1\n");
        }
        _ => {
            // Exact peridot_cos_fix/gpu ui_smoothness.sh WALT/uclamp (0.26% jank, cool 0ms hold)
            write_node("/dev/cpuctl/top-app/cpu.uclamp.latency_sensitive", "1\n");
            write_node("/dev/cpuctl/foreground/cpu.uclamp.latency_sensitive", "1\n");
            write_node("/dev/cpuctl/foreground/cpu.uclamp.min", "15\n");
            write_node("/proc/sys/walt/sched_upmigrate", "60 75 95\n");
            write_node("/proc/sys/walt/sched_downmigrate", "45 60 85\n");
            write_node("/proc/sys/walt/sched_conservative_pl", "0\n");
        }
    }

    // 5. Write runtime config atomically for kave-thermalized (idle_fps.rs watches via inotify!)
    let _ = fs::create_dir_all(STATE_DIR);
    let _ = write_atomic(
        IDLE_FPS_CONF,
        &format!(
            "enabled={}\ntimeout_ms={}\nrefresh_rate={}\n",
            u8::from(idle_fps_enabled),
            idle_fps_timeout_ms,
            refresh_rate_mode
        ),
    );
    let _ = FREEZER_CONF;
}

pub fn read_freezer_whitelist() -> String {
    fs::read_to_string(FREEZER_WHITELIST_PATH).unwrap_or_default()
}

pub fn write_freezer_whitelist(entries: &str) -> i32 {
    if let Some(parent) = Path::new(FREEZER_WHITELIST_PATH).parent() {
        let _ = fs::create_dir_all(parent);
    }
    if write_atomic(FREEZER_WHITELIST_PATH, entries).is_ok() {
        0
    } else {
        -1
    }
}

pub fn persist_state(json: &str) {
    let _ = fs::create_dir_all(STATE_DIR);
    let _ = write_atomic(STATE_FILE, json);
}

pub fn load_persisted_state() -> Option<String> {
    fs::read_to_string(STATE_FILE).ok()
}
