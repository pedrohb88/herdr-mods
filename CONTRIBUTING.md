# Adding a mod

Every mod here is meant for anyone's Herdr, not for one machine. A mod that
only works with one person's layout, folders or other mods doesn't belong
here until it's made general.

## A mod's folder

```
<name>/
  README.md        what it does, requirements, install, keys, what it changes
  RECIPE.md        the brief to rebuild it (Herdr's format, below)
  preview.png      a screenshot of the mod alone, with sample data
  install.sh       install / upgrade / --uninstall
  keys.json        the keys it expects, if any ({"global": {...}})
  mods/<name>/     what install copies into ~/.config/herdr-app/mods/
    main.js        the view (default export extends View)
    model.js       the pure logic, when there is any
    mod.json
  test/            node:test unit tests of model.js
  bin/, docs/      scripts it installs, design notes (optional)
```

The folder name, the mod's name and the first line of `main.js`
(`// <name>: ...`) match: the install script uses that line to recognize
its own mod.

## Rules

- **General.** Read what you need from Herdr (`terminals()`, `panes()`,
  `knownAgents()`, `theme()`, ...) instead of assuming a layout, a program
  or a folder. Choices a person may want different are props, a remembered
  choice in `localStorage`, or a documented setting, never a constant edited
  by hand.
- **Nothing personal.** No names, hostnames, home paths, branch names, tasks,
  tokens or internal URLs in code, docs, tests or previews. Take previews
  with sample data and crop them to the mod.
- **Stand alone.** A mod can't import another mod's files (Herdr refuses
  paths outside the mod's folder), so don't build on one. Prefer what Herdr
  offers for composition: a block, a floating block, a pane, a dialog. Don't
  ship a copy of one of Herdr's own mods with a change: it drifts from
  Herdr's. When an item must live inside one of them (the terminal menu
  replaces Herdr's whole menu; a pane header is one mod), build it at
  install time from the person's installed copy: patch it, refusing cleanly
  when it no longer fits (`claude-resume/menu-patch.py`), or copy it whole
  and wrap its class (`claude-resume/header/`). Record what was replaced so
  `--uninstall` puts it back. Such a mod says so plainly, in three places:
  a README section listing each copy (what it copies, what it adds) and
  telling the person when to run `install.sh` again, what other mods may
  undo it, and how to handle their own version of the copied mod; an
  "Updating it (for agents)" section in `RECIPE.md`; and the end of
  `install.sh`'s output.
- **Theme colors** from `theme()`, so it follows light and dark.
- **Say what it touches.** The README says whether the mod reaches the
  network, runs programs (`exec`, `hc`) or reads or writes files outside its
  folder, and what `install.sh` changes outside Herdr.

## install.sh

Bash, Linux and macOS, `python3` for JSON edits. It:

- checks its requirements and that the Herdr app is running;
- stages the mod, runs `herdr-app check` on it, and only then replaces the
  installed copy (marked with a `.<name>` file);
- never overwrites what isn't its own (a mod, a script, a key, a layout
  block with the same name or id): it stops and says what to move;
- edits only the layout on screen, and refuses Herdr's own layouts;
- binds keys only when they're free, and checks `*.error` after editing;
- is idempotent (running it again upgrades) and `--uninstall` undoes every
  change it made, everywhere.

## RECIPE.md

Herdr's format, written from the real files: `# Name`, a paragraph and the
preview, then **What you see**, **How it behaves**, **Built from**, **Watch
out** and **Done when**. Exact over vague, and nothing the build doesn't do.

## Before a pull request

```sh
npm test
herdr-app check <name>/mods/<name>
./<name>/install.sh && ./<name>/install.sh --uninstall && ./<name>/install.sh
```

Then use it in the app: what `herdr-app check` can't see (layout, async
states, clicks) only shows there. Add the mod to the table in the README.
