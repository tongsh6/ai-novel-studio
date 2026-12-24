//! OS process ownership, independent of databases and acceptance scenarios.
//! Windows: an unnamed non-inheritable Job with KILL_ON_JOB_CLOSE. A
//! bootstrap waits for assignment before it can start the real command.
//! Unix: a dedicated process group, with bounded whole-group termination.
use std::ffi::{OsStr, OsString};
use std::io;
use std::process::{Child, Command, ExitStatus};
use std::time::{Duration, Instant};

pub struct OwnedProcess {
    child: Option<Child>,
    status: Option<ExitStatus>,
    #[cfg(unix)]
    pid: u32,
    #[cfg(unix)]
    parent_watched: bool,

    #[cfg(windows)]
    job: windows::Job,
    // Keep the event alive until the bootstrap has opened it.
    #[cfg(windows)]
    _gate: std::os::windows::io::OwnedHandle,
    drained: bool,
}

impl OwnedProcess {
    pub fn spawn(
        program: &OsStr,
        args: &[OsString],
        configure: impl FnOnce(&mut Command),
    ) -> io::Result<Self> {
        #[cfg(unix)]
        {
            use std::os::unix::process::CommandExt;
            let mut command = Command::new(program);
            command.args(args);
            configure(&mut command);
            command.process_group(0);
            let child = command.spawn()?;
            Ok(Self {
                pid: child.id(),
                child: Some(child),
                status: None,
                parent_watched: false,
                drained: false,
            })
        }
        #[cfg(windows)]
        {
            let job = windows::Job::new()?;
            let (name, gate) = windows::new_gate()?;
            let mut command = Command::new(std::env::current_exe()?);
            command
                .arg(windows::BOOTSTRAP)
                .arg(&name)
                .arg(program)
                .args(args);
            configure(&mut command);
            let mut child = command.spawn()?;
            // Only the bootstrap is running, not the real payload.
            if let Err(error) = job.assign_and_release(&child, &gate) {
                let _ = child.kill();
                let _ = child.wait();
                return Err(error);
            }
            Ok(Self {
                child: Some(child),
                status: None,
                job,
                _gate: gate,
                drained: false,
            })
        }
    }

    /// Desktop children have a parent-lifetime guard even when the GUI is
    /// killed without running its normal shutdown callback.
    pub fn spawn_parent_watched(
        program: &OsStr,
        args: &[OsString],
        configure: impl FnOnce(&mut Command),
    ) -> io::Result<Self> {
        #[cfg(windows)]
        {
            Self::spawn(program, args, configure)
        }
        #[cfg(unix)]
        {
            use std::os::unix::process::CommandExt;
            use std::process::Stdio;
            let mut command = Command::new(std::env::current_exe()?);
            command
                .arg("--owned-process-supervisor")
                .arg(program)
                .args(args);
            configure(&mut command);
            // The parent alone retains the write end. Its death closes the pipe.
            command.stdin(Stdio::piped()).process_group(0);
            let child = command.spawn()?;
            Ok(Self {
                pid: child.id(),
                child: Some(child),
                status: None,
                parent_watched: true,
                drained: false,
            })
        }
    }

    pub fn try_wait(&mut self) -> io::Result<Option<ExitStatus>> {
        if let Some(child) = self.child.as_mut() {
            if let Some(status) = child.try_wait()? {
                self.status = Some(status);
                // Release the Windows process handle, not just the exit status.
                self.child.take();
            }
        }
        Ok(self.status)
    }

