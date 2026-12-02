#!/usr/bin/env bash
# Installs terminals-panel into the Herdr desktop app (Linux and macOS).
#
#   ./install.sh               on the layout on screen: build
#                              terminals-panel-tabs (its tab bar with a
#                              Terminals button and per-panel widths) and use
#                              it; add a Terminals panel (two terminals,
#                              stacked) to the side panel next to Files and
#                              Changes, creating the two terminals if needed
#   ./install.sh --uninstall   put the original tab bar back and take the
#                              panel out (the two terminals keep running; it
#                              says how to end them)
#
# Run it again to upgrade, or after Herdr or your tab bar updates. The Herdr
# app must be running. Herdr's own layouts (main, terminals, win98) can't be
# edited: duplicate one first (Command palette → Duplicate layout) and switch
# to it.
set -euo pipefail

usage() { sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; }
case "${1:-}" in
  "" | --uninstall) ;;
  -h | --help) usage; exit 0 ;;
  *) usage >&2; exit 1 ;;
esac

here=$(cd "$(dirname "$0")" && pwd)
home=${HERDR_APP_HOME:-$HOME/.config/herdr-app}
tabs=terminals-panel-tabs
names=(terminals-top terminals-bottom)

die() { echo "terminals-panel: $*" >&2; exit 1; }
say() { echo "terminals-panel: $*"; }

command -v herdr-app >/dev/null || die "herdr-app is not on PATH"
hc=$(command -v hc || echo "$HOME/.local/bin/hc")
[ -x "$hc" ] || die "hc (herdr-core's command) is not on PATH"
python3 -c 'import json' 2>/dev/null || die "python3 is needed to edit the layout"
herdr-app status >/dev/null 2>&1 || die "open the Herdr app first"

ours_mod() { [ -f "$1/.terminals-panel" ] || head -n 1 "$1/main.js" 2>/dev/null | grep -q '^// terminals-panel-tabs:'; }

# Edits a JSON file with a Python snippet that gets `d` and the arguments.
edit_json() {
  local file=$1 code=$2; shift 2
  python3 -I - "$file" "$code" "$@" <<'EOF'
import json, os, sys
path, code, args = sys.argv[1], sys.argv[2], sys.argv[3:]
path = os.path.realpath(path)  # a symlinked file (dotfiles) stays a symlink
with open(path, encoding="utf-8") as f:
    d = json.load(f)
env = {"d": d, "args": args, "changed": False, "json": json}
exec(code, env)
if env["changed"]:
    with open(path + ".tmp", "w", encoding="utf-8") as f:
        json.dump(env["d"], f, indent=2, ensure_ascii=False)
        f.write("\n")
    os.replace(path + ".tmp", path)
print(env.get("result", ""))
EOF
}

# Layout helpers: find a node by id; the tab bar is the block with id "tabs"
# (Herdr's layouts name it so); the panel stack is "panel-body".
tree='
root = d.get("root", d)
def find(n, i):
    if n.get("id") == i:
        return n
    for c in n.get("children", []):
        r = find(c, i)
        if r:
            return r
    return None
def ours_column(n):
    ids = [c.get("id") for c in (n or {}).get("children", [])]
    return ids == ["terminals-top", "terminals-bottom"]
'

