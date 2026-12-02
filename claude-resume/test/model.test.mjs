import { test } from "node:test";
import assert from "node:assert/strict";
import { resumable, UNNAMED } from "../mods/claude-resume/model.js";

const shell = { key: "bash", shell: true };
const claude = { key: "claude", shell: false };

const terminals = [
  { address: "t1", program: shell, labels: { "claude.session": "s1", "claude.title": "Fix login" } },
  { address: "t2", program: claude, labels: { "claude.session": "s2", "claude.title": "Running" } },
  { address: "t3", program: shell, labels: {} },
  { address: "t4", program: shell, labels: { "claude.session": "s4", "claude.title": "" } },
  { address: "t5", program: shell, labels: { "claude.session": "s5" } },
];
const panes = [
  { pane: "p1", tab: "A", terminal: "t1", focused: true },
  { pane: "p2", tab: "A", terminal: "t2" },
  { pane: "p3", tab: "A", terminal: "t3" },
  { pane: "p4", tab: "A", terminal: "t4" },
  { pane: "p5", tab: "B", terminal: "t5" },
  { pane: "m1", tab: "A", terminal: null, mod: "files" },
];

test("only the tab's shells with a recorded session", () => {
  assert.deepEqual(resumable(terminals, panes, "A"), [
    { pane: "p1", terminal: "t1", session: "s1", title: "Fix login", focused: true },
    { pane: "p4", terminal: "t4", session: "s4", title: UNNAMED, focused: false },
  ]);
  assert.deepEqual(resumable(terminals, panes, "B").map((x) => x.terminal), ["t5"]);
});

test("no tab or no data: nothing", () => {
  assert.deepEqual(resumable(terminals, panes, null), []);
  assert.deepEqual(resumable(undefined, undefined, "A"), []);
});