    /// Success means the entire owned container, not merely its root, is empty.
    pub fn stop(&mut self) -> io::Result<()> {
        if self.drained {
            return Ok(());
        }
        #[cfg(unix)]
        if self.parent_watched {
            if let Some(child) = self.child.as_mut() {
                child.stdin.take();
            }
            let deadline = Instant::now() + Duration::from_secs(8);
            loop {
                if let Some(status) = self.try_wait()? {
                    if status.code().is_some() && status.code() != Some(125) {
                        self.drained = true;
                        return Ok(());
                    }
                    return Err(io::Error::new(
                        io::ErrorKind::Other,
                        "supervisor did not confirm group cleanup",
                    ));
                }
                if Instant::now() >= deadline {
                    // Do not kill the supervisor that still owns the payload.
                    return Err(io::Error::new(
                        io::ErrorKind::TimedOut,
                        "supervisor did not drain",
                    ));
                }
                std::thread::sleep(Duration::from_millis(50));
            }
        }

        #[cfg(unix)]
        {
            unix::signal_group(self.pid, 15)?;
            let deadline = Instant::now() + Duration::from_secs(2);
            loop {
                let exited = self.try_wait()?.is_some();
                if exited && !unix::group_live(self.pid)? {
                    self.drained = true;
                    return Ok(());
                }
                if Instant::now() >= deadline {
                    break;
                }
                std::thread::sleep(Duration::from_millis(50));
            }
            unix::signal_group(self.pid, 9)?;
        }
        #[cfg(windows)]
        self.job.terminate()?;

        let deadline = Instant::now() + Duration::from_secs(5);
        loop {
            let exited = self.try_wait()?.is_some();
            #[cfg(unix)]
            let empty = !unix::group_live(self.pid)?;
            #[cfg(windows)]
            let empty = self.job.active_processes()? == 0;
            if exited && empty {
                self.drained = true;
                return Ok(());
            }
            if Instant::now() >= deadline {
                return Err(io::Error::new(
                    io::ErrorKind::TimedOut,
                    "owned process tree did not drain",
                ));
            }
            std::thread::sleep(Duration::from_millis(50));
        }
    }
}

impl Drop for OwnedProcess {
    fn drop(&mut self) {
        if let Err(error) = self.stop() {
            eprintln!("[process-owner] cleanup not confirmed: {error}");
        }
        // Windows also kills any remaining job members on handle close.
    }
}

#[cfg(unix)]
mod unix {
    use std::io;
    use std::process::Command;

    extern "C" {
        fn kill(pid: i32, signal: i32) -> i32;
        fn getpgrp() -> i32;
    }

    pub fn signal_group(pid: u32, signal: i32) -> io::Result<()> {
        let group = i32::try_from(pid)
            .map_err(|_| io::Error::new(io::ErrorKind::InvalidInput, "invalid process group"))?;
        if group <= 1 || group == unsafe { getpgrp() } {
            return Err(io::Error::new(
                io::ErrorKind::InvalidInput,
                "refusing own/invalid group",
            ));
        }
        if unsafe { kill(-group, signal) } == 0 {
            return Ok(());
        }
        let error = io::Error::last_os_error();
        // ESRCH on the supported Unix targets: the owned group is gone.
        if error.raw_os_error() == Some(3) {
            Ok(())
        } else {
            Err(error)
        }
    }

    pub fn group_live(pid: u32) -> io::Result<bool> {
        let output = Command::new("ps").args(["-axo", "pgid=,stat="]).output()?;
        if !output.status.success() {
            return Err(io::Error::new(
                io::ErrorKind::Other,
                "cannot observe process groups",
            ));
        }
        // A zombie holds no SQLite or other filesystem handle.
        Ok(String::from_utf8_lossy(&output.stdout).lines().any(|line| {
            let mut fields = line.split_whitespace();
            fields.next().and_then(|v| v.parse::<u32>().ok()) == Some(pid)
                && fields.next().map_or(true, |stat| !stat.starts_with('Z'))
        }))
    }
}

#[cfg(windows)]
mod windows {
    use std::ffi::{c_void, OsStr, OsString};
    use std::io;
    use std::mem::{size_of, zeroed};
    use std::os::windows::ffi::OsStrExt;
    use std::os::windows::io::{AsRawHandle, FromRawHandle, OwnedHandle, RawHandle};
    use std::process::{Child, Command};
    use std::ptr::{null, null_mut};
    use std::sync::atomic::{AtomicU64, Ordering};
    use std::time::{SystemTime, UNIX_EPOCH};

