// agent-space: open a git worktree (or any folder) as a space, already
// arranged: one tab with a coding agent on top and a shell below.
//
// A dialog (ctrl-alt-n) lists the worktrees of the focused space's repo, plus
// "Choose another folder…". Type to filter by branch or path. The agent row
// lists the agents Herdr finds installed (and "Shell only"); Tab or a click
// changes it, and the choice is remembered. A space already open on that
// folder is just selected. Local folders only.

import { View, div } from "gpui-kit";
import { v_flex, h_flex, InputState, Input } from "gpui-base";
import { closeOverlay, exec, focused, home, knownAgents, panes, pickFolder, props, run, spaces, theme } from "herdr";
import { agentChoices, filterItems, initialChoice, parseWorktrees, SHELL, tilde } from "./model.js";

// Commands apply asynchronously: wait for their result, a step at a time.
const STEP_MS = 100;
const WAIT_MS = 3000;

async function worktrees(folder) {
  if (!folder) return [];
  const r = await exec("git", ["worktree", "list", "--porcelain"], { cwd: folder }).catch(() => null);
  return r && r.code === 0 ? parseWorktrees(r.stdout) : [];
}

const tabPanes = (tab) => panes().filter((p) => p.tab === tab && p.terminal);

function remembered() {
  try { return localStorage.getItem("agent"); } catch { return null; }
}

export default class AgentSpace extends View {
  init(_props, cx) {
    this.items = null;
    this.sel = 0;
    this.busy = false;
    this.error = null;
    this.filter = "";
    this.choices = [SHELL];
    this.choice = 0;
    this.handle = cx.focus_handle();
    this.input = InputState.new({ placeholder: "Filter worktrees by branch or path…" });
    this.input.on("change", (_e, cx) => {
      this.filter = this.input.value();
      this.sel = 0;
      cx.notify();
    });
    this.input.on("submit", (_e, cx) => {
      const item = this.visible()[this.sel];
      if (item) this.choose(item, cx);
    });
    this.input.focus();
    cx.timer.after(600, () => this.input.focus());
    cx.spawn(async (cx) => {
      const space = spaces().find((s) => s.active);
      // Worktrees are read here; a space on another machine has none to offer.
      const list = space?.machine ? [] : await worktrees(focused()?.cwd || space?.folder || null);
      this.items = [...list, { pick: true }];
      cx.notify();
    });
    // Choosing waits for this, so an Enter pressed right away still gets
    // the remembered agent rather than the shell.
    this.agentsReady = knownAgents().catch(() => []).then((agents) => {
      this.choices = agentChoices(agents);
      this.choice = initialChoice(this.choices, remembered());
    });
    cx.spawn(async (cx) => {
      await this.agentsReady;
      cx.notify();
    });
  }

  visible() {
    return filterItems(this.items, this.filter);
  }

  close() {
    closeOverlay(props()?.overlay);
  }

  pickAgent(i) {
    this.choice = (i + this.choices.length) % this.choices.length;
    try { localStorage.setItem("agent", this.choices[this.choice].key); } catch {}
  }

  choose(item, cx) {
    if (this.busy) return;
    this.busy = true;
    cx.spawn(async (cx) => {
      try {
        await this.agentsReady;
        const folder = item.pick ? await pickFolder({ prompt: "Open as space" }) : item.path;
        if (!folder) { this.busy = false; cx.notify(); return; }
        // The dialog stays open until everything is in place: closing it
        // cancels this task (an overlay's tasks end with it).
        this.opening = folder;
        cx.notify();
        await this.open(folder, this.choices[this.choice] ?? SHELL, cx);
        this.close();
      } catch (e) {
        this.error = String(e?.message ?? e);
        this.busy = false;
        cx.notify();
      }
    });
  }

  async open(folder, agent, cx) {
    const existing = spaces().find((s) => s.folder === folder && !s.machine);
    if (existing) { run("space.select", { id: existing.id }); return; }

    if (!agent.run) { run("space.new", { folder, machine: "" }); return; }

    // The agent, a shell below it; the agent keeps the focus. Act only on
    // the new space's own pane, once it exists, never on whatever is focused.
    const before = new Set(spaces().map((s) => s.id));
    run("space.new", { folder, argv: agent.run, machine: "" });
    const agentPane = await this.until(cx, () => {
      const space = spaces().find((s) => !before.has(s.id) && !s.machine);
      return space?.tabs?.[0] && tabPanes(space.tabs[0].id)[0]?.pane;
    });
    if (!agentPane) throw new Error("the new space did not show up");
    const tab = panes().find((p) => p.pane === agentPane)?.tab;
    run("pane.split", { direction: "down", pane: agentPane });
    await this.until(cx, () => tabPanes(tab).length > 1);
    run("pane.focus", { pane: agentPane });
  }

