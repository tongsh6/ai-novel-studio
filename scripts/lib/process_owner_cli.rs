//! Engineering adapter for the same native process primitive used by Tauri.
//! Build explicitly with rustc; never build/install it as a side effect of a run.

#[path = "../../frontend/src-tauri/src/process_owner.rs"]
mod process_owner;

// Unix uses the actual direct-parent relationship, not PID existence: an
// orphan cannot mistake a reused PID for its original owner.
#[cfg(unix)]
fn parent_alive(parent: &u32) -> std::io::Result<bool> {
    extern "C" { fn getppid() -> i32; }
    let actual = unsafe { getppid() };
    Ok(actual > 1 && actual as u32 == *parent)
}

#[cfg(unix)]
fn open_parent(pid: u32) -> std::io::Result<u32> {
    Ok(pid)
}

fn supervise() -> std::io::Result<i32> {
    use std::ffi::OsStr;
    use std::fs;
    use std::io::{self, Write};
    use std::path::PathBuf;
    use std::time::{Duration, Instant};
    use process_owner::OwnedProcess;
    #[cfg(windows)]
    use process_owner::{open_parent, parent_alive};

    let args: Vec<_> = std::env::args_os().skip(1).collect();
    let [mode, parent, dir, separator, program, rest @ ..] = args.as_slice() else {
        return Err(io::Error::new(io::ErrorKind::InvalidInput, "invalid supervisor arguments"));
    };
    if mode != OsStr::new("--supervise") || separator != OsStr::new("--") {
        return Err(io::Error::new(io::ErrorKind::InvalidInput, "invalid supervisor mode"));
    }
    let pid: u32 = parent.to_str().and_then(|s| s.parse().ok()).filter(|p| *p > 0)
        .ok_or_else(|| io::Error::new(io::ErrorKind::InvalidInput, "invalid owner PID"))?;
    let dir = fs::canonicalize(PathBuf::from(dir))?;
    let parent = open_parent(pid)?;
    let stop = dir.join("stop");
    let start = dir.join("start");
    let deadline = Instant::now() + Duration::from_secs(10);

    // A completion receipt is produced only by this supervisor, after its
    // owned process group/Job is empty. The consumer checks PID and content.
    let drained = || -> io::Result<()> {
        let mut file = fs::OpenOptions::new().write(true).create_new(true).open(dir.join("drained"))?;
        writeln!(file, "novel-process-owner/v1\npid={}\nstate=drained", std::process::id())?;
        file.sync_all()
    };
    loop {
        if !parent_alive(&parent)? || stop.exists() {
            drained()?;
            return Ok(143);
        }
        if start.is_file() { break; }
        if Instant::now() >= deadline {
            drained()?;
            return Ok(125);
        }
        std::thread::sleep(Duration::from_millis(25));
    }

    let mut owner = OwnedProcess::spawn(program.as_os_str(), rest, |command| {
        command.env("NOVEL_TEST_SUPERVISOR_PID", std::process::id().to_string());
    })?;
    let code = loop {
        if !parent_alive(&parent)? || stop.exists() { break 143; }
        if let Some(status) = owner.try_wait()? {
            #[cfg(unix)]
            {
                use std::os::unix::process::ExitStatusExt;
                break status.code().unwrap_or_else(|| 128 + status.signal().unwrap_or(1));
            }
            #[cfg(windows)]
            { break status.code().unwrap_or(1); }
        }
        std::thread::sleep(Duration::from_millis(25));
    };
    owner.stop()?;
    drained()?;
    Ok(code)
}

fn main() {
    if let Some(code) = process_owner::bootstrap_exit_code() {
        std::process::exit(code);
    }
    let code = supervise().unwrap_or_else(|error| {
        eprintln!("[process-owner] not confirmed: {error}");
        125
    });
    std::process::exit(code);
}
