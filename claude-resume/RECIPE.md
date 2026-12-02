# claude-resume

Ties each Herdr terminal to the last Claude Code session that ran in it and
shows when one is there to resume; resuming is always manual. A Claude Code
hook records the session on the terminal. Once Claude Code has exited there,
the session is offered by a small "↻" at the right end of that pane's header
(hover for the name, click to resume), by a "Resume: <name>" item on top of
the terminal's right-click menu, and by `claude-resume`. Layouts without pane headers
get a floating "↻" over the tab area instead.

![claude-resume](preview.png)

## What you see

- **Pane header:** the layout's own header, unchanged, and to its right, in
  a slot of its own (8px right, 4px left padding, on the theme's
  `background`), a 20px chip with a 1px `accent` border, 5px radius, 6px side
  padding, 11.5px `accent` text: "↻" alone, or "↻ <name>" (medium weight,
  truncated, max 280px) while hovered, on the `hover` background. Only while
  the pane's terminal sits at its shell with a session recorded on it.

The floating block, used only when the layout has no pane header:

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

- Nothing resumes by itself. After a reboot, Herdr brings terminals back
  with a shell, as usual; their labels survive, so the session is offered.
- "Resume: <name>" in the menu does what clicking a row of the floating
  block does (below), for the clicked terminal.

- Clicking a row runs `pane.focus {pane}` and `hc send <terminal> claude-resume`, which
  types `claude-resume` and Enter in that terminal. `claude-resume` resumes the session there.
- Once Claude Code runs in a terminal, the terminal is no longer at its shell
  (`program.shell` is false), so its row goes away; it comes back when
  Claude Code exits.
- Pressing on the block without clicking a row drags it (Herdr's floating
  behavior); rows stop the press so a click doesn't start a drag.
- The block follows the shown tab, and label changes, live: `terminals()`,
  `panes()` and `focused()` re-render the mod; it never polls.
- `claude-resume`: prints the terminal's session (name, id, folder), `cd`s into the
  session's folder in its own process and `exec`s `claude --resume <id>`.
  `claude-resume -s` only prints; `claude-resume -l` prints every terminal's (address, place,
  name, id); other arguments go to `claude`.

## Built from

- `header/main.js` (copied by `install.sh` as the main of
  `mods/claude-resume-header`): `import Base from "./base-main.js"` and
  `class extends Base`, whose `render(cx)` calls `super.render(cx)` and, when
  `props().terminal`'s terminal has `program.shell` and a `claude.session`
  label, returns `h_flex().size_full()` of the base header (`flex_1`,
  `min_w(0)`) and the chip's slot. The chip tracks `on_hover` in the instance
  and stops `on_mouse_down` so it doesn't start a pane drag.
- `install.sh` finds the header in the layout on screen: the tab block's
  (`{"tab": "active"}`) `content.pane.header.content` `{mod, props}`. It
  copies `mods/<mod>/` whole (minus dotfiles, `*.d.ts`, `jsconfig.json` and
  `mod.json`), renames its `main.js` to `base-main.js`, adds `header/main.js`
  as `main.js`, and sets the header content to `{"mod":
  "claude-resume-header", "props": {...props, "claude-resume": {mod,
  props}}}`. On a reinstall it rebuilds from `props["claude-resume"].mod`;
  uninstalling puts `{mod, props}` back. With a header wrapped, it removes
  the floating block; with no header, it adds the floating block.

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
  `vertical`), `run("pane.focus")`, `hc(["send", terminal, "claude-resume"])`, `theme`.
- `bin/herdr-claude-session`: the hook. Reads the hook's JSON on stdin
  (`session_id`, `cwd`, `hook_event_name`, `transcript_path`), and with
  `hc label $HC_TERMINAL_ID` writes `claude.session`, `claude.cwd` and
  `claude.title`. The name is the transcript's last `custom-title` line's
  `customTitle`, else its last `ai-title` line's `aiTitle`, else (not on
  SessionStart) the terminal's title. With no name and a different session
  than the label's, it clears `claude.title`.
