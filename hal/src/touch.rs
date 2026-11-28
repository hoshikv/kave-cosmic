use std::ffi::CString;
use std::os::fd::RawFd;
use std::sync::Mutex;

pub const TOUCH_PATH: &str = "/dev/xiaomi-touch";
pub const TOUCH_ID_IOCTL: libc::c_int = 0x4000_5403;
pub const TOUCH_IOCTL: libc::c_int = 0xc208_5400u32 as libc::c_int;
pub const DATA_SIZE: usize = 512;

// Xiaomi touch_mode_type constants (supported on peridot touch_id 0)
pub const MODE_GAME: u16 = 0;
pub const MODE_UP_THRESHOLD: u16 = 2; // Sensitivity / response
pub const MODE_TOLERANCE: u16 = 3;
pub const MODE_AIM_SENSITIVITY: u16 = 4;
pub const MODE_TAP_SENSITIVITY: u16 = 5;
pub const MODE_EDGE_FILTER: u16 = 7;
pub const MODE_DOUBLETAP: u16 = 14;
pub const MODE_HTSR: u16 = 202; // 1 = 500Hz, 0 = 250Hz/240Hz

#[repr(C)]
#[derive(Clone)]
pub struct CommonData {
    pub id: u8,
    pub cmd: u8,
    pub mode: u16,
    pub len: u16,
    pub pad: u16,
    pub data: [u8; DATA_SIZE],
}

impl Default for CommonData {
    fn default() -> Self {
        Self {
            id: 0,
            cmd: 0,
            mode: 0,
            len: 0,
            pad: 0,
            data: [0; DATA_SIZE],
        }
    }
}

pub struct TouchDriver {
    fd: Mutex<Option<RawFd>>,
}

impl TouchDriver {
    pub fn new() -> Self {
        Self {
            fd: Mutex::new(None),
        }
    }

    fn ensure_fd(&self) -> Option<RawFd> {
        let mut guard = self.fd.lock().ok()?;
        if let Some(fd) = *guard {
            return Some(fd);
        }
        let path = CString::new(TOUCH_PATH).ok()?;
        let fd = unsafe { libc::open(path.as_ptr(), libc::O_RDWR | libc::O_CLOEXEC) };
        if fd < 0 {
            return None;
        }
        let _ = unsafe { libc::ioctl(fd, TOUCH_ID_IOCTL, 0i32) };
        *guard = Some(fd);
        Some(fd)
    }

    pub fn is_available(&self) -> bool {
        self.ensure_fd().is_some()
    }

    pub fn set_mode(&self, mode: u16, value: i32) -> bool {
        let Some(fd) = self.ensure_fd() else {
            return false;
        };
        let mut data = CommonData::default();
        data.id = 0;
        data.cmd = 0; // SET_CUR_VALUE
        data.mode = mode;
        data.len = 1;
        data.data[0] = (value.clamp(0, 255)) as u8;
        let rc = unsafe { libc::ioctl(fd, TOUCH_IOCTL, &mut data as *mut CommonData) };
        if rc == 0 {
            return true;
        }
        // If the panel fd went stale after a display/touch reset, drop & reopen once.
        if let Ok(mut guard) = self.fd.lock() {
            if let Some(old_fd) = guard.take() {
                unsafe { libc::close(old_fd) };
            }
        }
        let Some(new_fd) = self.ensure_fd() else {
            return false;
        };
        unsafe { libc::ioctl(new_fd, TOUCH_IOCTL, &mut data as *mut CommonData) == 0 }
    }
}

impl Drop for TouchDriver {
    fn drop(&mut self) {
        if let Ok(mut guard) = self.fd.lock() {
            if let Some(fd) = guard.take() {
                unsafe { libc::close(fd) };
            }
        }
    }
}
