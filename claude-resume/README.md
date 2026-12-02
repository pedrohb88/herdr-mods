# claude-resume

Remembers, for each [Herdr](https://herdr.dev) terminal, the last Claude Code
session that ran in it, so you can resume the right one the next day, even
with several sessions in the same folder.

![claude-resume](preview.png)

- **A small ↻ over the tab area** (bottom right) shows up only while a
  terminal of the shown tab sits at its shell with a session to resume, with
  the count when there are several. Hover it for the sessions by name; click
  one to resume it in its terminal.
- **`ccr`** in a terminal resumes its session (`ccr -s` shows which it is,
  `ccr -l` lists every terminal's).
- The session belongs to the terminal, not to the folder: `cd` elsewhere and
  it's still offered; `ccr` resumes it from the folder it was started in.

## How it works

A Claude Code hook (`herdr-claude-session`, on SessionStart, Stop and
SessionEnd) writes the session on the terminal as herdr-core labels:
`claude.session`, `claude.cwd` and `claude.title` (the session's name: its
`/rename` name, else the one Claude Code gives it). Opening another session
in that terminal replaces it. Non-interactive runs (`claude -p`) are ignored,
and outside Herdr the hook does nothing.

The mod is a floating block that reads those labels from `terminals()`; it
draws nothing when there's nothing to resume. Clicking a session focuses its
pane and types `ccr` there.

It runs `hc` (herdr-core's CLI) to read and write the labels and to type
`ccr`, and reads the session's transcript file for its name. It doesn't reach
the network.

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
./install.sh              # install or upgrade
./install.sh --uninstall  # undo everything below
```

It:

- copies the mod to `~/.config/herdr-app/mods/claude-resume` and checks it;
- adds its floating block over the tab area of the layout on screen;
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
```
