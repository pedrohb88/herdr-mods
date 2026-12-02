# agent-space

A dialog that opens a git worktree, or any folder, as a new space with one
tab already arranged: a coding agent on top and a shell below. It lists the
focused repo's worktrees, filters them as you type, and lets you pick which
installed agent runs on top.

![agent-space](preview.png)

## What you see

A Herdr dialog, 560×460, 14px padding, 10px gaps, on the theme's
`background`, top to bottom:

- "New space" (14px semibold), then a 12px `muted` line: "<Agent> on top, a
  shell below." or "A shell." for Shell only.
- The agent row: one chip per installed agent, then "Shell only"; 22px tall,
  8px side padding, 5px radius, 12px text, wrapping. The chosen one has an
  `accent` border and text; the others `border` and `muted`.
- A 34px filter input with an `accent` border on `surface`, placeholder
  "Filter worktrees by branch or path…".
- The list, scrolling: per worktree, the branch (13px, `foreground`) over its
  path with `~` for home (11.5px, `dim`); "open: go to it" (11px, `muted`) on
  the right when a space is already on that folder. Rows have 12×8 padding,
  7px radius, `raised` when selected, `hover` on hover. Last: "Choose another
  folder…" over "a folder picker". "Looking for worktrees…" until loaded.
- While opening: "Opening <folder>…" in `accent`; an error in `ansi1`.
- A hint line (11px, `dim`): "Type to filter · ↑/↓ choose · Tab agent ·
  Enter open · Esc close".

## How it behaves

- Typing filters: an item stays if every typed word is in its branch or
  path; "Choose another folder…" always stays. The selection goes back to
  the first item.
- ↑/↓ (wrapping) or hovering moves the selection; Enter or a click opens the
  selected item. Tab / Shift+Tab or a chip click changes the agent; the
  choice is kept in the mod's `localStorage` (`agent`), and the first
  installed agent is the default.
- Opening: a space already showing that folder (on this machine) is
  selected. Otherwise `space.new {folder, argv: agent.run, machine: ""}`,
  then `pane.split {direction: "down"}` on the agent's pane and
  `pane.focus` back on it. Shell only: `space.new {folder, machine: ""}`
  with no split. The dialog stays open until done, then closes itself.
- "Choose another folder…" opens the system folder picker first; cancelling
  keeps the dialog.
- Esc closes it.

## Built from

- No layout change. `keys.json`: `{"global": {"ctrl-alt-n": "mod.open:agent-space"}}`.
- `mods/agent-space/mod.json`: `{ "place": "none", "title": "New space with
  an agent", "overlay": { "kind": "dialog", "width": 560, "height": 460 } }`.
- `mods/agent-space/model.js`: `parseWorktrees` (`git worktree list
  --porcelain`, bare checkouts skipped, detached as "detached"),
  `filterItems`, `agentChoices` (installed agents with a `run`, then
  `SHELL`), `initialChoice`, `tilde`. Unit tests in `test/`.
- `mods/agent-space/main.js`: the view. From `herdr`: `exec("git",
  ["worktree", "list", "--porcelain"], {cwd})` in `focused().cwd` (else the
  active space's folder), `knownAgents()`, `pickFolder`, `spaces`, `panes`,
  `run`, `home`, `props().overlay` + `closeOverlay`, `theme`. From
  `gpui-base`: `InputState` + `Input`.

## Watch out

- Choosing must wait for `knownAgents()`: an Enter pressed as the dialog
  opens otherwise picks the default before the remembered agent is known.
- The input takes the keyboard (`focus()` in `init`, again after 600ms as the
  dialog settles); ↑/↓/Tab/Esc reach the root's `on_key_down` while Enter
  comes as the input's `submit`.
- Commands apply asynchronously and `run()` returns nothing. Note the space
  ids before `space.new`, then poll (every 100ms, up to 3s) for a new local
  space and its first pane; split that pane by id, and poll again until the
  tab has two panes before focusing. A fixed delay can act on the previous
  space on a slow machine, and a split without a pane id splits whatever is
  focused.
- A space on another machine: list no worktrees (`exec` here would read this
  machine's folders), only "Choose another folder…".
- An overlay's tasks end when it closes: close only after the space is
  arranged.
- `space.new` without `machine` uses the focused space's machine for keys;
  pass `""` since the folders listed are local.
- Don't bind a key that's taken: tell the person and let them pick.

## Done when

- `herdr-app check mods/agent-space` passes and `npm test` passes.
- `ctrl-alt-n` in a repo's space lists its worktrees; typing part of a
  branch filters them.
- Enter on a worktree makes a space there with the chosen agent on top, a
  shell below, and the agent focused.
- Choosing Shell only makes a space with one shell; the next opening of the
  dialog starts on Shell only.
- Choosing a worktree that already has a space selects it.
