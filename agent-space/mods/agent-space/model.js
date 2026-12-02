// agent-space: the pure parts (test/model.test.mjs).

// `git worktree list --porcelain` → [{path, branch}]. A detached checkout's
// branch is "detached"; a bare one is left out (nothing to run an agent in).
export function parseWorktrees(text) {
  return (text ?? "")
    .split(/\n\s*\n/)
    .map((block) => {
      const path = /^worktree (.+)$/m.exec(block)?.[1];
      if (!path || /^bare$/m.test(block)) return null;
      const branch = /^branch refs\/heads\/(.+)$/m.exec(block)?.[1] ?? (/^detached$/m.test(block) ? "detached" : "");
      return { path, branch };
    })
    .filter(Boolean);
}

// Items matching every typed word, in branch or path. Items marked `pick`
// (the folder picker) always stay, so there is something to choose.
export function filterItems(items, query) {
  const words = (query ?? "").toLowerCase().split(/\s+/).filter(Boolean);
  return (items ?? []).filter((item) => {
    if (item.pick || !words.length) return true;
    const text = `${item.branch ?? ""} ${item.path ?? ""}`.toLowerCase();
    return words.every((w) => text.includes(w));
  });
}

// The choices for what runs on top: each installed agent, then a plain
// shell. `remembered` is the key picked last time; else the first agent
// (Herdr lists the most picked first).
export const SHELL = { key: "shell", name: "Shell only", run: null };

export function agentChoices(agents) {
  return [...(agents ?? []).filter((a) => a.installed && a.run?.length), SHELL];
}

export function initialChoice(choices, remembered) {
  const i = choices.findIndex((c) => c.key === remembered);
  return i >= 0 ? i : 0;
}

// `~` for the home folder, for display.
export function tilde(path, home) {
  if (!path || !home) return path ?? "";
  return path === home ? "~" : path.startsWith(home + "/") ? "~" + path.slice(home.length) : path;
}
