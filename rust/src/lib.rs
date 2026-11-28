pub mod backend;
pub mod state;

use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::sync::{Mutex, OnceLock};

use backend::{CosmicHardwareBackend, HardwareBackend};
use state::{CosmicAction, CosmicState};

struct CoreRuntime {
    state: CosmicState,
    backend: Box<dyn HardwareBackend>,
}

impl CoreRuntime {
    fn new() -> Self {
        let backend: Box<dyn HardwareBackend> = Box::new(CosmicHardwareBackend);
        let mut state = backend.load_initial().unwrap_or_default();
        state.backend_mode = backend.detect_mode().to_string();
        Self { state, backend }
    }
}

static RUNTIME: OnceLock<Mutex<CoreRuntime>> = OnceLock::new();

fn runtime() -> &'static Mutex<CoreRuntime> {
    RUNTIME.get_or_init(|| Mutex::new(CoreRuntime::new()))
}

fn to_c_string(s: String) -> *mut c_char {
    CString::new(s)
        .unwrap_or_else(|_| CString::new("{}").expect("static json"))
        .into_raw()
}

#[no_mangle]
pub extern "C" fn cosmic_version() -> *mut c_char {
    to_c_string(env!("CARGO_PKG_VERSION").to_string())
}

#[no_mangle]
pub extern "C" fn cosmic_get_state_json() -> *mut c_char {
    let guard = runtime().lock().expect("cosmic runtime lock");
    let json = serde_json::to_string(&guard.state).unwrap_or_else(|_| "{}".to_string());
    to_c_string(json)
}

#[no_mangle]
pub extern "C" fn cosmic_get_telemetry_json() -> *mut c_char {
    let guard = runtime().lock().expect("cosmic runtime lock");
    let snap = guard.backend.read_telemetry();
    let json = serde_json::to_string(&snap).unwrap_or_else(|_| "{}".to_string());
    to_c_string(json)
}

/// # Safety
/// `action_json` must be a valid NUL-terminated UTF-8 C string pointer.
#[no_mangle]
pub unsafe extern "C" fn cosmic_apply_action_json(action_json: *const c_char) -> *mut c_char {
    if action_json.is_null() {
        return cosmic_get_state_json();
    }
    let raw = match CStr::from_ptr(action_json).to_str() {
        Ok(s) => s,
        Err(_) => return cosmic_get_state_json(),
    };

    let mut guard = runtime().lock().expect("cosmic runtime lock");
    if let Ok(action) = serde_json::from_str::<CosmicAction>(raw) {
        guard.state.apply(action.clone());
        let mode = guard.backend.sync(&guard.state, &action);
        guard.state.backend_mode = mode.to_string();
    }
    let json = serde_json::to_string(&guard.state).unwrap_or_else(|_| "{}".to_string());
    to_c_string(json)
}

/// # Safety
/// `ptr` must be a pointer returned by one of the `cosmic_*` functions, and
/// must not be freed more than once.
#[no_mangle]
pub unsafe extern "C" fn cosmic_free_string(ptr: *mut c_char) {
    if !ptr.is_null() {
        drop(CString::from_raw(ptr));
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::state::{EdgeFilterLevel, PerformanceProfile, TouchSamplingRate};

    #[test]
    fn pro_gamer_profile_syncs_touch_and_profiler() {
        let mut s = CosmicState::default();
        s.apply(CosmicAction::SetPerformanceProfile {
            value: PerformanceProfile::ProGamer,
        });
        assert_eq!(s.touch.sampling_rate, TouchSamplingRate::Hz500);
        assert_eq!(s.profiler.thermal_sconfig, 50);
        assert!(s.touch.touch_game_enabled);
        assert!(s.touch.touch_active_enabled);
        assert!(s.profiler.cpu_boost_enabled);
        assert!(s.profiler.gpu_freq_lock_enabled);
    }

    #[test]
    fn edge_filter_level_off_disables_flag() {
        let mut s = CosmicState::default();
        s.apply(CosmicAction::SetEdgeFilterLevel {
            value: EdgeFilterLevel::Off,
        });
        assert!(!s.touch.edge_filter_enabled);
        s.apply(CosmicAction::SetEdgeFilterEnabled { value: true });
        assert!(s.touch.edge_filter_enabled);
        assert_eq!(s.touch.edge_filter_level, EdgeFilterLevel::Medium);
    }

    #[test]
    fn ffi_roundtrip_updates_state() {
        let action = CString::new(r#"{"type":"set_sampling_rate","value":"hz500"}"#).unwrap();
        unsafe {
            let res = cosmic_apply_action_json(action.as_ptr());
            let parsed: CosmicState =
                serde_json::from_str(CStr::from_ptr(res).to_str().unwrap()).unwrap();
            assert_eq!(parsed.touch.sampling_rate, TouchSamplingRate::Hz500);
            cosmic_free_string(res);
        }
    }
}