    pub const BOOTSTRAP: &str = "--owned-process-bootstrap";
    const EXTENDED_LIMITS: i32 = 9;
    const BASIC_ACCOUNTING: i32 = 1;
    const KILL_ON_CLOSE: u32 = 0x2000;
    const SYNCHRONIZE: u32 = 0x0010_0000;
    const QUERY_LIMITED_INFORMATION: u32 = 0x1000;

    const WAIT_OBJECT_0: u32 = 0;
    const ERROR_ALREADY_EXISTS: u32 = 183;
    static GATE_SEQUENCE: AtomicU64 = AtomicU64::new(0);

    // The exact Win32 ABI structs from winnt.h. No external runtime DLL,
    // scripting engine or new package dependency is needed.
    #[repr(C)]
    struct BasicLimits {
        per_process_time: i64,
        per_job_time: i64,
        flags: u32,
        min_working_set: usize,
        max_working_set: usize,
        active_limit: u32,
        affinity: usize,
        priority_class: u32,
        scheduling_class: u32,
    }
    #[repr(C)]
    struct ExtendedLimits {
        basic: BasicLimits,
        io_counters: [u64; 6],
        process_memory_limit: usize,
        job_memory_limit: usize,
        peak_process_memory: usize,
        peak_job_memory: usize,
    }
    #[repr(C)]
    struct BasicAccounting {
        total_user: i64,
        total_kernel: i64,
        period_user: i64,
        period_kernel: i64,
        page_faults: u32,
        total_processes: u32,
        active_processes: u32,
        terminated_processes: u32,
    }
    #[repr(C)]
    #[derive(Default)]
    struct FileTime {
        low: u32,
        high: u32,
    }

    #[link(name = "kernel32")]
    extern "system" {
        fn CreateJobObjectW(attributes: *const c_void, name: *const u16) -> RawHandle;
        fn SetInformationJobObject(
            job: RawHandle,
            class: i32,
            value: *const c_void,
            size: u32,
        ) -> i32;
        fn QueryInformationJobObject(
            job: RawHandle,
            class: i32,
            value: *mut c_void,
            size: u32,
            actual: *mut u32,
        ) -> i32;
        fn AssignProcessToJobObject(job: RawHandle, process: RawHandle) -> i32;
        fn TerminateJobObject(job: RawHandle, exit_code: u32) -> i32;
        fn CreateEventW(
            attributes: *const c_void,
            manual_reset: i32,
            initial_state: i32,
            name: *const u16,
        ) -> RawHandle;
        fn OpenEventW(access: u32, inherit: i32, name: *const u16) -> RawHandle;
        fn SetEvent(event: RawHandle) -> i32;
        fn WaitForSingleObject(handle: RawHandle, millis: u32) -> u32;
        fn GetLastError() -> u32;
        fn OpenProcess(access: u32, inherit: i32, pid: u32) -> RawHandle;
        fn GetCurrentProcess() -> RawHandle;
        fn GetProcessTimes(
            process: RawHandle,
            creation: *mut FileTime,
            exit: *mut FileTime,
            kernel: *mut FileTime,
            user: *mut FileTime,
        ) -> i32;

    }

    fn checked(result: i32) -> io::Result<()> {
        if result == 0 {
            Err(io::Error::last_os_error())
        } else {
            Ok(())
        }
    }

    fn owned(handle: RawHandle) -> io::Result<OwnedHandle> {
        if handle.is_null() {
            Err(io::Error::last_os_error())
        } else {
            Ok(unsafe { OwnedHandle::from_raw_handle(handle) })
        }
    }

    fn wide(value: &OsStr) -> Vec<u16> {
        value.encode_wide().chain(Some(0)).collect()
    }

    pub struct Job(OwnedHandle);

