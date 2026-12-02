// claude-resume: which terminals of a tab have a Claude Code session to
// resume. Pure, so it can be tested outside Herdr (test/model.test.mjs).

export const UNNAMED = "Claude Code session";

// The tab's terminal panes, in the tab's order, that sit at their shell
// (no program running over it) and have a session recorded by the
// herdr-claude-session hook (the claude.session label).
export function resumable(terminals, panes, tab) {
  if (!tab) return [];
  const byAddress = new Map((terminals ?? []).map((t) => [t.address, t]));
  return (panes ?? [])
    .filter((p) => p.tab === tab && p.terminal)
    .map((p) => {
      const t = byAddress.get(p.terminal);
      const session = t?.labels?.["claude.session"];
      if (!session || !t.program?.shell) return null;
      return {
        pane: p.pane,
        terminal: t.address,
        session,
        title: t.labels["claude.title"] || UNNAMED,
        focused: Boolean(p.focused),
      };
    })
    .filter(Boolean);
}
