mod display_mon;
mod system_ctrl;
mod touch;

use std::ffi::{CStr, CString, c_char, c_int, c_void};
use std::ptr;
use std::sync::{Mutex, OnceLock};

use serde_json::{Value, json};
use touch::TouchDriver;

const SERVICE_NAME: &str = "vendor.hoshikv.cosmic.ICosmic/default";
const DESCRIPTOR: &str = "vendor.hoshikv.cosmic.ICosmic";
const INTERFACE_VERSION: i32 = 1;

const TX_GET_STATE_JSON: u32 = 1;
const TX_APPLY_ACTION_JSON: u32 = 2;
const TX_GET_TELEMETRY_JSON: u32 = 3;
const TX_GET_FREEZER_WHITELIST: u32 = 4;
const TX_SET_FREEZER_WHITELIST: u32 = 5;
const TX_GET_INTERFACE_VERSION: u32 = 0x00ff_ffff;

const STATUS_OK: i32 = 0;
const STATUS_UNKNOWN_TRANSACTION: i32 = -22;
const RTLD_NOW: c_int = 2;

#[repr(C)]
struct AIBinder {
    _private: [u8; 0],
}
#[repr(C)]
struct AIBinder_Class {
    _private: [u8; 0],
}
#[repr(C)]
struct AParcel {
    _private: [u8; 0],
}

type OnCreate = unsafe extern "C" fn(*mut c_void) -> *mut c_void;
type OnDestroy = unsafe extern "C" fn(*mut c_void);
type OnTransact = unsafe extern "C" fn(*mut AIBinder, u32, *const AParcel, *mut AParcel) -> i32;
type StringAllocator = unsafe extern "C" fn(*mut c_void, i32, *mut *mut c_char) -> bool;

type FnClassDefine = unsafe extern "C" fn(
    *const c_char,
    OnCreate,
    OnDestroy,
    OnTransact,
) -> *mut AIBinder_Class;
type FnBinderNew = unsafe extern "C" fn(*const AIBinder_Class, *mut c_void) -> *mut AIBinder;
type FnBinderDecStrong = unsafe extern "C" fn(*mut AIBinder);
type FnWriteInt32 = unsafe extern "C" fn(*mut AParcel, i32) -> i32;
type FnWriteString = unsafe extern "C" fn(*mut AParcel, *const c_char, i32) -> i32;
type FnReadString = unsafe extern "C" fn(*const AParcel, *mut c_void, StringAllocator) -> i32;
type FnSetMaxThreads = unsafe extern "C" fn(u32) -> bool;
type FnStartPool = unsafe extern "C" fn();
type FnJoinPool = unsafe extern "C" fn();
type FnAddService = unsafe extern "C" fn(*mut AIBinder, *const c_char) -> i32;

struct BinderApi {
    class_define: FnClassDefine,
    binder_new: FnBinderNew,
    binder_dec_strong: FnBinderDecStrong,
    write_i32: FnWriteInt32,
    write_str: FnWriteString,
    read_str: FnReadString,
    set_max_threads: FnSetMaxThreads,
    start_pool: FnStartPool,
    join_pool: FnJoinPool,
    add_service: FnAddService,
}

unsafe impl Send for BinderApi {}
unsafe impl Sync for BinderApi {}

static BINDER: OnceLock<BinderApi> = OnceLock::new();

unsafe fn load_sym<T: Copy>(handle: *mut c_void, name: &CStr) -> Option<T> {
    let p = unsafe { libc::dlsym(handle, name.as_ptr()) };
    if p.is_null() {
        None
    } else {
        Some(unsafe { std::mem::transmute_copy(&p) })
    }
}

fn init_binder_api() -> Option<&'static BinderApi> {
    if let Some(api) = BINDER.get() {
        return Some(api);
    }
    let handle = unsafe { libc::dlopen(c"libbinder_ndk.so".as_ptr(), RTLD_NOW) };
    if handle.is_null() {
        return None;
    }
    let api = unsafe {
        BinderApi {
            class_define: load_sym(handle, c"AIBinder_Class_define")?,
            binder_new: load_sym(handle, c"AIBinder_new")?,
            binder_dec_strong: load_sym(handle, c"AIBinder_decStrong")?,
            write_i32: load_sym(handle, c"AParcel_writeInt32")?,
            write_str: load_sym(handle, c"AParcel_writeString")?,
            read_str: load_sym(handle, c"AParcel_readString")?,
            set_max_threads: load_sym(handle, c"ABinderProcess_setThreadPoolMaxThreadCount")?,
            start_pool: load_sym(handle, c"ABinderProcess_startThreadPool")?,
            join_pool: load_sym(handle, c"ABinderProcess_joinThreadPool")?,
            add_service: load_sym(handle, c"AServiceManager_addService")?,
        }
    };
    let _ = BINDER.set(api);
    BINDER.get()
}

unsafe extern "C" fn vec_string_allocator(
    data: *mut c_void,
    length: i32,
    out_buf: *mut *mut c_char,
) -> bool {
    if data.is_null() || out_buf.is_null() || length < 0 {
        return false;
    }
    let vec = unsafe { &mut *(data as *mut Vec<u8>) };
    vec.resize(length as usize, 0);
    unsafe {
        *out_buf = vec.as_mut_ptr() as *mut c_char;
    }
    true
}

