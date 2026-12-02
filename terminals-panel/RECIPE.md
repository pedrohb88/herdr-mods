# terminals-panel

A Terminals panel in the side panel, next to Files and Changes: two
terminals stacked in a column, the same in every space, shown and hidden by a
Terminals button in the tab bar. Each side panel also keeps its own width.

![terminals-panel](preview.png)

## What you see

- **Tab bar:** the layout's own tab bar, unchanged, with one more panel
  button after Changes: "Terminals" with Herdr's `mods/pane/split-down.svg`
  icon, drawn exactly like Files and Changes (selected background while the
  panel shows Terminals). On tab bars that drop the labels when narrow
  (Herdr's `sheet-tabs`), it follows the same rule as its neighbours.
- **Panel:** a column (id `terminals`, 8px gap) in the side panel stack, with
  two terminal blocks (`terminals-top`, `terminals-bottom`), each weight 1,
  min 80px, theme `background`, 1px `border`, 10px radius.

## How it behaves

- The button selects `terminals` in the `panel-body` stack and shows the
  `panel` column; pressed while showing it, it hides the panel. The tab
  bar's own per-space memory of the open panel includes Terminals.
- Widths: when the shown panel changes (button, another mod, a space
  switch), the width last kept for that panel comes back
  (`layout.resize {id: "panel", px}`); when the person drags the panel, the
  new width is kept for the panel shown, after a 1s settle following a
  restore. Kept in the mod's `localStorage` under `panel-widths`.
- The terminals carry no `herdr.space` / `herdr.tab` labels, so they belong
  to no space; herdr-core keeps them (`keep`): they survive the window
  closing and come back as a shell after a restart. Exiting their shell ends
  them; a reinstall starts new ones and points the blocks at them.

## Built from

- `tabs-patch.py` (run by `install.sh`): reads the layout's tab bar
  `main.js` and writes `mods/terminals-panel-tabs/main.js`:
  - adds `run` to the `herdr` import when missing;
  - `const enabled = shared("workspace.panels") ?? [...]` becomes
    `[...(that), "terminals"]`;
  - after `this.syncPanel(...)`, a call `terminalsPanelWidth(this, panel, body)`;
  - after the line `.when(... enabled.includes("changes"), el => el.child(panelButton("changes", "Changes", ...)))`,
    the same line for `"terminals"`, `"Terminals"`,
    `mods/pane/split-down.svg`;
  - the `terminalsPanelWidth(v, panel, body)` helper at the end.
  It exits 1 and writes nothing when any spot is missing, or when the tab bar
  already has `panelButton("terminals"`.
- `install.sh`:
  - the tab bar is the layout block with id `tabs`; it copies `mods/<its
    mod>/` whole (minus dotfiles, `*.d.ts`, `jsconfig.json`, `mod.json`),
    patches `main.js`, writes `mod.json` `{ "place": "none", "title": "Tabs
    (terminals-panel)" }` and a `.terminals-panel` marker, and runs
    `herdr-app check`;
  - the layout's `tabs` content becomes `{"mod": "terminals-panel-tabs",
    "props": {...props, "terminals-panel": {mod, props}}}`; a reinstall
    rebuilds from `props["terminals-panel"].mod`;
  - terminals: the panel's current addresses if live, else live terminals
    named `terminals-top` / `terminals-bottom`, else new ones:
    `hc run --bg --keep --no-parent --json --name <name> --cwd "$HOME"`;
  - adds the `terminals` column to `panel-body` when missing; otherwise only
    updates its blocks' `terminal` addresses.
  - `--uninstall` restores the tab bar, removes the column only when its
    blocks are `terminals-top` and `terminals-bottom` (and moves the stack's
    `active` off it), and removes the mod. Terminals are left running.

## Updating it (for agents)

`terminals-panel-tabs` is a copy of another mod (the layout's tab bar) with
an addition, rebuilt by `install.sh`; the layout records the original in the
tab bar block's props under `terminals-panel`.

- Asked to update this mod, or after Herdr or the tab bar's mod updated: run
  `./install.sh` again. Never edit `terminals-panel-tabs`.
- Asked to change the tab bar itself: change the original (or the person's
  own copy), then run `./install.sh`.
- Before installing another mod that sets the layout's tab bar, tell the
  person it will replace this one, and run this `install.sh` again after it.
- When the patch refuses: if the tab bar already has a Terminals button
  (an old copy of this idea), point the `tabs` block back to Herdr's `tabs`
  with the person's agreement and reinstall; if Herdr's tab bar changed,
  update `tabs-patch.py` to its new code, keeping the same button and helper.

## Watch out

- A mod can't import another mod's files: the tab bar must be a copy inside
  this mod's folder. Its own relative imports work because the whole folder
  is copied; its `mods/<name>/...` asset paths still point at the original,
  which stays installed.
- The button only makes sense with the column in the stack: install both,
  remove both.
- Don't hard-code terminal addresses: they belong to one machine. Find them
  by the panel's blocks or by name, and start new ones when gone.
- A reinstall must not start new terminals while the old ones run: check the
  panel's addresses first.
- `hc run` without a program starts the machine's shell; `--no-parent` keeps
  the terminals from ending with whatever ran the install.
- Herdr's own layouts can't be edited: the changes go into a personal copy.

## Done when

- `herdr-app check` passes on the built mod.
- On a copy of Herdr's `main` layout: the install starts two terminals, the
  tab bar shows Terminals after Changes, and the button shows the two
  terminals stacked in the side panel; pressing it again hides them.
- Widening the panel on Terminals and narrowing it on Files: switching between
  them restores each width.
- Closing and reopening the window keeps both terminals and what runs there.
- Running `install.sh` again changes nothing; `--uninstall` puts the tab bar
  back, removes the column and the mod, and leaves the terminals running.
