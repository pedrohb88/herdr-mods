#!/usr/bin/env bash
# Installs claude-resume into the Herdr desktop app (Linux and macOS).
#
#   ./install.sh               on the layout on screen: wrap its pane header
#                              in claude-resume-header (a ↻ beside the header's
#                              own buttons), or, with no pane header, add the
#                              floating block over the tab area; build
#                              claude-resume-menu (Herdr's terminal menu with a
#                              Resume item) and make it the terminal menu;
#                              install `claude-resume` and the hook script, and register
#                              the hook in Claude Code's settings
#   ./install.sh --uninstall   undo all of that (labels already written on
#                              terminals stay; they're harmless)
#
# Run it again to upgrade in place. The Herdr app must be running. Herdr's own
# layouts (main, terminals, win98) can't be edited: duplicate one first
# (Command palette → Duplicate layout) and switch to it.
#
# BIN_DIR (default ~/.local/bin) is where `claude-resume` and the hook script go;
# CLAUDE_CONFIG_DIR (default ~/.claude) is Claude Code's settings folder.
set -euo pipefail

usage() { sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; }
case "${1:-}" in
  "" | --uninstall) ;;
  -h | --help) usage; exit 0 ;;
  *) usage >&2; exit 1 ;;
esac

here=$(cd "$(dirname "$0")" && pwd)
home=${HERDR_APP_HOME:-$HOME/.config/herdr-app}
bin=${BIN_DIR:-$HOME/.local/bin}
claude_settings=${CLAUDE_CONFIG_DIR:-$HOME/.claude}/settings.json
mod=claude-resume
menu=claude-resume-menu
header=claude-resume-header
float='{"id": "claude-resume", "content": {"mod": "claude-resume"}, "edge": "bottom", "align": "end"}'
hook=$bin/herdr-claude-session

die() { echo "claude-resume: $*" >&2; exit 1; }
say() { echo "claude-resume: $*"; }

command -v herdr-app >/dev/null || die "herdr-app is not on PATH"
python3 -c 'import json' 2>/dev/null || die "python3 is needed to edit the layout and settings files"
herdr-app status >/dev/null 2>&1 || die "open the Herdr app first"

# Ours: installed by this script, or a file whose header names it.
ours_mod() { [ -f "$1/.claude-resume" ] || head -n 1 "$1/main.js" 2>/dev/null | grep -q -E '^// claude-resume(-menu|-header)?:'; }
ours_script() { sed -n 2p "$1" 2>/dev/null | grep -q -E '^# (claude-resume|herdr-claude-session|ccr):'; }

# Edits a JSON file with a Python snippet that gets `d` and the arguments.
# A missing file starts as {} when `create` is passed as the first argument.
edit_json() {
  local file=$1 code=$2; shift 2
  python3 -I - "$file" "$code" "$@" <<'EOF'
import json, os, sys
path, code, args = sys.argv[1], sys.argv[2], sys.argv[3:]
path = os.path.realpath(path)  # a symlinked file (dotfiles) stays a symlink
if os.path.exists(path):
    with open(path, encoding="utf-8") as f:
        d = json.load(f)
elif args[:1] == ["create"]:
    d = {}
else:
    print("")
    sys.exit(0)
env = {"d": d, "args": args, "changed": False, "json": json}
exec(code, env)
if env["changed"]:
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with open(path + ".tmp", "w", encoding="utf-8") as f:
        json.dump(env["d"], f, indent=2, ensure_ascii=False)
        f.write("\n")
    os.replace(path + ".tmp", path)
print(env.get("result", ""))
EOF
}

# The layout node that shows the tabs: content {"tab": "active"}.
tree='
root = d.get("root", d)
def tab_block(n):
    if (n.get("content") or {}).get("tab") == "active":
        return n
    for c in n.get("children", []):
        r = tab_block(c)
        if r:
            return r
    return None
def floats(n):
    yield n
    for c in n.get("children", []):
        yield from floats(c)