if [ "${1:-}" = --uninstall ]; then
  for f in "$home"/layouts/*.json; do
    [ -f "$f" ] || continue
    r=$(edit_json "$f" "$tree"'
done = []
bar = find(root, "tabs")
c = (bar or {}).get("content") or {}
if c.get("mod") == "terminals-panel-tabs":
    was = (c.get("props") or {}).get("terminals-panel") or {}
    c.clear()
    c["mod"] = was.get("mod") or "tabs"
    if was.get("props") is not None:
        c["props"] = was["props"]
    changed = True
    done.append("tab bar " + c["mod"] + " back")
body = find(root, "panel-body")
col = find(body, "terminals") if body else None
if col and ours_column(col):
    body["children"] = [x for x in body["children"] if x is not col]
    if body.get("active") == "terminals":
        body["active"] = body["children"][0]["id"] if body["children"] else None
    changed = True
    done.append("Terminals panel removed")
elif col:
    done.append("Terminals panel left (not made by this script)")
result = ", ".join(done)
')
    [ -z "$r" ] || say "layout $(basename "$f" .json): $r"
    case $r in *"Terminals panel removed"*) removed_panel=1 ;; esac
  done
  if [ -e "$home/mods/$tabs" ]; then
    if ours_mod "$home/mods/$tabs"; then rm -rf "${home:?}/mods/$tabs"; say "mod $tabs removed"; else say "$home/mods/$tabs is not ours; left alone"; fi
  fi
  say "uninstalled"
  [ -z "${removed_panel:-}" ] || say "the panel's terminals keep running; end them if you don't need them: hc kill ${names[0]}; hc kill ${names[1]}"
  exit 0
fi

layout=$(herdr-app status | python3 -c 'import json,sys; print(json.load(sys.stdin)["layout"])')
case $layout in main|terminals|win98) die "the layout on screen ($layout) is one of Herdr's own; duplicate it (Command palette → Duplicate layout), switch to the copy and run this again" ;; esac
layout_file=$home/layouts/$layout.json
[ -f "$layout_file" ] || die "no layout file at $layout_file"

# 1. What the layout has: its tab bar (or the one we wrapped) and the panel.
info=$(edit_json "$layout_file" "$tree"'
bar = find(root, "tabs")
c = (bar or {}).get("content") or {}
base = c.get("mod") or ""
if base == "terminals-panel-tabs":
    base = ((c.get("props") or {}).get("terminals-panel") or {}).get("mod") or ""
body = find(root, "panel-body")
col = find(body, "terminals") if body else None
addrs = [((x.get("content") or {}).get("terminal") or "") for x in (col or {}).get("children", [])]
result = json.dumps({"base": base, "stack": bool(body and body.get("type") == "stack"), "column": bool(col), "addrs": addrs})
')
base=$(python3 -c 'import json,sys; print(json.loads(sys.argv[1])["base"])' "$info")
[ -n "$base" ] || die "layout $layout has no tab bar block (id \"tabs\"); this mod adds its button there"
python3 -c 'import json,sys; sys.exit(0 if json.loads(sys.argv[1])["stack"] else 1)' "$info" ||
  die "layout $layout has no side panel stack (id \"panel-body\", where Files and Changes live)"
[ -f "$home/mods/$base/main.js" ] || die "the tab bar mod ($base) isn't installed"
[ ! -e "$home/mods/$tabs" ] || ours_mod "$home/mods/$tabs" || die "$home/mods/$tabs exists and is not ours; move it away first"

# 2. The tab bar: a copy of the layout's, patched and checked before anything
#    changes.
stage=$home/mods/.$tabs.new
rm -rf "$stage"
mkdir -p "$stage/$tabs"
(cd "$home/mods/$base" && find . -type f ! -name '.*' ! -name '*.d.ts' ! -name 'jsconfig.json' ! -name 'mod.json' -print0 |
  while IFS= read -r -d '' f; do mkdir -p "$stage/$tabs/$(dirname "$f")"; cp "$f" "$stage/$tabs/$f"; done)
if ! python3 -I "$here/tabs-patch.py" "$home/mods/$base/main.js" "$stage/$tabs/main.js"; then
  rm -rf "$stage"
  die "nothing changed. Your tab bar is $base; if it's an old copy of Herdr's, point the layout's \"tabs\" block back to Herdr's (\"tabs\") and run this again"
fi
printf '%s\n' '{ "place": "none", "title": "Tabs (terminals-panel)" }' > "$stage/$tabs/mod.json"
echo "Built by terminals-panel/install.sh from mods/$base" > "$stage/$tabs/.terminals-panel"
herdr-app check "$stage/$tabs" || { rm -rf "$stage"; die "herdr-app check failed; nothing changed"; }

# 3. The two terminals: the ones the panel shows if they're still running,
#    else ours by name, else new ones (kept by herdr-core: they survive the
#    window closing and come back after a restart).
alive() { [ -n "$1" ] && [ "$("$hc" get "$1" --json 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin).get("state",""))' 2>/dev/null)" = live ]; }
addrs=()
while IFS= read -r a; do addrs+=("$a"); done < <(python3 -c 'import json,sys; [print(a) for a in json.loads(sys.argv[1])["addrs"]]' "$info")
terms=()
for i in 0 1; do
  a=${addrs[$i]:-}
  if alive "$a"; then terms+=("$a"); continue; fi
  if alive "${names[$i]}"; then
    terms+=("$("$hc" get "${names[$i]}" --json | python3 -c 'import json,sys; print(json.load(sys.stdin)["address"])')"); continue
  fi
  t=$("$hc" run --bg --keep --no-parent --json --name "${names[$i]}" --cwd "$HOME" | python3 -c 'import json,sys; print(json.load(sys.stdin)["address"])') ||
    { rm -rf "$stage"; die "couldn't start a terminal with hc run"; }
  terms+=("$t")
  say "terminal ${names[$i]} started ($t)"
done

rm -rf "${home:?}/mods/$tabs"
mv "$stage/$tabs" "$home/mods/$tabs"
rmdir "$stage"
say "tab bar built in $home/mods/$tabs from $base"

# 4. The layout: our tab bar (remembering the original) and the panel.
stamp=$(mktemp)
backup=$(mktemp)
cp "$layout_file" "$backup"
trap 'rm -f "$stamp" "$backup"' EXIT
r=$(edit_json "$layout_file" "$tree"'
done = []
c = find(root, "tabs")["content"]
if c.get("mod") != "terminals-panel-tabs":
    was = {"mod": c.get("mod")}
    if "props" in c:
        was["props"] = c["props"]
    props = dict(c.get("props") or {})
    props["terminals-panel"] = was
    c.clear()
    c["mod"] = "terminals-panel-tabs"
    c["props"] = props
    changed = True
    done.append("tab bar " + str(was["mod"]) + " wrapped")
body = find(root, "panel-body")
col = find(body, "terminals")
def block(i, addr):
    return {"id": i, "type": "block", "content": {"terminal": addr}, "size": {"weight": 1}, "min": 80,
            "background": "background", "border": {"width": 1, "color": "border"}, "radius": 10}
if not col:
    body["children"].append({"id": "terminals", "type": "column", "gap": 8,
        "children": [block("terminals-top", args[0]), block("terminals-bottom", args[1])]})
    changed = True
    done.append("Terminals panel added")
else:
    for x, addr in zip(col.get("children", []), args):
        cc = x.get("content") or {}
        if "terminal" in cc and cc["terminal"] != addr:
            cc["terminal"] = addr
            changed = True
            done.append(x.get("id", "?") + " now shows " + addr)
    if not done or done[-1].startswith("tab bar"):
        done.append("Terminals panel already there")
result = ", ".join(done)
' "${terms[0]}" "${terms[1]}")
say "layout $layout: $r"

# Herdr writes layout.error when it rejects a layout; only one newer than our edit counts.
sleep 1
if [ -s "$home/layout.error" ] && [ "$home/layout.error" -nt "$stamp" ]; then
  cat "$home/layout.error" >&2
  cp "$backup" "$layout_file"
  die "Herdr rejected the layout edit (see above); the layout was put back as it was"
fi
say "done: the Terminals button is next to Files and Changes"
echo
say "note: $tabs is a copy of your tab bar ($base) with the Terminals button added."
say "  It doesn't follow $base by itself: run ./install.sh again after Herdr or $base"
say "  updates, or after another mod's installer changes the tab bar. Edit the"
say "  original, never this copy."