unsafe fn read_parcel_string(api: &BinderApi, parcel: *const AParcel) -> Option<String> {
    let mut buf: Vec<u8> = Vec::new();
    let rc = unsafe {
        (api.read_str)(
            parcel,
            &mut buf as *mut Vec<u8> as *mut c_void,
            vec_string_allocator,
        )
    };
    if rc != STATUS_OK {
        return None;
    }
    if buf.last() == Some(&0) {
        buf.pop();
    }
    String::from_utf8(buf).ok()
}

unsafe fn write_ok_string(api: &BinderApi, reply: *mut AParcel, s: &str) -> i32 {
    let rc = unsafe { (api.write_i32)(reply, 0) };
    if rc != STATUS_OK {
        return rc;
    }
    unsafe { (api.write_str)(reply, s.as_ptr() as *const c_char, s.len() as i32) }
}

struct HalRuntime {
    state: Value,
    touch: TouchDriver,
}

impl HalRuntime {
    fn new() -> Self {
        let touch = TouchDriver::new();
        let mut state = system_ctrl::load_persisted_state()
            .and_then(|s| serde_json::from_str::<Value>(&s).ok())
            .unwrap_or_else(default_state_json);
        // Always boot into Balanced profile (no stale Performance/Pro Gamer across reboots).
        if let Some(prof) = state.get_mut("profiler").and_then(|v| v.as_object_mut()) {
            prof.insert("profile".to_string(), Value::String("balanced".to_string()));
            prof.insert("cpu_boost_enabled".to_string(), Value::Bool(false));
            prof.insert("gpu_freq_lock_enabled".to_string(), Value::Bool(false));
        }
        if let Ok(serialized) = serde_json::to_string(&state) {
            system_ctrl::persist_state(&serialized);
        }
        system_ctrl::apply_touch_json(&touch, &state);
        system_ctrl::apply_profiler_json(&state);
        Self { state, touch }
    }
}

fn default_state_json() -> Value {
    json!({
        "touch": {
            "double_tap_to_wake": true,
            "pocket_mistouch_guard": true,
            "sampling_rate": "hz240",
            "tap_mode": "standard",
            "edge_filter_enabled": true,
            "edge_filter_level": "medium",
            "touch_aim_enabled": false,
            "touch_aim_strength": 55,
            "touch_game_enabled": false,
            "touch_active_enabled": false,
            "touch_expert_enabled": false,
            "touch_expert_preset": "balanced",
            "expert_response": 3,
            "expert_sensitivity": 3,
            "expert_stability": 3,
            "touch_tolerance": 3
        },
        "profiler": {
            "profile": "balanced",
            "profiler_enabled": false,
            "fps_overlay_enabled": false,
            "touch_latency_overlay_enabled": false,
            "thermal_power_overlay_enabled": false,
            "cpu_boost_enabled": false,
            "gpu_freq_lock_enabled": false,
            "thermal_override_enabled": false,
            "thermal_ceiling": "standard46",
            "bypass_charging_enabled": false,
            "refresh_rate_mode": "auto",
            "thermal_sconfig": 0,
            "idle_fps_enabled": true,
            "idle_fps_timeout_ms": 1500,
            "ram_tuning_enabled": true,
            "freezer_enabled": true,
            "freezer_grace_secs": 15
        },
        "backend_mode": "aidl_hal",
        "revision": 1
    })
}

static RUNTIME: OnceLock<Mutex<HalRuntime>> = OnceLock::new();

fn runtime() -> &'static Mutex<HalRuntime> {
    RUNTIME.get_or_init(|| Mutex::new(HalRuntime::new()))
}

unsafe extern "C" fn on_create(_args: *mut c_void) -> *mut c_void {
    ptr::null_mut()
}

unsafe extern "C" fn on_destroy(_user: *mut c_void) {}