    impl Job {
        pub fn new() -> io::Result<Self> {
            // Null security attributes: the job handle is not inheritable.
            let handle = owned(unsafe { CreateJobObjectW(null(), null()) })?;
            let mut limits: ExtendedLimits = unsafe { zeroed() };
            limits.basic.flags = KILL_ON_CLOSE;
            checked(unsafe {
                SetInformationJobObject(
                    handle.as_raw_handle(),
                    EXTENDED_LIMITS,
                    (&limits as *const ExtendedLimits).cast(),
                    size_of::<ExtendedLimits>() as u32,
                )
            })?;
            Ok(Self(handle))
        }

        pub fn assign_and_release(&self, child: &Child, gate: &OwnedHandle) -> io::Result<()> {
            checked(unsafe {
                AssignProcessToJobObject(self.0.as_raw_handle(), child.as_raw_handle())
            })?;
            // No real child process may start before successful job assignment.
            checked(unsafe { SetEvent(gate.as_raw_handle()) })
        }

        pub fn terminate(&self) -> io::Result<()> {
            if self.active_processes()? == 0 {
                return Ok(());
            }
            checked(unsafe { TerminateJobObject(self.0.as_raw_handle(), 1) })
        }

        pub fn active_processes(&self) -> io::Result<u32> {
            let mut info: BasicAccounting = unsafe { zeroed() };
            checked(unsafe {
                QueryInformationJobObject(
                    self.0.as_raw_handle(),
                    BASIC_ACCOUNTING,
                    (&mut info as *mut BasicAccounting).cast(),
                    size_of::<BasicAccounting>() as u32,
                    null_mut(),
                )
            })?;
            Ok(info.active_processes)
        }
    }

    pub fn new_gate() -> io::Result<(OsString, OwnedHandle)> {
        let sequence = GATE_SEQUENCE.fetch_add(1, Ordering::Relaxed);
        let stamp = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap_or_default()
            .as_nanos();
        let name = OsString::from(format!(
            "Local\\NovelStudioOwnedProcess-{}-{stamp}-{sequence}",
            std::process::id()
        ));
        let raw = unsafe { CreateEventW(null(), 1, 0, wide(&name).as_ptr()) };
        let error = unsafe { GetLastError() };
        let handle = owned(raw)?;
        if error == ERROR_ALREADY_EXISTS {
            return Err(io::Error::new(
                io::ErrorKind::AlreadyExists,
                "bootstrap gate collision",
            ));
        }
        Ok((name, handle))
    }

    pub fn bootstrap(args: &[OsString]) -> io::Result<i32> {
        let [name, program, rest @ ..] = args else {
            return Err(io::Error::new(
                io::ErrorKind::InvalidInput,
                "missing bootstrap arguments",
            ));
        };
        let gate = owned(unsafe { OpenEventW(SYNCHRONIZE, 0, wide(name).as_ptr()) })?;
        // If the parent died before assignment, this times out without starting payload.
        if unsafe { WaitForSingleObject(gate.as_raw_handle(), 15_000) } != WAIT_OBJECT_0 {
            return Err(io::Error::new(
                io::ErrorKind::TimedOut,
                "owner did not release bootstrap",
            ));
        }
        drop(gate);
        // Standard Command preserves Windows argument and .bat handling.
        Ok(Command::new(program)
            .args(rest)
            .status()?
            .code()
            .unwrap_or(1))
    }

    fn creation_time(handle: RawHandle) -> io::Result<u64> {
        let (mut creation, mut exit, mut kernel, mut user) = (
            FileTime::default(),
            FileTime::default(),
            FileTime::default(),
            FileTime::default(),
        );
        checked(unsafe {
            GetProcessTimes(handle, &mut creation, &mut exit, &mut kernel, &mut user)
        })?;
        Ok((u64::from(creation.high) << 32) | u64::from(creation.low))
    }

