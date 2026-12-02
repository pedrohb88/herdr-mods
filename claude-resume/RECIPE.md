# claude-resume

Ties each Herdr terminal to the last Claude Code session that ran in it. A
Claude Code hook records the session on the terminal and reports
`claude --resume <id>` to herdr-core (OSC 7577), so a terminal lost to a
shutdown or reboot comes back running that session. After quitting Claude
Code on purpose, the session is offered by a "Resume: <name>" item on top of
the terminal's right-click menu, by a small "↻" floating over the bottom
right of the tab area (hover for the names, click to resume), and by `ccr`.

![claude-resume](preview.png)

## What you see

- **Nothing**, while no terminal of the shown tab is at its shell with a
  recorded session (the mod draws an empty `div()` and Herdr hides the block).
- **Collapsed:** a floating block (Herdr's frame) at the bottom edge, `end`
  third, of the tab block: "↻" at 13px in the theme's `accent`, 22px tall,
  6px side padding, followed by the count in 11px medium when there are two
  or more.
- **Hovered (or dragged):** a column, 4px padding, 2px gap, 12px text: a
  "Resume Claude Code" caption (11px, `dim`, 8px side padding), then one row
  per session: 24px tall, max 320px wide, 8px side padding, 5px radius, a
  "↻" in `accent` and the session's name in `foreground`, truncated. The
  focused pane's row has the `selected` background; rows get `hover` on
  hover. A session with no name yet reads "Claude Code session".

- **Right-click menu:** Herdr's own terminal menu, unchanged, with
  "Resume: <name>" as its first item while the clicked terminal sits at its
  shell with a session recorded on it (Herdr's terminal icon, the name
  truncated, menu 300px wide).

## How it behaves

- After a shutdown, reboot, crash or logout, each terminal that was running
  Claude Code comes back running `claude --resume <id>` in the session's
  folder (herdr-core's recovery). One where Claude Code had been quit comes
  back with a shell, as Herdr does without this mod.
- "Resume: <name>" in the menu does what clicking a row of the floating
  block does (below), for the clicked terminal.

- Clicking a row runs `pane.focus {pane}` and `hc send <terminal> ccr`, which
  types `ccr` and Enter in that terminal. `ccr` resumes the session there.
- Once Claude Code runs in a terminal, the terminal is no longer at its shell
  (`program.shell` is false), so its row goes away; it comes back when
  Claude Code exits.
- Pressing on the block without clicking a row drags it (Herdr's floating
  behavior); rows stop the press so a click doesn't start a drag.
- The block follows the shown tab, and label changes, live: `terminals()`,
  `panes()` and `focused()` re-render the mod; it never polls.
- `ccr`: prints the terminal's session (name, id, folder), `cd`s into the
  session's folder in its own process and `exec`s `claude --resume <id>`.
  `ccr -s` only prints; `ccr -l` prints every terminal's (address, place,
  name, id); other arguments go to `claude`.

## Built from

- Layout: in the tab block's (`{"tab": "active"}`) `floating` list,
  `{"id": "claude-resume", "content": {"mod": "claude-resume"}, "edge":
  "bottom", "align": "end"}`.
- `mods/claude-resume/mod.json`: `{ "place": "none", "title": "Claude resume" }`.
- `mods/claude-resume/model.js`: `resumable(terminals, panes, tab)`: the
  tab's terminal panes, in pane order, whose terminal has `program.shell` and
  a `claude.session` label → `{pane, terminal, session, title, focused}`.
  Unit tests in `test/`.
- `mods/claude-resume/main.js`: the view. From `herdr`: `terminals`,
  `panes`, `focused().tab`, `placement()` (`hovered`, `dragging`,
  `vertical`), `run("pane.focus")`, `hc(["send", terminal, "ccr"])`, `theme`.
- `bin/herdr-claude-session`: the hook. Reads the hook's JSON on stdin
  (`session_id`, `cwd`, `hook_event_name`, `transcript_path`), and with
  `hc label $HC_TERMINAL_ID` writes `claude.session`, `claude.cwd` and
  `claude.title`. The name is the transcript's last `custom-title` line's
  `customTitle`, else its last `ai-title` line's `aiTitle`, else (not on
  SessionStart) the terminal's title. With no name and a different session
  than the label's, it clears `claude.title`.
