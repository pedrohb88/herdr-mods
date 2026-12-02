import { test } from "node:test";
import assert from "node:assert/strict";
import * as M from "../mods/agent-space/model.js";

test("parseWorktrees reads paths and branches, skips bare checkouts", () => {
  const text = [
    "worktree /repo\nHEAD abc\nbranch refs/heads/main",
    "worktree /repo/.wt/feat-x\nHEAD def\nbranch refs/heads/feat/x",
    "worktree /repo/.wt/old\nHEAD 123\ndetached",
    "worktree /srv/bare.git\nbare",
    "",
  ].join("\n\n");
  assert.deepEqual(M.parseWorktrees(text), [
    { path: "/repo", branch: "main" },
    { path: "/repo/.wt/feat-x", branch: "feat/x" },
    { path: "/repo/.wt/old", branch: "detached" },
  ]);
  assert.deepEqual(M.parseWorktrees(""), []);
});

test("filterItems needs every word, keeps the picker", () => {
  const items = [
    { path: "/repo", branch: "main" },
    { path: "/repo/.wt/feat-login", branch: "feat/login" },
    { pick: true },
  ];
  assert.equal(M.filterItems(items, "").length, 3);
  assert.deepEqual(M.filterItems(items, "FEAT wt").map((i) => i.branch ?? "pick"), ["feat/login", "pick"]);
  assert.deepEqual(M.filterItems(items, "nothing").map((i) => i.pick), [true]);
});

test("agentChoices lists installed agents, then the shell", () => {
  const agents = [
    { key: "claude", name: "Claude Code", run: ["claude"], installed: true },
    { key: "codex", name: "Codex", run: ["codex"], installed: false },
    { key: "odd", name: "Odd", run: [], installed: true },
  ];
  const choices = M.agentChoices(agents);
  assert.deepEqual(choices.map((c) => c.key), ["claude", "shell"]);
  assert.equal(M.initialChoice(choices, "shell"), 1);
  assert.equal(M.initialChoice(choices, "gone"), 0);
  assert.deepEqual(M.agentChoices(undefined).map((c) => c.key), ["shell"]);
});

test("tilde shortens the home folder only", () => {
  assert.equal(M.tilde("/home/u", "/home/u"), "~");
  assert.equal(M.tilde("/home/u/x", "/home/u"), "~/x");
  assert.equal(M.tilde("/home/user2/x", "/home/u"), "/home/user2/x");
});
