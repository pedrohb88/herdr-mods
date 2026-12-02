# claude-resume

Keeps each [Herdr](https://herdr.dev) terminal tied to the last Claude Code
session that ran in it, and shows when one is there to resume, so you pick
up the right session the next day, even with several in the same folder.
Resuming is always your call: nothing reopens by itself.

![claude-resume](preview.png)

Once Claude Code has exited in a terminal (you quit it, or the computer
restarted and Herdr brought the terminal back with a shell), the session is
offered there:

- a small **↻** at the right end of the terminal's pane header, beside the
  header's own buttons; hover it for the session's name, click it to resume
  (layouts without pane headers get a floating ↻ over the tab area instead);
- the terminal's right-click menu has **Resume: <session name>** on top;
- **`ccr`** in the terminal resumes it (`ccr -s` shows which it is, `ccr -l`
  lists every terminal's).

- The session belongs to the terminal, not to the folder: `cd` elsewhere and
  it's still there; `ccr` resumes it from the folder it was started in.

## How it works

A Claude Code hook (`herdr-claude-session`, on SessionStart, Stop and
SessionEnd) writes the session on its Herdr terminal as herdr-core labels:
`claude.session`, `claude.cwd` and `claude.title` (the session's name: its
`/rename` name, else the one Claude Code gives it). Opening another session
in that terminal replaces it. Non-interactive runs (`claude -p`) are ignored,
and outside Herdr the hook does nothing.

Herdr has no way for a mod to add something to another mod (a header, a
menu), so `install.sh` builds the two from what your layout uses now:

- **The pane header** is whatever mod your layout draws on each pane (Herdr's
  `pane`, or another one's, like herdr-nvim's). `claude-resume-header` is a
  copy of that mod, wrapped: the header shows as before, and the ↻ gets its
  own spot to its right, so it never covers the header's buttons. The layout
  keeps what was wrapped, and uninstalling puts it back.
- **The right-click menu** is Herdr's own menu with one item added
  (`menu-patch.py`).

Run `install.sh` again after Herdr or the header's mod updates, so the
copies follow. Resume from the header, the menu or the floating ↻ focuses the
terminal and types `ccr` there. Each draws from the labels in `terminals()`,
so they show and hide on their own, without polling.

It runs `hc` (herdr-core's CLI) and reads the session's transcript file for
its name. It doesn't reach the network.

## Requirements

- The Herdr desktop app on Linux or macOS, with `hc` on the `PATH` (Herdr
  installs it in `~/.local/bin`).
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

- wraps the layout's pane header in `~/.config/herdr-app/mods/claude-resume-header`;
  with no pane header in the layout, copies the floating ↻
  (`mods/claude-resume`) and adds it over the tab area instead;
- builds `~/.config/herdr-app/mods/claude-resume-menu` from Herdr's menu and
  makes it the layout's terminal menu (`"terminal_menu"`), unless the layout
  already uses another menu of yours; if Herdr's menu changed too much to add
  the item, it says so and keeps Herdr's;
- installs `ccr` and `herdr-claude-session` in `~/.local/bin` (`BIN_DIR`
  changes it), never over a different file with the same name;
- adds the hook to `~/.claude/settings.json` (`CLAUDE_CONFIG_DIR` changes
  the folder) for SessionStart, Stop and SessionEnd, keeping your other hooks.

Sessions are recorded from the next one you start (restart running ones to
pick up the hook). If another mod's installer later changes the pane header,
run this one again.

## Development

```sh
npm test                                   # from the repo root
herdr-app check claude-resume/mods/claude-resume
herdr-app check ~/.config/herdr-app/mods/claude-resume-header   # built by install.sh
python3 claude-resume/menu-patch.py ~/.config/herdr-app/mods/menu/main.js /tmp/menu.js
```