def header_of(n):
    # the pane header content of the tab block, or None
    h = ((n or {}).get("content") or {}).get("pane", {}).get("header")
    return h.get("content") if isinstance(h, dict) else None
'

# Claude Code hooks: one entry per event, recognized by the script's path.
hooks='
import shlex
events = {"SessionStart": False, "Stop": True, "SessionEnd": False}
def mine(entry):
    return any("herdr-claude-session" in (h.get("command") or "") for h in entry.get("hooks", []))
'

if [ "${1:-}" = --uninstall ]; then
  for f in "$home"/layouts/*.json; do
    [ -f "$f" ] || continue
    r=$(edit_json "$f" "$tree"'
for n in floats(root):
    fl = n.get("floating")
    if fl:
        keep = [x for x in fl if (x.get("content") or {}).get("mod") != "claude-resume"]
        if len(keep) != len(fl):
            if keep: n["floating"] = keep
            else: del n["floating"]
            changed = True
if d.get("terminal_menu") == "claude-resume-menu":
    del d["terminal_menu"]
    changed = True
c = header_of(tab_block(root))
if c and c.get("mod") == "claude-resume-header":
    was = (c.get("props") or {}).get("claude-resume") or {}
    c.clear()
    c["mod"] = was.get("mod") or "pane"
    if was.get("props") is not None:
        c["props"] = was["props"]
    changed = True
result = "restored" if changed else ""
')
    [ -z "$r" ] || say "layout $(basename "$f" .json): header, floating block and terminal menu restored"
  done
  r=$(edit_json "$claude_settings" "$hooks"'
h = d.get("hooks", {})
for ev in events:
    if ev in h:
        keep = [e for e in h[ev] if not mine(e)]
        if len(keep) != len(h[ev]):
            changed = True
            if keep: h[ev] = keep
            else: del h[ev]
result = "removed" if changed else "none of ours"
')
  say "Claude Code hooks: ${r:-no settings file}"
  for s in claude-resume herdr-claude-session ccr; do
    if [ -e "$bin/$s" ]; then
      if ours_script "$bin/$s"; then rm -f "$bin/$s"; say "$bin/$s removed"; else say "$bin/$s is not ours; left alone"; fi
    fi
  done
  for m in "$mod" "$menu" "$header"; do
    if [ -e "$home/mods/$m" ]; then
      if ours_mod "$home/mods/$m"; then rm -rf "${home:?}/mods/$m"; say "mod $m removed"; else say "$home/mods/$m is not ours; left alone"; fi
    fi
  done
  say "uninstalled"
  exit 0
fi

command -v jq >/dev/null || die "jq is needed by claude-resume and the hook (install it with your package manager)"

layout=$(herdr-app status | python3 -c 'import json,sys; print(json.load(sys.stdin)["layout"])')
case $layout in main|terminals|win98) die "the layout on screen ($layout) is one of Herdr's own; duplicate it (Command palette → Duplicate layout), switch to the copy and run this again" ;; esac
layout_file=$home/layouts/$layout.json
[ -f "$layout_file" ] || die "no layout file at $layout_file"

# 1. The scripts, never over someone else's file of the same name.
mkdir -p "$bin"
for s in claude-resume herdr-claude-session; do
  [ ! -e "$bin/$s" ] || ours_script "$bin/$s" || die "$bin/$s exists and is not ours; move it away (or set BIN_DIR) and run this again"
done
case ":$PATH:" in *":$bin:"*) ;; *) say "note: $bin is not on your PATH; add it so \`claude-resume\` works in your shells" ;; esac

# 2. The mods, checked before anything else changes.
stage=$home/mods/.$mod.new
rm -rf "$stage"
for m in "$mod" "$menu" "$header"; do
  [ ! -e "$home/mods/$m" ] || ours_mod "$home/mods/$m" || { rm -rf "$stage"; die "$home/mods/$m exists and is not ours; move it away first"; }
done
mkdir -p "$stage/$mod"
cp "$here/mods/$mod/main.js" "$here/mods/$mod/model.js" "$here/mods/$mod/mod.json" "$stage/$mod/"
echo "Installed by claude-resume/install.sh" > "$stage/$mod/.claude-resume"
herdr-app check "$stage/$mod" || { rm -rf "$stage"; die "herdr-app check failed; nothing changed"; }

# The menu: Herdr's own, as installed now, with the Resume item added. If
# Herdr's menu changed too much for that, the floating block still works and
# the layout keeps Herdr's menu.
with_menu=1
mkdir -p "$stage/$menu"
if python3 -I "$here/menu-patch.py" "$home/mods/menu/main.js" "$stage/$menu/main.js" &&
  printf '%s\n' '{ "place": "none", "overlay": { "width": 300, "height": 260 } }' > "$stage/$menu/mod.json" &&
  echo "Built by claude-resume/install.sh from Herdr's mods/menu" > "$stage/$menu/.claude-resume" &&
  herdr-app check "$stage/$menu"; then
  :
else
  with_menu=0
  rm -rf "${stage:?}/$menu"
  say "couldn't add Resume to Herdr's menu; keeping Herdr's menu (the floating block and claude-resume still work)"
fi

# The pane header: the one the layout uses (or used, before this wrapped it),
# copied whole as base-main.js and its files, wrapped by header/main.js.
# No pane header in the layout: the floating block takes its place.
base=$(edit_json "$layout_file" "$tree"'
c = header_of(tab_block(root))
if c and c.get("mod") == "claude-resume-header":
    c = (c.get("props") or {}).get("claude-resume") or {}
result = (c or {}).get("mod") or ""
')
with_header=0
if [ -n "$base" ]; then
  if [ -f "$home/mods/$base/main.js" ]; then
    mkdir -p "$stage/$header"
    (cd "$home/mods/$base" && find . -type f ! -name '.*' ! -name '*.d.ts' ! -name 'jsconfig.json' ! -name 'mod.json' -print0 |
      while IFS= read -r -d '' f; do mkdir -p "$stage/$header/$(dirname "$f")"; cp "$f" "$stage/$header/$f"; done)
    mv "$stage/$header/main.js" "$stage/$header/base-main.js"
    cp "$here/header/main.js" "$stage/$header/main.js"
    printf '%s\n' '{ "place": "none", "title": "Pane header (claude-resume)" }' > "$stage/$header/mod.json"
    echo "Built by claude-resume/install.sh around mods/$base" > "$stage/$header/.claude-resume"
    if herdr-app check "$stage/$header"; then
      with_header=1
    else
      rm -rf "${stage:?}/$header"
      say "couldn't wrap the pane header ($base); using the floating block instead"
    fi
  else
    say "the layout's pane header mod ($base) isn't installed; using the floating block instead"
  fi
fi

for s in claude-resume herdr-claude-session; do
  install -m 755 "$here/bin/$s" "$bin/$s"
done
# The command was called ccr before (a name claude-code-router uses too).
if [ -e "$bin/ccr" ] && ours_script "$bin/ccr"; then rm -f "$bin/ccr"; say "old ccr command removed (now claude-resume)"; fi
say "claude-resume and herdr-claude-session installed in $bin"

rm -rf "${home:?}/mods/$mod"
mv "$stage/$mod" "$home/mods/$mod"
say "mod installed in $home/mods/$mod"
if [ "$with_menu" = 1 ]; then
  rm -rf "${home:?}/mods/$menu"
  mv "$stage/$menu" "$home/mods/$menu"
  say "terminal menu built in $home/mods/$menu"
fi
if [ "$with_header" = 1 ]; then
  rm -rf "${home:?}/mods/$header"
  mv "$stage/$header" "$home/mods/$header"
  say "pane header built in $home/mods/$header around $base"
fi
rmdir "$stage"

stamp=$(mktemp)
layout_backup=$(mktemp)
cp "$layout_file" "$layout_backup"
trap 'rm -f "$stamp" "$layout_backup"' EXIT

# 3. The layout: the wrapped header (and no floating block), or the floating
#    block over the tab area; and the terminal menu.
r=$(edit_json "$layout_file" "$tree"'
block = json.loads(args[0])
mine = [x for n in floats(root) for x in n.get("floating", []) if x.get("id") == "claude-resume"]
n = tab_block(root)
if mine and (mine[0].get("content") or {}).get("mod") != "claude-resume":
    result = "CLASH"
elif not n:
    result = "NO_TABS"
elif args[2] == "1":
    c = header_of(n)
    if c.get("mod") == "claude-resume-header":
        result = "header already wrapped"
    else:
        was = {"mod": c.get("mod")}
        if "props" in c:
            was["props"] = c["props"]
        props = dict(c.get("props") or {})
        props["claude-resume"] = was
        c.clear()
        c["mod"] = "claude-resume-header"
        c["props"] = props
        changed = True
        result = "header " + str(was["mod"]) + " wrapped"
    for x in floats(root):
        fl = x.get("floating")
        if fl and any((y.get("content") or {}).get("mod") == "claude-resume" for y in fl):
            keep = [y for y in fl if (y.get("content") or {}).get("mod") != "claude-resume"]
            if keep: x["floating"] = keep
            else: del x["floating"]
            changed = True
            result += "; floating block removed"
elif mine:
    result = "floating block already there"
else:
    n.setdefault("floating", []).append(block)
    changed = True
    result = "floating block added over the tab area"
tm = d.get("terminal_menu")
if result not in ("CLASH", "NO_TABS") and args[1] == "1":
    if tm in (None, "menu"):
        d["terminal_menu"] = "claude-resume-menu"
        changed = True
        result += "; terminal menu set"
    elif tm != "claude-resume-menu":
        result += "; terminal menu left as " + tm + " (yours): set \"terminal_menu\": \"claude-resume-menu\" to use ours"
' "$float" "$with_menu" "$with_header")
case $r in
  CLASH) die "layout $layout has a floating block with id claude-resume showing something else; rename it and run this again" ;;
  NO_TABS) die "layout $layout has no tab block ({\"tab\": \"active\"}); add this to the \"floating\" list of the node you want it over:
  $float" ;;
esac
say "layout $layout: $r"

# 4. The hook, in Claude Code's settings.
r=$(edit_json "$claude_settings" "$hooks"'
h = d.setdefault("hooks", {})
added = []
for ev, run_async in events.items():
    lst = h.setdefault(ev, [])
    if any(mine(e) for e in lst):
        continue
    entry = {"type": "command", "command": shlex.quote(args[1]) + " 2>/dev/null || true"}
    if run_async:
        entry["async"] = True
    lst.append({"hooks": [entry]})
    added.append(ev)
    changed = True
result = ("added for " + ", ".join(added)) if added else "already there"
' create "$hook")
say "Claude Code hooks ($claude_settings): $r"

# Herdr writes layout.error when it rejects a layout; only one newer than our edit counts.
sleep 1
if [ -s "$home/layout.error" ] && [ "$home/layout.error" -nt "$stamp" ]; then
  cat "$home/layout.error" >&2
  cp "$layout_backup" "$layout_file"
  say "layout $layout put back as it was"
  die "Herdr rejected the layout edit (see above)"
fi
say "done: sessions started from now on are recorded; restart running Claude Code sessions to pick up the hook"
if [ "$with_header" = 1 ] || [ "$with_menu" = 1 ]; then
  echo
  say "note: these are copies of other mods, with an addition, built now:"
  [ "$with_header" = 1 ] && say "  $header  = $base (your pane header) + the ↻"
  [ "$with_menu" = 1 ] && say "  $menu    = Herdr's menu + Resume"
  say "  They don't follow the originals by themselves: run ./install.sh again after"
  say "  Herdr or $base updates, or after another mod's installer changes the pane"
  say "  header or terminal menu. Edit the originals, never these copies."
fi