    pub fn open_parent(pid: u32) -> io::Result<OwnedHandle> {
        let handle =
            owned(unsafe { OpenProcess(SYNCHRONIZE | QUERY_LIMITED_INFORMATION, 0, pid) })?;
        if creation_time(handle.as_raw_handle())? > creation_time(unsafe { GetCurrentProcess() })? {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                "owner PID was recycled",
            ));
        }
        Ok(handle)
    }

    pub fn parent_alive(handle: &OwnedHandle) -> io::Result<bool> {
        match unsafe { WaitForSingleObject(handle.as_raw_handle(), 0) } {
            WAIT_OBJECT_0 => Ok(false),
            258 => Ok(true), // WAIT_TIMEOUT
            _ => Err(io::Error::last_os_error()),
        }
    }
}

#[cfg(windows)]
pub use windows::{open_parent, parent_alive};

#[cfg(unix)]
fn supervise_parent_pipe(args: &[OsString]) -> io::Result<i32> {
    use std::io::Read;
    use std::process::Stdio;
    use std::sync::{
        atomic::{AtomicBool, Ordering},
        Arc,
    };
    let [program, rest @ ..] = args else {
        return Err(io::Error::new(
            io::ErrorKind::InvalidInput,
            "missing owned command",
        ));
    };
    let stopped = Arc::new(AtomicBool::new(false));
    let parent_closed = Arc::clone(&stopped);
    std::thread::spawn(move || {
        // EOF, an explicit stop byte or a broken pipe all revoke parent lifetime.
        let _ = std::io::stdin().read(&mut [0u8; 1]);
        parent_closed.store(true, Ordering::Release);
    });
    let mut owner = OwnedProcess::spawn(program.as_os_str(), rest, |command| {
        // The payload must not inherit the parent-lifetime control channel.
        command.stdin(Stdio::null());
    })?;
    let code = loop {
        if stopped.load(Ordering::Acquire) {
            break 143;
        }
        if let Some(status) = owner.try_wait()? {
            // 125 is reserved for an unconfirmed supervisor cleanup.
            let code = status.code().unwrap_or(1);
            break if code == 125 { 1 } else { code };
        }
        std::thread::sleep(Duration::from_millis(25));
    };
    owner.stop()?;
    Ok(code)
}

/// Called before initializing a GUI or the standalone engineering launcher.
pub fn bootstrap_exit_code() -> Option<i32> {
    #[cfg(unix)]
    {
        let args: Vec<_> = std::env::args_os().skip(1).collect();
        if args.first().map(OsString::as_os_str) == Some(OsStr::new("--owned-process-supervisor")) {
            return Some(supervise_parent_pipe(&args[1..]).unwrap_or_else(|error| {
                eprintln!("[process-owner] supervisor failed: {error}");
                125
            }));
        }
    }

    #[cfg(windows)]
    {
        let args: Vec<_> = std::env::args_os().skip(1).collect();
        if args.first().map(OsString::as_os_str) == Some(OsStr::new(windows::BOOTSTRAP)) {
            return Some(windows::bootstrap(&args[1..]).unwrap_or_else(|error| {
                eprintln!("[process-owner] bootstrap failed: {error}");
                125
            }));
        }
    }
    None
}

#[cfg(all(test, unix))]
mod tests {
    use super::*;

    #[test]
    fn root_exit_does_not_mean_group_exit() {
        let mut owner = OwnedProcess::spawn(
            OsStr::new("/bin/sh"),
            &["-c".into(), "sleep 60 & exit 0".into()],
            |_| {},
        )
        .expect("spawn owned group");
        let deadline = Instant::now() + Duration::from_secs(3);
        while owner.try_wait().unwrap().is_none() {
            assert!(Instant::now() < deadline, "root did not exit");
            std::thread::sleep(Duration::from_millis(25));
        }
        assert!(
            unix::group_live(owner.pid).unwrap(),
            "descendant must still exist before stop"
        );
        owner.stop().expect("drain group");
        assert!(!unix::group_live(owner.pid).unwrap());
        owner.stop().expect("idempotent stop");
    }
}
