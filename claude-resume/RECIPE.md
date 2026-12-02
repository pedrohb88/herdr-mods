# claude-resume

A small "↻" floating over the bottom right of the tab area, shown only when a
terminal of the shown tab sits at its shell and a Claude Code session ran
there last. Hovering it lists those sessions by name; clicking one resumes it
in its terminal. A Claude Code hook records each terminal's last session on
the terminal itself, and a `ccr` command resumes it from the keyboard.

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

## How it behaves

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
- `~/.claude/settings.json`: one hook entry per event (SessionStart, Stop
  with `async: true`, SessionEnd) running `<bin>/herdr-claude-session
  2>/dev/null || true`.

## Watch out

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
- `install.sh --uninstall` removes the block, the hook entries, both
  scripts and the mod, and leaves other hooks alone.
