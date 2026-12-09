//! nixcfg's window and session.
//!
//! nixcfg runs in its own tmux server, so closing its window only detaches it:
//! an update or rebuild keeps going, and launching nixcfg again reattaches.
//! Under Hyprland its kitty window lives on the special workspace
//! "special:nixcfg" (a window rule in config/caelestia/hypr/binds.lua), so it
//! is hidden and shown again instead of being closed and reopened: SUPER + I
//! or the tray icon show it, SUPER + I or Escape hide it.

use std::os::unix::process::CommandExt;
use std::process::{Command, Stdio};

pub const TMUX_SOCKET: &str = "nixcfg";
/// The kitty window class, matched by the Hyprland rules and SUPER + I.
pub const WINDOW_CLASS: &str = "nixcfg";
const SPECIAL: &str = "special:nixcfg";

/// tmux options: invisible (no status bar, no prefix key, no delay on
/// Escape), true colors, and the mouse and focus events passed through.
const TMUX_OPTIONS: &[&[&str]] = &[
    &["set", "-g", "status", "off"],
    &["set", "-g", "prefix", "None"],
    &["set", "-g", "prefix2", "None"],
    &["set", "-s", "escape-time", "0"],
    &["set", "-g", "default-terminal", "tmux-256color"],
    &["set", "-s", "terminal-features[99]", "*:RGB"],
    &["set", "-g", "focus-events", "on"],
];

/// Alt+T: the theme menu, which works over anything shown in the session,
/// a rebuild included. It saves the choice through `nixcfg --set-theme`, and
/// recolors the pane when it runs a command (see mark_running).
fn theme_menu(exe: &str) -> Vec<String> {
    let mut args: Vec<String> = ["bind", "-n", "M-t", "display-menu", "-T", " Theme ", "-x", "C", "-y", "C"]
        .into_iter()
        .map(String::from)
        .collect();
    for (choice, key) in crate::theme::Choice::ALL.into_iter().zip(["c", "t"]) {
        args.push(choice.label().into());
        args.push(key.into());
        args.push(format!(
            "run-shell -b \"'{exe}' --set-theme {} '#{{?@nixcfg_running,#{{pane_tty}},}}'\"",
            choice.name()
        ));
    }
    args
}

/// Add the session's options and Alt+T menu to a tmux command.
fn session_options(cmd: &mut Command, exe: &str) {
    for option in TMUX_OPTIONS {
        cmd.args(*option).arg(";");
    }
    cmd.args(theme_menu(exe)).arg(";");
}

/// Mark this tmux pane as running a command (or not anymore), for the
/// Alt+T menu to recolor it.
pub fn mark_running(running: bool) {
    let Some(pane) = std::env::var_os("TMUX_PANE") else { return };
    if !in_session() {
        return;
    }
    let mut cmd = tmux();
    cmd.args(["set", "-p", "-t"]).arg(pane);
    if running {
        cmd.args(["@nixcfg_running", "1"]);
    } else {
        cmd.args(["-u", "@nixcfg_running"]);
    }
    let _ = cmd.stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null()).status();
}

pub fn in_session() -> bool {
    std::env::var_os("NIXCFG_SESSION").is_some()
}

/// Run nixcfg in its tmux session, or reattach to it if it is running.
///
/// Does nothing when already inside it, without tmux, or with --foreground
/// (which it removes from `args`).
pub fn attach_or_start(args: &mut Vec<String>) {
    if let Some(i) = args.iter().position(|a| a == "--foreground") {
        args.remove(i);
        return;
    }
    if in_session() || crate::cfg::which("tmux").is_none() {
        return;
    }
    let exe = std::env::current_exe().map(|p| p.to_string_lossy().into_owned()).unwrap_or_else(|_| "nixcfg".into());
    let mut cmd = Command::new("tmux");
    cmd.args(["-L", TMUX_SOCKET, "-f", "/dev/null"]);
    session_options(&mut cmd, &exe);
    // -A attaches to the session when it already exists.
    cmd.args(["new-session", "-A", "-s", "nixcfg", "-e", "NIXCFG_SESSION=1", &exe]).args(&*args);
    let err = cmd.exec();
    eprintln!("nixcfg: could not start tmux: {err}");
}

