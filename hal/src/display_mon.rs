use std::ffi::{CStr, c_char, c_int, c_short, c_ulong, c_void};
use std::fs;
use std::sync::atomic::{AtomicBool, Ordering};
use std::thread;
use std::time::Duration;

const DISP_FEATURE_DEVICE: &CStr = c"/dev/mi_display/disp_feature";
const MI_DISP_PRIMARY: u32 = 0;
const MI_DISP_EVENT_POWER: u32 = 0;
const MI_DISP_POWER_ON: i32 = 0;
const MI_DISP_IOCTL_REGISTER_EVENT: c_ulong = 0x400c_4407;
const BRIGHTNESS_PATH: &str = "/sys/class/backlight/panel0-backlight/brightness";

const O_RDWR: c_int = 2;
const O_CLOEXEC: c_int = 0o2000000;
const POLLIN: c_short = 0x0001;
const POLLERR: c_short = 0x0008;
const POLLHUP: c_short = 0x0010;

#[repr(C)]
struct PollFd {
    fd: c_int,
    events: c_short,
    revents: c_short,
}

#[repr(C)]
struct DispEventReq {
    flag: u32,
    disp_id: u32,
    event_type: u32,
}

#[repr(C)]
struct DispEventHeader {
    disp_id: i32,
    event_type: u32,
    length: u32,
}

unsafe extern "C" {
    fn open(path: *const c_char, oflag: c_int, ...) -> c_int;
    fn close(fd: c_int) -> c_int;
    fn read(fd: c_int, buf: *mut c_void, count: usize) -> isize;
    fn ioctl(fd: c_int, request: c_int, ...) -> c_int;
    fn poll(fds: *mut PollFd, nfds: c_ulong, timeout: c_int) -> c_int;
}

static SCREEN_ON: AtomicBool = AtomicBool::new(true);

pub fn is_screen_on() -> bool {
    SCREEN_ON.load(Ordering::Acquire)
}

fn probe_initial_screen_on() -> bool {
    fs::read_to_string(BRIGHTNESS_PATH)
        .ok()
        .and_then(|v| v.trim().parse::<u32>().ok())
        .map(|b| b > 0)
        .unwrap_or(true)
}

/// Spawns a zero-wakeup display power event monitor using `/dev/mi_display/disp_feature`.
/// Blocks indefinitely in kernel `poll(-1)` with 0% CPU and 0 wakeups when display state is steady.
pub fn spawn<F>(on_power_change: F)
where
    F: Fn(bool) + Send + 'static,
{
    let initial = probe_initial_screen_on();
    SCREEN_ON.store(initial, Ordering::Release);

    let _ = thread::Builder::new()
        .name("cosmic-disp-mon".into())
        .spawn(move || {
            let fd = unsafe { open(DISP_FEATURE_DEVICE.as_ptr(), O_RDWR | O_CLOEXEC) };
            if fd < 0 {
                return;
            }
            let req = DispEventReq {
                flag: 0,
                disp_id: MI_DISP_PRIMARY,
                event_type: MI_DISP_EVENT_POWER,
            };
            if unsafe { ioctl(fd, MI_DISP_IOCTL_REGISTER_EVENT as c_int, &req) } < 0 {
                unsafe { close(fd) };
                return;
            }

            let mut pfd = PollFd {
                fd,
                events: POLLIN,
                revents: 0,
            };
            let header_size = std::mem::size_of::<DispEventHeader>();

            loop {
                pfd.revents = 0;
                // Block indefinitely in kernel until real display power transition
                let rc = unsafe { poll(&mut pfd, 1, -1) };
                if rc <= 0 {
                    continue;
                }
                if (pfd.revents & (POLLERR | POLLHUP)) != 0 {
                    thread::sleep(Duration::from_millis(500));
                    continue;
                }
                if (pfd.revents & POLLIN) == 0 {
                    thread::sleep(Duration::from_millis(50));
                    continue;
                }

                let mut buf = [0u8; 256];
                let got = unsafe { read(fd, buf.as_mut_ptr() as *mut c_void, buf.len()) };
                if got < (header_size + 4) as isize {
                    continue;
                }

                let event_type = u32::from_ne_bytes([buf[4], buf[5], buf[6], buf[7]]);
                let total_len = u32::from_ne_bytes([buf[8], buf[9], buf[10], buf[11]]) as usize;
                if total_len < header_size + 4 || total_len > buf.len() {
                    continue;
                }
                if (got as usize) < total_len {
                    let rem = total_len - (got as usize);
                    let more = unsafe {
                        read(
                            fd,
                            buf.as_mut_ptr().add(got as usize) as *mut c_void,
                            rem,
                        )
                    };
                    if more < rem as isize {
                        continue;
                    }
                }
                if event_type != MI_DISP_EVENT_POWER {
                    continue;
                }
                let power_state = i32::from_ne_bytes([buf[12], buf[13], buf[14], buf[15]]);
                let now_on = power_state == MI_DISP_POWER_ON;
                let prev = SCREEN_ON.swap(now_on, Ordering::AcqRel);
                if prev != now_on {
                    on_power_change(now_on);
                }
            }
        });
}
