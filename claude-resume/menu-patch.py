"""Builds claude-resume-menu from Herdr's own terminal menu (mods/menu/main.js).

    python3 menu-patch.py <herdr menu main.js> <output main.js>

The result is Herdr's menu as installed, with one item on top of the
terminal's (pane) menu: "Resume: <session>", shown when the clicked terminal
sits at its shell with a Claude Code session recorded on it (the
claude.session / claude.title labels). Choosing it focuses the terminal and
types `claude-resume` there.

Built at install time from the person's own copy, so Herdr's later changes to
its menu come along on the next install. Exits 1, writing nothing, when the
menu no longer has the spots this patch needs.
"""

import re
import sys

HEADER = (
    "// claude-resume-menu: Herdr's own menu (mods/menu/main.js, copied by\n"
    "// claude-resume/install.sh) with \"Resume: <session>\" on top of the\n"
    "// terminal's menu. Don't edit: install.sh rebuilds it from Herdr's menu.\n"
    "//\n"
)

HELPER = '''
// claude-resume: the clicked terminal's Claude Code session, when it sits at
// its shell and has one, as a menu item.
function claudeResumeItem(term) {
  if (!term?.program?.shell || !term.labels?.["claude.session"]) return [];
  const title = term.labels["claude.title"] || "Claude Code session";
  return [[`Resume: ${title}`, "claude.resume", { terminal: term.address }]];
}
'''


def patch(src):
    out = src

    # `hc` from herdr, to type `claude-resume` into the terminal.
    m = re.search(r'import \{([^}]*)\} from "herdr";', out)
    if not m:
        return None, "no herdr import"
    names = [n.strip() for n in m.group(1).split(",") if n.strip()]
    if "hc" not in names:
        names.append("hc")
    out = out[: m.start()] + "import { " + ", ".join(names) + ' } from "herdr";' + out[m.end():]

    # The item, first in the pane menu. Herdr's code names the clicked
    # terminal `term` there and returns a list.
    pane = re.search(r'case "pane": \{(.*?)\n      return \[\n', out, re.S)
    if not pane or "const term =" not in pane.group(1):
        return None, "no pane menu with `term`"
    at = pane.end()
    out = out[:at] + "        ...claudeResumeItem(term),\n" + out[at:]

    # Choosing it.
    anchor = "    else run(it[1], it[2]);"
    if out.count(anchor) != 1:
        return None, "no `else run(it[1], it[2]);` in choose()"
    out = out.replace(
        anchor,
        '    else if (it[1] === "claude.resume") {\n'
        '      run("pane.focus", { terminal: it[2].terminal });\n'
        '      hc(["send", it[2].terminal, "claude-resume"]).catch(() => {});\n'
        "    }\n" + anchor,
    )

    # A long session name truncates instead of widening the menu (optional).
    out = out.replace(".child(div().flex_1().child(it[0]))", ".child(div().flex_1().min_w(0).truncate().child(it[0]))")

    return HEADER + out.rstrip("\n") + "\n" + HELPER, None


def main():
    if len(sys.argv) != 3:
        print(__doc__.strip(), file=sys.stderr)
        sys.exit(2)
    with open(sys.argv[1]) as f:
        src = f.read()
    out, why = patch(src)
    if out is None:
        print(f"Herdr's menu changed ({why}); can't add the Resume item", file=sys.stderr)
        sys.exit(1)
    with open(sys.argv[2], "w") as f:
        f.write(out)


if __name__ == "__main__":
    main()
