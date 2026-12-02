# agent-space

A dialog for the [Herdr](https://herdr.dev) desktop app that opens a git
worktree, or any folder, as a new space already arranged: one tab with a
coding agent on top and a shell below.

![agent-space](preview.png)

- `ctrl-alt-n` opens it on the worktrees of the focused space's repo, plus
  "Choose another folder…". Type to filter by branch or path.
- The agent row lists the agents Herdr finds installed (Claude Code, Codex,
  Cursor, ...) and "Shell only". Tab or a click picks one; the choice is
  remembered.
- A space already open on that folder is selected instead of opening twice.

Herdr's own New / Open worktree makes the checkout and the space; this mod
is for opening one with your working arrangement in one step. It runs `git
worktree list` in the focused folder; it doesn't reach the network. Local
folders only: in a space on another machine it lists no worktrees.

## Requirements

- The Herdr desktop app on Linux or macOS, and `git`.
- For `install.sh`: `bash`, `python3` and `herdr-app` on the `PATH`.

## Install

**With an agent.** In Herdr, ask your coding agent:

> Add the Herdr mod from https://github.com/pedrohb88/herdr-mods/tree/main/agent-space,
> following its RECIPE.md.

**With the script** (no layout change needed):

```sh
git clone https://github.com/pedrohb88/herdr-mods
cd herdr-mods/agent-space
./install.sh              # install or upgrade
./install.sh --uninstall  # remove the key and the mod
```

It copies the mod to `~/.config/herdr-app/mods/agent-space`, checks it, and
binds `ctrl-alt-n` to `mod.open:agent-space` if the key is free. Note that
Herdr treats an edited `keys.json` as yours: new default shortcuts from later
Herdr releases are no longer added to it.

## Keys

| | |
|---|---|
| type | filter |
| ↑ / ↓ | choose |
| Tab / Shift+Tab | next / previous agent |
| Enter or a click | open |
| Esc | close |

## Development

```sh
npm test                                  # from the repo root
herdr-app check agent-space/mods/agent-space
```
