#!/usr/bin/env bash
# Installs agent-space into the Herdr desktop app (Linux and macOS).
#
#   ./install.sh               copy the mod and bind ctrl-alt-n to open it
#   ./install.sh --uninstall   unbind the key and remove the mod
#
# Run it again to upgrade the mod in place. The Herdr app must be running.
# No layout change: the mod is a dialog, opened by the key or the command
# palette ("mod.open agent-space").
set -euo pipefail

usage() { sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; }
case "${1:-}" in
  "" | --uninstall) ;;
  -h | --help) usage; exit 0 ;;
  *) usage >&2; exit 1 ;;
esac

here=$(cd "$(dirname "$0")" && pwd)
home=${HERDR_APP_HOME:-$HOME/.config/herdr-app}
mod=agent-space
key=ctrl-alt-n
action="mod.open:agent-space"

die() { echo "agent-space: $*" >&2; exit 1; }
say() { echo "agent-space: $*"; }

command -v herdr-app >/dev/null || die "herdr-app is not on PATH"
python3 -c 'import json' 2>/dev/null || die "python3 is needed to edit the keys file"
herdr-app status >/dev/null 2>&1 || die "open the Herdr app first"

ours() { [ -f "$1/.agent-space" ] || head -n 1 "$1/main.js" 2>/dev/null | grep -q '^// agent-space:'; }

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

keys=$home/keys.json

if [ "${1:-}" = --uninstall ]; then
  if [ -f "$keys" ]; then
    r=$(edit_json "$keys" '
g = d.get("global", {})
if g.get(args[0]) == args[1]:
    del g[args[0]]
    changed = True
result = "unbound" if changed else "not ours, left alone"
' "$key" "$action")
    say "key $key: $r"
  fi
  if [ ! -e "$home/mods/$mod" ]; then
    say "no mod at $home/mods/$mod"
  elif ours "$home/mods/$mod"; then
    rm -rf "${home:?}/mods/$mod"
    say "mod removed"
  else
    say "$home/mods/$mod is not agent-space; left alone"
  fi
  exit 0
fi

# 1. The mod, checked before anything else changes.
[ ! -e "$home/mods/$mod" ] || ours "$home/mods/$mod" ||
  die "$home/mods/$mod exists and is not agent-space; move it away first"
stage=$home/mods/.$mod.new
rm -rf "$stage"
mkdir -p "$stage/$mod"
cp "$here/mods/$mod/main.js" "$here/mods/$mod/model.js" "$here/mods/$mod/mod.json" "$stage/$mod/"
echo "Installed by agent-space/install.sh" > "$stage/$mod/.agent-space"
herdr-app check "$stage/$mod" || { rm -rf "$stage"; die "herdr-app check failed; nothing changed"; }
rm -rf "${home:?}/mods/$mod"
mv "$stage/$mod" "$home/mods/$mod"
rmdir "$stage"
say "mod installed in $home/mods/$mod"

# 2. The key, only if free. No keys.json yet: Herdr writes it on start, and a
#    file with only this key could stand in for the whole table.
if [ ! -f "$keys" ]; then
  say "key $key: no $keys yet; restart Herdr and run this again, or bind $action yourself"
else
  stamp=$(mktemp)
  backup=$(mktemp)
  cp "$keys" "$backup"
  trap 'rm -f "$stamp" "$backup"' EXIT
  r=$(edit_json "$keys" '
g = d.setdefault("global", {})
k, a = args
# A key bound in a more specific section (terminal, layout:<name>, mod:<name>)
# wins over global there, so it counts as taken too.
other = [s + ": " + str(v[k]) for s, v in d.items() if s != "global" and isinstance(v, dict) and k in v]
if g.get(k) == a and not other:
    result = "already bound"
elif k in g and g.get(k) != a:
    result = "taken by " + str(g[k]) + "; left alone (bind " + a + " yourself)"
elif other:
    result = "taken in " + "; ".join(other) + "; left alone (bind " + a + " yourself)"
else:
    g[k] = a
    changed = True
    result = "bound to open the dialog"
' "$key" "$action")
  say "key $key: $r"
  sleep 1
  if [ -s "$home/keys.error" ] && [ "$home/keys.error" -nt "$stamp" ]; then
    cat "$home/keys.error" >&2
    cp "$backup" "$keys"
    die "Herdr rejected the keys edit (see above); keys.json was put back as it was"
  fi
fi
say "done"