- `bin/claude-resume`: reads the labels with `hc get $HC_TERMINAL_ID --json`.
- `menu-patch.py` (run by `install.sh`): reads Herdr's `mods/menu/main.js`
  and writes `mods/claude-resume-menu/main.js`: adds `hc` to the `herdr`
  import, `...claudeResumeItem(term, tg.pane)` first in the `case "pane"`
  list, a `claude.resume` branch before `else run(it[1], it[2]);` in
  `choose()` (focus the pane, `hc send <terminal> claude-resume`), truncation on the
  label, and the `claudeResumeItem` helper. It exits 1 and writes nothing when
  any of those spots is missing. `mod.json`: `{ "place": "none", "overlay":
  { "width": 300, "height": 260 } }`. The layout root gets `"terminal_menu":
  "claude-resume-menu"` when it had none or `"menu"`.
- `~/.claude/settings.json`: one hook entry per event (SessionStart, Stop
  with `async: true`, SessionEnd) running `<bin>/herdr-claude-session
  2>/dev/null || true`.

## Updating it (for agents)

Two installed mods are copies of other mods with an addition, rebuilt by
`install.sh`: `claude-resume-header` (the layout's pane header, wrapped; it
records the original in its header props under `claude-resume`) and
`claude-resume-menu` (Herdr's `mods/menu`, patched by `menu-patch.py`).

- Asked to update this mod, or after Herdr or the wrapped header's mod
  updated: run `./install.sh` again. Never edit the two built mods in place;
  they're rebuilt on every install.
- Asked to change the header or the menu itself: change the original (or the
  person's own copy of it), then run `./install.sh`.
- Before installing another mod that sets the layout's pane header or
  `"terminal_menu"`, tell the person it will replace these, and run this
  `install.sh` again after it. If both must change the same header, the
  last one installed wraps the other: install this one last.
- The person's own terminal menu (`"terminal_menu"` naming their mod) is
  left alone: offer to add the item to it with `menu-patch.py`, or by hand.
- When the patch refuses (Herdr's menu changed), the install says so and the
  layout keeps Herdr's menu: update `menu-patch.py` to the new menu's code,
  keeping the same item and branch.

## Watch out

- A mod can't import another mod's files, nor reach them through a symlink
  or a dynamic `import()`: the wrapped header must be a copy inside this
  mod's folder. Its relative imports keep working because the whole folder
  is copied; paths it gives as `mods/<its name>/...` (icons) still point at
  the original, which stays installed.
- Put the chip outside the base header, not inside it: the base header lays
  out and hides its own hover buttons, and anything drawn over them would
  cover them.

- Don't resume on your own (for example with herdr-core's OSC 7577 resume
  command): reopening sessions unasked is intrusive. Offer, and let the
  person choose.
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
  in: `claude-resume` must `cd` there first, in its own process so the shell stays put.
- Don't give the command a short common name: it was `ccr` until it turned
  out claude-code-router uses the same one, and the ↻ and the menu type the
  command by name. `install.sh` removes an old `ccr` of ours.
- The hook relies on Claude Code details that aren't a documented contract:
  `CLAUDE_CODE_ENTRYPOINT=cli` for interactive sessions, and `custom-title`
  / `ai-title` lines (`customTitle`, `aiTitle`) in the transcript. If they
  change, the hook records nothing or no name; it never breaks the session.
- `claude-resume` runs `claude` from a script, which doesn't see shell
  aliases: it looks on `PATH`, then at `~/.claude/local/claude`.
- Sessions on another machine need the hook and the command installed there;
  `install.sh` installs on this machine only. Without them, nothing shows.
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
- On a layout without a pane header, exiting Claude Code shows the floating
  ↻ at the bottom right of the tab area; hovering it shows the session's
  name; clicking it resumes the same session in that terminal.
- `cd` elsewhere and `claude-resume` still resumes it.
- `claude -p "hi"` in that terminal doesn't change its labels.
- On a layout with a pane header, after quitting Claude Code the pane's
  header shows the ↻ to the right of its own buttons (which still show on
  hover); hovering it shows the session's name, clicking it resumes the
  session. `--uninstall` puts the original header back in the layout.
- Right-clicking that terminal at its shell shows "Resume: <name>" above
  Herdr's usual items, which still work.
- `install.sh --uninstall` removes the block, the menu and the layout's
  `terminal_menu`, the hook entries, both scripts and the mod, and leaves
  other hooks alone.