fn in_hyprland() -> bool {
    std::env::var_os("HYPRLAND_INSTANCE_SIGNATURE").is_some()
}

/// Run Lua in Hyprland's config (its dispatchers are Lua functions).
fn hypr_lua(code: &str) {
    let _ = Command::new("hyprctl")
        .args(["eval", code])
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status();
}

/// Lua that shows the special workspace, unless it is already shown (like
/// SUPER + I in config/caelestia/hypr/binds.lua).
const OPEN_SPECIAL: &str = r#"local a = hl.get_active_special_workspace()
if not (a and a.name == "special:nixcfg") then hl.dispatch(hl.dsp.focus({ workspace = "special:nixcfg" })) end"#;

/// Show the nixcfg window: bring its special workspace up, or focus it where
/// it is, or open a new one attached to the session.
pub fn show() {
    let clients: Vec<serde_json::Value> = Command::new("hyprctl")
        .args(["clients", "-j"])
        .stdin(Stdio::null())
        .output()
        .ok()
        .and_then(|o| serde_json::from_slice(&o.stdout).ok())
        .unwrap_or_default();
    for client in &clients {
        if client.get("class").and_then(|c| c.as_str()) != Some(WINDOW_CLASS) {
            continue;
        }
        let address = client.get("address").and_then(|a| a.as_str()).unwrap_or("");
        let focus = format!(r#"hl.dispatch(hl.dsp.focus({{ window = "address:{address}" }}))"#);
        let workspace = client.pointer("/workspace/name").and_then(|n| n.as_str());
        if workspace == Some(SPECIAL) {
            hypr_lua(&format!("{OPEN_SPECIAL}\n{focus}"));
        } else {
            hypr_lua(&focus);
        }
        return;
    }
    if in_hyprland() {
        // Like Caelestia's special workspaces: show it, then start the app on it.
        hypr_lua(OPEN_SPECIAL);
    }
    let nixcfg = crate::cfg::which("nixcfg")
        .or_else(|| std::env::current_exe().ok())
        .map_or_else(|| "nixcfg".into(), |p| p.to_string_lossy().into_owned());
    // Without these, the new nixcfg would think it is already in the session.
    let _ = Command::new("kitty")
        .args(["--class", WINDOW_CLASS, "--title", WINDOW_CLASS, &nixcfg])
        .env_remove("NIXCFG_SESSION")
        .env_remove("TMUX")
        .env_remove("TMUX_PANE")
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .process_group(0)
        .spawn();
}

/// Hide the window (its special workspace), when it is shown. Returns
/// whether nixcfg can be hidden at all (in its session, under Hyprland).
pub fn hide() -> bool {
    if !in_session() || !in_hyprland() {
        return false;
    }
    hypr_lua(
        r#"local a = hl.get_active_special_workspace()
if a and a.name == "special:nixcfg" then hl.dispatch(hl.dsp.workspace.toggle_special("nixcfg")) end"#,
    );
    true
}

// Jobs started from outside (`nixcfg --run`), e.g. by a coding agent, so its
// builds show up in the nixcfg window instead of running unseen.

fn tmux() -> Command {
    let mut cmd = Command::new("tmux");
    cmd.args(["-L", TMUX_SOCKET]);
    cmd
}

/// Start the session in the background when it isn't running.
fn ensure_session(exe: &str) -> bool {
    if tmux().args(["has-session", "-t", "nixcfg"]).stderr(Stdio::null()).status().is_ok_and(|s| s.success()) {
        return true;
    }
    let mut cmd = tmux();
    cmd.args(["-f", "/dev/null"]);
    session_options(&mut cmd, exe);
    cmd.args(["new-session", "-d", "-s", "nixcfg", "-e", "NIXCFG_SESSION=1", exe]);
    cmd.env_remove("TMUX").status().is_ok_and(|s| s.success())
}

/// `nixcfg --run LABEL -- CMD...`: run CMD in a new window of nixcfg's tmux
/// session (shown on top of the TUI, which comes back when it ends), show the
/// nixcfg window, and mirror the output here. Returns CMD's exit code.
pub fn run_job(label: &str, cmd: &[String]) -> i32 {
    if crate::cfg::which("tmux").is_none() {
        eprintln!("nixcfg --run: tmux is missing");
        return 127;
    }
    let exe = std::env::current_exe().map(|p| p.to_string_lossy().into_owned()).unwrap_or_else(|_| "nixcfg".into());
    if !ensure_session(&exe) {
        eprintln!("nixcfg --run: could not start the tmux session");
        return 1;
    }
    let dir = std::env::var_os("XDG_RUNTIME_DIR").map_or_else(std::env::temp_dir, std::path::PathBuf::from).join("nixcfg-jobs");
    let _ = std::fs::create_dir_all(&dir);
    let id = format!("{label}-{}", std::process::id());
    let log = dir.join(format!("{id}.log"));
    let status = dir.join(format!("{id}.status"));
    let _ = std::fs::write(&log, "");
    let _ = std::fs::remove_file(&status);
    let started = tmux()
        .args(["new-window", "-t", "nixcfg:", "-n", label, "-e", "NIXCFG_SESSION=1", "-c"])
        .arg(&*crate::cfg::DOTFILES)
        .args([exe.as_str(), "--job", label])
        .arg(&log)
        .arg(&status)
        .arg("--")
        .args(cmd)
        .status()
        .is_ok_and(|s| s.success());
    if !started {
        eprintln!("nixcfg --run: could not open the job window");
        return 1;
    }
    // The window is not shown: the job stays in the background (open nixcfg,
    // SUPER + I or the tray icon, to watch it).
    // Follow the log until the job writes its exit code.
    use std::io::{Read, Seek, SeekFrom, Write};
    let mut out = std::io::stdout();
    let mut pos = 0u64;
    let mut buf = Vec::new();
    loop {
        let done = std::fs::read_to_string(&status).ok();
        if let Ok(mut f) = std::fs::File::open(&log) {
            buf.clear();
            if f.seek(SeekFrom::Start(pos)).is_ok() && f.read_to_end(&mut buf).is_ok() {
                pos += buf.len() as u64;
                let _ = out.write_all(&buf);
                let _ = out.flush();
            }
        }
        if let Some(code) = done {
            return code.trim().parse().unwrap_or(1);
        }
        std::thread::sleep(std::time::Duration::from_millis(200));
    }
}

/// `nixcfg --job LABEL LOG STATUS -- CMD...`, inside the job window: run CMD,
/// with its output copied to LOG, write its exit code to STATUS, then wait for
/// Enter like nixcfg's own commands.
pub fn job(label: &str, log: &str, status: &str, cmd: &[String]) {
    use std::io::Write;
    let mut out = std::io::stdout();
    let shown: Vec<String> = cmd.iter().map(|a| crate::app::shell_quote(a)).collect();
    mark_running(true);
    let _ = write!(out, "{}", crate::theme::run_palette(crate::theme::Choice::load()));
    let _ = writeln!(out, "\n$ {}  (started outside nixcfg)\n", shown.join(" "));
    let _ = out.flush();
    let _ = std::fs::write(log, format!("$ {}\n", shown.join(" ")));
    // tee keeps the terminal output; sudo still asks on the tty.
    let result = Command::new("bash")
        .args(["-c", r#"set -o pipefail; "$@" 2>&1 | tee -a "$NIXCFG_JOB_LOG""#, "bash"])
        .args(cmd)
        .env("NIXCFG_JOB_LOG", log)
        .status();
    let code = result.as_ref().ok().and_then(|s| s.code()).unwrap_or(1);
    let text = if code == 0 { "done".to_string() } else { format!("failed (exit code {code})") };
    let _ = std::fs::write(status, code.to_string());
    crate::cfg::notify_desktop(&format!("nixcfg: {label} {text}"), &shown.join(" "), code != 0);
    let _ = write!(out, "\n{text}. Press Enter to go back to nixcfg...");
    let _ = out.flush();
    let _ = std::io::stdin().read_line(&mut String::new());
    mark_running(false);
    let _ = write!(out, "{}", crate::theme::PALETTE_RESET);
    let _ = out.flush();
}
