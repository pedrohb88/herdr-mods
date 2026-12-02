# terminals-panel

A **Terminals** panel for the [Herdr](https://herdr.dev) desktop app's side
panel, next to Files and Changes: two terminals, stacked, that stay the same
whichever space you're in. Handy for a long-running agent, a log, a server or
a scratch shell you want at hand everywhere.

![terminals-panel](preview.png)

- A **Terminals** button in the tab bar, beside Files and Changes, shows and
  hides it, like they do (and the side panel is remembered per space, as
  Herdr does).
- Each side panel keeps **its own width**: Files can stay narrow while
  Terminals is wide; dragging the panel sets the width for the one shown.
- The two terminals don't belong to any space or tab. herdr-core keeps them
  running when the window closes and brings them back (with a shell, in the
  last folder) after a restart. Exiting their shell ends them; run
  `install.sh` again to get new ones.

It runs `hc` (herdr-core's CLI) at install to start the terminals. The mod
itself runs no programs and doesn't reach the network.

## It copies your tab bar: keep it in step

Herdr gives mods no way to add a button to another mod, so the tab bar this
mod uses is **a copy of the tab bar your layout uses, with the button
added**, built by `install.sh` on your machine:

| Built mod | Copy of | Addition |
|---|---|---|
| `terminals-panel-tabs` | your layout's tab bar (the block with id `tabs`: Herdr's `tabs`, or your own) | the Terminals button, and a width per side panel |

What that means for you:

- **It doesn't follow the original by itself.** When Herdr updates its tab
  bar (or you update yours), the copy keeps the old version until you run
  `./install.sh` again. Run it after updating Herdr.
- **Other installers may undo it.** A mod whose installer sets the layout's
  tab bar replaces ours: the button goes away until you run `./install.sh`
  again, after theirs.
- **Your own versions win.** A tab bar of your own is copied like Herdr's.
  If it already has a Terminals button (an older copy of this idea), the
  script stops without changing anything: point the layout's `tabs` block
  back to Herdr's `"tabs"`, or remove the button from yours, and run it
  again. Edit the original, never `terminals-panel-tabs`: it's rebuilt on
  every install. An existing `terminals` panel in your layout is kept as it
  is (the script only points it at running terminals).
- **If something looks off**, `./install.sh --uninstall` puts the original
  tab bar back; then you can install again.

## Requirements

- The Herdr desktop app on Linux or macOS, with `hc` on the `PATH`.
- A layout with a side panel like Herdr's own: a stack with id `panel-body`
  (where Files and Changes live, in a column with id `panel`) and a tab bar
  block with id `tabs`. Herdr's `main` layout has both.
- For `install.sh`: `bash`, `python3` and `herdr-app` on the `PATH`.

## Install

**With an agent.** In Herdr, ask your coding agent:

> Add the Herdr mod from https://github.com/pedrohb88/herdr-mods/tree/main/terminals-panel,
> following its RECIPE.md.

**With the script.** With the Herdr app open, on a personal layout (Herdr's
own layouts can't be edited: duplicate one first from the command palette,
then switch to the copy):

```sh
git clone https://github.com/pedrohb88/herdr-mods
cd herdr-mods/terminals-panel
./install.sh              # install or upgrade (run again after Herdr updates)
./install.sh --uninstall  # put the original tab bar back, remove the panel
```

It:

- builds `~/.config/herdr-app/mods/terminals-panel-tabs` from your tab bar,
  checks it, and makes the layout's `tabs` block use it (remembering the
  original, which `--uninstall` puts back);
- adds a `terminals` column with two terminal blocks to the side panel stack,
  unless one is there;
- starts two terminals, `terminals-top` and `terminals-bottom`, in your home
  folder, unless the panel already shows running ones. `--uninstall` leaves
  them running and says how to end them (`hc kill terminals-top`).

## Development

```sh
python3 terminals-panel/tabs-patch.py ~/.config/herdr-app/mods/tabs/main.js /tmp/tabs.js
herdr-app check ~/.config/herdr-app/mods/terminals-panel-tabs   # built by install.sh
```