  // What `check` returns once it's truthy, or null after WAIT_MS.
  async until(cx, check) {
    for (let waited = 0; waited <= WAIT_MS; waited += STEP_MS) {
      const value = check();
      if (value) return value;
      await cx.sleep(STEP_MS);
    }
    return null;
  }

  onKey(e, cx) {
    const n = this.visible().length;
    if (e.key === "escape") return this.close();
    if (e.key === "down" && n) this.sel = (this.sel + 1) % n;
    else if (e.key === "up" && n) this.sel = (this.sel - 1 + n) % n;
    else if (e.key === "tab") this.pickAgent(this.choice + (e.modifiers?.shift ? -1 : 1));
    else return; // Enter comes from the input's "submit"
    cx.stop_propagation();
    cx.notify();
  }

  render() {
    const t = theme();
    const h = home();
    const open = new Set(spaces().filter((s) => !s.machine).map((s) => s.folder));
    const rows = this.visible().map((item, i) => {
      const selected = i === this.sel;
      const label = item.pick ? "Choose another folder…" : item.branch || tilde(item.path, h);
      const sub = item.pick ? "a folder picker" : tilde(item.path, h);
      return h_flex().id(`as-${i}`).px(12).py(8).gap(10).items_center().rounded(7).cursor_pointer()
        .bg(selected ? t.raised : t.surface).hover((s) => s.bg(t.hover))
        .on_mouse_move((_e, cx) => { if (this.sel !== i) { this.sel = i; cx.notify(); } })
        .on_click((_e, cx) => this.choose(item, cx))
        .child(v_flex().flex_1().min_w(0)
          .child(div().truncate().text_size(13).text_color(t.foreground).child(label))
          .child(div().truncate().text_size(11.5).text_color(t.dim).child(sub)))
        .when(!item.pick && open.has(item.path), (el) => el.child(div().text_size(11).text_color(t.muted).child("open: go to it")));
    });
    const chips = this.choices.map((c, i) =>
      div().id(`as-agent-${i}`).px(8).h(22).flex().items_center().rounded(5).cursor_pointer().text_size(12)
        .border_1().border_color(i === this.choice ? t.accent : t.border)
        .text_color(i === this.choice ? t.accent : t.muted)
        .hover((s) => s.bg(t.hover))
        .on_click((_e, cx) => { this.pickAgent(i); cx.notify(); })
        .child(c.name));
    const agent = this.choices[this.choice] ?? SHELL;
    return v_flex().id("agent-space").size_full().p(14).gap(10).bg(t.background).text_color(t.foreground)
      .track_focus(this.handle).on_key_down((e, cx) => this.onKey(e, cx))
      .child(div().text_size(14).font_semibold().child("New space"))
      .child(div().text_size(12).text_color(t.muted).child(agent.run ? `${agent.name} on top, a shell below.` : "A shell."))
      .child(h_flex().flex_wrap().gap(6).children(chips))
      .child(h_flex().h(34).flex_none().px(10).items_center().rounded(8).border_1().border_color(t.accent).bg(t.surface)
        .child(Input.new(this.input).flex_1().h_full().text_size(12.8).text_color(t.foreground)))
      .when(Boolean(this.opening), (el) => el.child(div().text_size(12).text_color(t.accent).child(`Opening ${tilde(this.opening, h)}…`)))
      .child(v_flex().id("as-list").flex_1().min_h(0).overflow_y_scrollbar().gap(2).children(rows)
        .when(this.items === null, (el) => el.child(div().p(8).text_color(t.dim).child("Looking for worktrees…"))))
      .when(Boolean(this.error), (el) => el.child(div().text_size(12).text_color(t.ansi1).child(this.error)))
      .child(div().text_size(11).text_color(t.dim).child("Type to filter · ↑/↓ choose · Tab agent · Enter open · Esc close"));
  }
}
