# herdr-mods

Mods for the [Herdr](https://herdr.dev) desktop app. Each folder is one mod,
self-contained: its code, an install script, a README and a `RECIPE.md` (the
brief an agent can rebuild it from).

| Mod | What it does |
|---|---|
| [tasks-notes](tasks-notes) | A tasks and notes panel in the left sidebar, under Agents, kept in one JSON file. |
| [claude-resume](claude-resume) | Ties each terminal to its last Claude Code session and shows when one is there to resume: a small ↻ in the pane header, a Resume item in the right-click menu, and `claude-resume`. |
| [agent-space](agent-space) | A dialog (`ctrl-alt-n`) that opens a git worktree or folder as a new space with an agent on top and a shell below. |
| [terminals-panel](terminals-panel) | A Terminals panel in the side panel, next to Files and Changes: two terminals that stay the same in every space. |

| tasks-notes | claude-resume | agent-space | terminals-panel |
|---|---|---|---|
| ![tasks-notes](tasks-notes/preview.png) | ![claude-resume](claude-resume/preview.png) | ![agent-space](agent-space/preview.png) | ![terminals-panel](terminals-panel/preview.png) |

## Install a mod

**With an agent (the Herdr way).** In Herdr, ask your coding agent:

> Add the Herdr mod from https://github.com/pedrohb88/herdr-mods/tree/main/claude-resume,
> following its RECIPE.md.

**With the script.** With the Herdr app open:

```sh
git clone https://github.com/pedrohb88/herdr-mods
cd herdr-mods/claude-resume
./install.sh              # install or upgrade
./install.sh --uninstall  # remove it
```

Mods that add a panel or a floating block need a personal layout on screen:
Herdr's own layouts (`main`, `terminals`, `win98`) can't be edited, so
duplicate one first (Command palette → Duplicate layout) and switch to it.
Each mod's README says what its script changes.

## Requirements

The Herdr desktop app on Linux or macOS (Windows is untested), and for the
install scripts `bash`, `python3` and `herdr-app` on the `PATH`. Some mods
need more (`jq`, Claude Code); their READMEs say so.

## Development

```sh
npm test                                  # every mod's unit tests (node:test)
herdr-app check <mod>/mods/<mod>          # load a mod once and report problems
```

Adding or changing a mod: [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