unsafe extern "C" fn on_transact(
    _binder: *mut AIBinder,
    code: u32,
    data: *const AParcel,
    reply: *mut AParcel,
) -> i32 {
    let Some(api) = BINDER.get() else {
        return STATUS_UNKNOWN_TRANSACTION;
    };

    match code {
        TX_GET_STATE_JSON => {
            let guard = runtime().lock().expect("hal lock");
            let text = serde_json::to_string(&guard.state).unwrap_or_else(|_| "{}".to_string());
            unsafe { write_ok_string(api, reply, &text) }
        }
        TX_APPLY_ACTION_JSON => {
            let incoming = unsafe { read_parcel_string(api, data) }.unwrap_or_default();
            let mut guard = runtime().lock().expect("hal lock");
            if let Ok(mut new_state) = serde_json::from_str::<Value>(&incoming) {
                if let Some(obj) = new_state.as_object_mut() {
                    obj.insert("backend_mode".to_string(), Value::String("aidl_hal".to_string()));
                }
                let prev_touch = guard.state.get("touch").cloned();
                let next_touch = new_state.get("touch").cloned();
                let prev_prof = guard.state.get("profiler").cloned();
                let next_prof = new_state.get("profiler").cloned();
                guard.state = new_state;
                if prev_touch != next_touch {
                    system_ctrl::apply_touch_json(&guard.touch, &guard.state);
                }
                if prev_prof != next_prof {
                    system_ctrl::apply_profiler_json(&guard.state);
                }
                if let Ok(serialized) = serde_json::to_string(&guard.state) {
                    system_ctrl::persist_state(&serialized);
                    return unsafe { write_ok_string(api, reply, &serialized) };
                }
            }
            let text = serde_json::to_string(&guard.state).unwrap_or_else(|_| "{}".to_string());
            unsafe { write_ok_string(api, reply, &text) }
        }
        TX_GET_TELEMETRY_JSON => {
            let guard = runtime().lock().expect("hal lock");
            let snap = system_ctrl::read_telemetry(&guard.touch);
            let text = serde_json::to_string(&snap).unwrap_or_else(|_| "{}".to_string());
            unsafe { write_ok_string(api, reply, &text) }
        }
        TX_GET_FREEZER_WHITELIST => {
            let wl = system_ctrl::read_freezer_whitelist();
            unsafe { write_ok_string(api, reply, &wl) }
        }
        TX_SET_FREEZER_WHITELIST => {
            let entries = unsafe { read_parcel_string(api, data) }.unwrap_or_default();
            let code = system_ctrl::write_freezer_whitelist(&entries);
            let rc = unsafe { (api.write_i32)(reply, 0) };
            if rc != STATUS_OK {
                return rc;
            }
            unsafe { (api.write_i32)(reply, code) }
        }
        TX_GET_INTERFACE_VERSION => {
            let rc = unsafe { (api.write_i32)(reply, 0) };
            if rc != STATUS_OK {
                return rc;
            }
            unsafe { (api.write_i32)(reply, INTERFACE_VERSION) }
        }
        _ => STATUS_UNKNOWN_TRANSACTION,
    }
}

fn main() {
    let _ = runtime();
    // Zero-wakeup display power event monitor:
    // - Screen OFF: releases GPU freq lock (255MHz) & applies screen_off charging speed
    // - Screen ON: restores GPU freq lock (if enabled) & respects charging scope
    display_mon::spawn(|screen_on| {
        if let Ok(guard) = runtime().lock() {
            system_ctrl::apply_screen_dependent(&guard.state, screen_on);
        }
    });
    // Ensure DT2W (default ON) & boot touch state are applied even if /dev/xiaomi-touch
    // comes up slightly after HAL startup during early boot.
    std::thread::spawn(|| {
        for _ in 0..10 {
            if let Ok(guard) = runtime().lock() {
                if guard.touch.is_available() {
                    system_ctrl::apply_touch_json(&guard.touch, &guard.state);
                    break;
                }
            }
            std::thread::sleep(std::time::Duration::from_secs(1));
        }
    });
    // Re-sync ColorOS power mode once SettingsService is up after boot so stale
    // high_performance_mode_on / gt_mode_state_setting never pulls profile back to Performance.
    std::thread::spawn(|| {
        for _ in 0..30 {
            let boot_done = std::process::Command::new("/system/bin/getprop")
                .arg("sys.boot_completed")
                .output()
                .ok()
                .and_then(|o| String::from_utf8(o.stdout).ok())
                .map(|s| s.trim() == "1")
                .unwrap_or(false);
            if boot_done {
                let profile = runtime()
                    .lock()
                    .ok()
                    .and_then(|g| {
                        g.state
                            .get("profiler")
                            .and_then(|p| p.get("profile"))
                            .and_then(|v| v.as_str())
                            .map(|s| s.to_string())
                    })
                    .unwrap_or_else(|| "balanced".to_string());
                if system_ctrl::sync_coloros_power_mode_force(&profile) {
                    system_ctrl::restrict_play_store_idle();
                    break;
                }
            }
            std::thread::sleep(std::time::Duration::from_secs(2));
        }
    });
    let Some(api) = init_binder_api() else {
        eprintln!("kave-cosmic-hal: failed to load libbinder_ndk.so");
        return;
    };

    unsafe {
        (api.set_max_threads)(4);
        (api.start_pool)();

        let desc = CString::new(DESCRIPTOR).expect("descriptor");
        let clazz = (api.class_define)(desc.as_ptr(), on_create, on_destroy, on_transact);
        if clazz.is_null() {
            eprintln!("kave-cosmic-hal: AIBinder_Class_define failed");
            return;
        }
        let binder = (api.binder_new)(clazz, ptr::null_mut());
        if binder.is_null() {
            eprintln!("kave-cosmic-hal: AIBinder_new failed");
            return;
        }
        let svc = CString::new(SERVICE_NAME).expect("service name");
        let rc = (api.add_service)(binder, svc.as_ptr());
        (api.binder_dec_strong)(binder);
        if rc != STATUS_OK {
            eprintln!("kave-cosmic-hal: AServiceManager_addService failed rc={rc}");
            return;
        }
        eprintln!("kave-cosmic-hal: registered {SERVICE_NAME}");
        (api.join_pool)();
    }
}
