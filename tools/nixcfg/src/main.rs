//! nixcfg: a TUI to enable/disable/add/remove modules and packages of the
//! NixOS hosts in ~/dotfiles.
//!
//! Everything stays Nix code and is toggled by commenting lines out, the way
//! you would by hand: modules in the `imports` of each host's
//! configuration.nix and submodules in the `imports` of their group's core.nix
//! (see hostfile.rs), packages in environment.systemPackages lists (see
//! modfile.rs). Every module change is checked with Nix and reverted if it
//! breaks the config.
//!
//! This is the Rust version; the original Python (Textual) one is kept in
//! legacy/ (nixcfg-legacy).

mod app;
mod cfg;
mod dump;
mod hostfile;
mod keybinds;
mod modfile;
mod nixhl;
mod text;
mod theme;
mod tray;
mod widgets;
mod window;

use std::io::Write;

fn main() {
    let mut args: Vec<String> = std::env::args().skip(1).collect();
    if args.iter().any(|a| a == "--dump") {
        // Ignore a closed pipe (nixcfg --dump | head).
        let _ = writeln!(std::io::stdout(), "{}", serde_json::to_string_pretty(&dump::dump()).unwrap());
        return;
    }
    // nixcfg --set-theme NAME [TTY] (the Alt+T menu, see window.rs)
    if args.first().is_some_and(|a| a == "--set-theme") {
        let ok = args.get(1).is_some_and(|name| theme::set_theme_cli(name, args.get(2).map(String::as_str)));
        std::process::exit(if ok { 0 } else { 2 });
    }
    // nixcfg --switch [HOST] / nixcfg --build [HOST]: Switch (r) / Build (b) from outside (see app.rs)
    if let Some(flag @ ("--switch" | "--build")) = args.first().map(String::as_str) {
        if args.len() > 2 || args.get(1).is_some_and(|h| h.starts_with('-')) {
            eprintln!("usage: nixcfg {flag} [HOST]");
            std::process::exit(2);
        }
        std::process::exit(app::cli_rebuild(flag == "--switch", args.get(1).map(String::as_str)));
    }
    // nixcfg --run LABEL -- CMD... / nixcfg --job LABEL LOG STATUS -- CMD... (see window.rs)
    if let (Some(mode), Some(sep)) = (args.first(), args.iter().position(|a| a == "--")) {
        let (head, cmd) = (&args[1..sep], &args[sep + 1..]);
        match (mode.as_str(), head) {
            ("--run", [label]) if !cmd.is_empty() => std::process::exit(window::run_job(label, cmd)),
            ("--job", [label, log, status]) if !cmd.is_empty() => return window::job(label, log, status, cmd),
            ("--run" | "--job", _) => {
                eprintln!("usage: nixcfg --run LABEL -- COMMAND [ARGS...]");
                std::process::exit(2);
            }
            _ => {}
        }
    }
    if args.iter().any(|a| a == "-h" || a == "--help") {
        println!("nixcfg [--foreground]: toggle the modules and packages of the NixOS hosts in ~/dotfiles");
        println!("  --foreground  run in this terminal, without the background tmux session");
        println!("  --dump        print what nixcfg reads and every edit it can make, as JSON");
        println!("  --run LABEL -- CMD...  run CMD in nixcfg's tmux session, without showing it, mirror its output");
        println!("                here and exit with its code: lets scripts and agents show their builds");
        println!("  --switch [HOST]  Switch (r) without asking, as a --run job: HOST defaults to this machine,");
        println!("                the only one it can switch");
        println!("  --build [HOST]   Build (b) the same way, for any host");
        println!("  --set-theme caelestia|terminal [TTY]  choose the theme (t, or Alt+T in the session), recolor TTY");
        return;
    }
    if cfg::list_hosts().is_empty() {
        eprintln!(
            "No nixos/hosts/*/configuration.nix found in {} (set NIXCFG_DOTFILES).",
            cfg::DOTFILES.display()
        );
        std::process::exit(1);
    }
    window::attach_or_start(&mut args);
    if let Err(e) = app::run() {
        eprintln!("nixcfg: {e}");
        std::process::exit(1);
    }
}
