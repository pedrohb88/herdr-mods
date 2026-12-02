# claude-resume

Keeps each [Herdr](https://herdr.dev) terminal tied to the last Claude Code
session that ran in it, so the right session comes back the next day, even
with several sessions in the same folder.

![claude-resume](preview.png)

- **After a reboot, it comes back by itself.** Herdr already keeps your
  terminals when its window closes; when the computer shuts down, it brings
  each terminal back with a fresh shell. With this mod, a terminal that was
  running Claude Code comes back running that same session
  (`claude --resume <id>`, in its folder).
- **After you quit Claude Code on purpose**, nothing reopens, but the
  terminal remembers the session:
  - the terminal's right-click menu has **Resume: <session name>** on top;
  - a small **↻** over the bottom right of the tab area shows while a
    terminal of the shown tab has one (with the count when there are
    several); hover it for the names, click one to resume it;
  - **`ccr`** in the terminal resumes it (`ccr -s` shows which it is,
    `ccr -l` lists every terminal's).
- The session belongs to the terminal, not to the folder: `cd` elsewhere and
  it's still there; `ccr` resumes it from the folder it was started in.

## How it works

A Claude Code hook (`herdr-claude-session`, on SessionStart, Stop and
SessionEnd) writes the session on its Herdr terminal as herdr-core labels:
`claude.session`, `claude.cwd` and `claude.title` (the session's name: its
`/rename` name, else the one Claude Code gives it). Opening another session
in that terminal replaces it. Non-interactive runs (`claude -p`) are ignored,
and outside Herdr the hook does nothing.

On SessionStart the hook also reports `claude --resume <id>` to the terminal
with the [Program Resume Protocol](https://www.superlogical.com/rex/docs/build/program-resume)
(OSC 7577), which herdr-core implements: the core keeps that command while
Claude Code runs and relaunches it if the terminal is lost (shutdown, reboot,
crash, logout); quitting Claude Code drops it. The report is signed with the
`OSC7577_TOKEN` the terminal gives its shell, and is written to Claude Code's
terminal device (hooks have no terminal of their own).

The floating block reads the labels from `terminals()` and draws nothing when
there's nothing to resume. The right-click menu is Herdr's own menu with one
item added: `install.sh` builds it from the copy of Herdr's menu installed on
your machine (`menu-patch.py`), so running it again after a Herdr update
brings Herdr's latest menu along. Resume from the menu or the ↻ focuses the
terminal and types `ccr` there.

It runs `hc` (herdr-core's CLI) and reads the session's transcript file for
its name. It doesn't reach the network.

## Requirements

- The Herdr desktop app on Linux or macOS, with `hc` on the `PATH` (Herdr
  installs it in `~/.local/bin`). Resuming after a reboot needs a herdr-core
  with OSC 7577 (0.1.23 works) and applies to terminals opened since that
  core started: terminals older than a core update get it once reopened.
- [Claude Code](https://claude.com/claude-code) and `jq`.
- For `install.sh`: `bash`, `python3` and `herdr-app` on the `PATH`.

## Install

**With an agent.** In Herdr, ask your coding agent:

> Add the Herdr mod from https://github.com/pedrohb88/herdr-mods/tree/main/claude-resume,
> following its RECIPE.md.

**With the script.** With the Herdr app open, on a personal layout (Herdr's
own layouts can't be edited: duplicate one first from the command palette,
then switch to the copy):

```sh
git clone https://github.com/pedrohb88/herdr-mods
cd herdr-mods/claude-resume
./install.sh              # install or upgrade (run again after Herdr updates)
./install.sh --uninstall  # undo everything below
```

It:

- copies the mod to `~/.config/herdr-app/mods/claude-resume` and checks it;
- builds `~/.config/herdr-app/mods/claude-resume-menu` from Herdr's menu and
  makes it the layout's terminal menu (`"terminal_menu"`), unless the layout
  already uses another menu of yours; if Herdr's menu changed too much to add
  the item, it says so and keeps Herdr's;
- adds the floating block over the tab area of the layout on screen;
- installs `ccr` and `herdr-claude-session` in `~/.local/bin` (`BIN_DIR`
  changes it), never over a different file with the same name;
- adds the hook to `~/.claude/settings.json` (`CLAUDE_CONFIG_DIR` changes
  the folder) for SessionStart, Stop and SessionEnd, keeping your other hooks.

Sessions are recorded from the next one you start (restart running ones to
pick up the hook). Drag the ↻ to another edge or corner if it's in the way;
Herdr remembers where.

## Development

```sh
npm test                                   # from the repo root
herdr-app check claude-resume/mods/claude-resume
python3 claude-resume/menu-patch.py ~/.config/herdr-app/mods/menu/main.js /tmp/menu.js
```