- `bin/ccr`: reads the labels with `hc get $HC_TERMINAL_ID --json`.
- The hook's resume report, on SessionStart only, when `OSC7577_TOKEN` is
  set: `ESC ] 7577 ; pid=<claude pid>:time=<unix s>:argv=<b64>,<b64>,<b64>
  :cwd=<b64>:mac=<sha256 hex> BEL` (no spaces), argv being the absolute path
  of `claude`, `--resume` and the id, each standard base64; mac is the
  SHA-256 of `<body before :mac=>:<token>`. Claude Code's pid is
  `CLAUDE_PID`, else the nearest ancestor whose `comm` contains "claude".
  The sequence is written to that process's terminal device
  (`/dev/$(ps -o tty= -p <pid>)`).
- `menu-patch.py` (run by `install.sh`): reads Herdr's `mods/menu/main.js`
  and writes `mods/claude-resume-menu/main.js`: adds `hc` to the `herdr`
  import, `...claudeResumeItem(term, tg.pane)` first in the `case "pane"`
  list, a `claude.resume` branch before `else run(it[1], it[2]);` in
  `choose()` (focus the pane, `hc send <terminal> ccr`), truncation on the
  label, and the `claudeResumeItem` helper. It exits 1 and writes nothing when
  any of those spots is missing. `mod.json`: `{ "place": "none", "overlay":
  { "width": 300, "height": 260 } }`. The layout root gets `"terminal_menu":
  "claude-resume-menu"` when it had none or `"menu"`.
- `~/.claude/settings.json`: one hook entry per event (SessionStart, Stop
  with `async: true`, SessionEnd) running `<bin>/herdr-claude-session
  2>/dev/null || true`.

## Watch out

- Hooks run without a controlling terminal: `/dev/tty` fails there. Write
  the resume report to Claude Code's own terminal device instead.
- Report on SessionStart (the new id after `/clear` or a resume), for Claude
  Code's pid, not the hook's: herdr-core drops a record when its owner exits,
  which is what makes quitting Claude Code final.
- A session with no message yet has no transcript: `claude --resume` can't
  find it. That only matters if the terminal is lost before the first
  message.
- The token only reaches terminals started by a core that supports the
  protocol: terminals from before a core update have none (the hook then
  skips the report silently).
- Don't ship a copy of Herdr's menu: a terminal menu replaces Herdr's whole
  menu, so build it at install time from the installed one and refuse when
  it no longer fits.

- The hook must do nothing outside Herdr (`HC_TERMINAL_ID` unset) and for
  non-interactive runs (`CLAUDE_CODE_ENTRYPOINT` other than `cli`), or a
  script's `claude -p` replaces the terminal's session. It must never fail
  the session: every error exits 0.
- On SessionStart the terminal's title is still the shell's: don't take the
  name from it there. A new session only gets an automatic name after its
  first turn, which is why the hook also runs on Stop.
- `claude --resume <id>` only finds a session from the folder it was started
  in: `ccr` must `cd` there first, in its own process so the shell stays put.
- Don't name the command after something common: check the person's shell
  for an existing `ccr` (alias or function) before telling them to use it.
- A floating block can't follow a single pane: it sits on an edge and third
  of a layout node. It stays one block for the tab, listing every session.
- Don't change the block's layout on hover in a `peek` drawer (Herdr warns
  it isn't smooth); this block has no `peek`, so it may grow on hover.
- Herdr's own layouts can't be edited: the block goes into a personal copy.

## Done when

- `herdr-app check mods/claude-resume` passes and `npm test` passes.
- Starting Claude Code in a Herdr terminal sets `claude.session` and
  `claude.cwd` on it (`hc get <t> --json`), and after the first answer
  `claude.title`.
- Exiting Claude Code shows the ↻ at the bottom right of the tab area;
  hovering it shows the session's name; clicking it resumes the same
  session in that terminal.
- `cd` elsewhere and `ccr` still resumes it.
- `claude -p "hi"` in that terminal doesn't change its labels.
- With Claude Code running in a terminal opened after the install, losing the
  terminal (`kill -HUP` its first process) brings it back running the same
  conversation; after quitting Claude Code, the same loss brings back a shell.
- Right-clicking that terminal at its shell shows "Resume: <name>" above
  Herdr's usual items, which still work.
- `install.sh --uninstall` removes the block, the menu and the layout's
  `terminal_menu`, the hook entries, both scripts and the mod, and leaves
  other hooks alone.
