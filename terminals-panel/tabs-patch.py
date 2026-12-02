"""Builds terminals-panel-tabs from the tab bar a layout uses (its main.js).

    python3 tabs-patch.py <tab bar main.js> <output main.js>

The result is that tab bar as installed, with:

- a "Terminals" button beside Files and Changes, which shows the side
  panel's `terminals` child (the panel stack `panel-body`), like they do;
- each panel remembering its own width (Files narrow, Terminals wide...):
  switching panels restores the width last dragged for that one.

Built at install time from the person's own copy, so the tab bar's later
changes (a Herdr release) come along on the next install. Works with tab bars
built like Herdr's own (`tabs`, `sheet-tabs`). Exits 1, writing nothing, when
the tab bar doesn't have the spots this patch needs.
"""

import re
import sys

HEADER = (
    "// terminals-panel-tabs: the layout's own tab bar (copied by\n"
    "// terminals-panel/install.sh) with a Terminals panel button and per-panel\n"
    "// widths. Don't edit: install.sh rebuilds it from the original tab bar.\n"
    "//\n"
)

HELPER = '''
// terminals-panel: each side panel keeps its own width. When the shown panel
// changes, its last width comes back; when the person drags the panel, the
// new width is kept for that panel. State lives on the view `v`.
function terminalsPanelWidth(v, panel, body) {
  if (!panel || !body) return;
  if (!v.tpWidths) {
    try { v.tpWidths = JSON.parse(localStorage.getItem("panel-widths") ?? "{}") || {}; } catch { v.tpWidths = {}; }
  }
  const active = panel.hidden ? null : body.active ?? null;
  const px = panel.size?.px;
  if (active !== v.tpActive) {
    v.tpActive = active;
    const want = active && v.tpWidths[active];
    if (want && want !== px) {
      run("layout.resize", { id: "panel", px: want });
      v.tpSettle = Date.now() + 1000;
    }
    return;
  }
  if (!active || !px || Date.now() < (v.tpSettle ?? 0) || v.tpWidths[active] === px) return;
  v.tpWidths[active] = px;
  try { localStorage.setItem("panel-widths", JSON.stringify(v.tpWidths)); } catch {}
}
'''


def patch(src):
    if 'panelButton("terminals"' in src:
        return None, "it already has a Terminals button (an older copy of a tab bar?)"
    out = src

    # `run` from herdr, for the width helper.
    m = re.search(r'import \{([^}]*)\} from "herdr";', out)
    if not m:
        return None, "no herdr import"
    names = [n.strip() for n in m.group(1).split(",") if n.strip()]
    if "run" not in names:
        names.append("run")
    out = out[: m.start()] + "import { " + ", ".join(names) + ' } from "herdr";' + out[m.end():]

    # The panels it offers: Herdr's list, plus terminals.
    m = re.search(r'const enabled = (shared\("workspace\.panels"\) \?\? \[[^\]]*\]);', out)
    if not m:
        return None, "no `const enabled = shared(\"workspace.panels\") ?? [...]`"
    out = out[: m.start()] + f'const enabled = [...({m.group(1)}), "terminals"];' + out[m.end():]

    # Widths, right after it syncs the panel.
    m = re.search(r'\n([ \t]*)this\.syncPanel\([^)]*\);', out)
    if not m:
        return None, "no `this.syncPanel(...)` call"
    out = out[: m.end()] + f"\n{m.group(1)}terminalsPanelWidth(this, panel, body);" + out[m.end():]

    # The button, after Changes, drawn the same way.
    m = re.search(
        r'\n([ \t]*\.when\((.*?)enabled\.includes\("changes"\), el => el\.child\(panelButton\("changes", "Changes", "[^"]+"\)\)\))',
        out,
    )
    if not m:
        return None, "no Changes panel button"
    line = m.group(1)
    line = line.replace('enabled.includes("changes")', 'enabled.includes("terminals")')
    line = re.sub(r'panelButton\("changes", "Changes", "[^"]+"\)', 'panelButton("terminals", "Terminals", "mods/pane/split-down.svg")', line)
    out = out[: m.end()] + "\n" + line + out[m.end():]

    return HEADER + out.rstrip("\n") + "\n" + HELPER, None


def main():
    if len(sys.argv) != 3:
        print(__doc__.strip(), file=sys.stderr)
        sys.exit(2)
    with open(sys.argv[1], encoding="utf-8") as f:
        src = f.read()
    out, why = patch(src)
    if out is None:
        print(f"can't add the Terminals button to this tab bar: {why}", file=sys.stderr)
        sys.exit(1)
    with open(sys.argv[2], "w", encoding="utf-8") as f:
        f.write(out)


if __name__ == "__main__":
    main()
