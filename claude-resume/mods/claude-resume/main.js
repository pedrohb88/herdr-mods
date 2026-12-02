// claude-resume: a small floating "↻" over the tab area, shown only while a
// terminal of the shown tab sits at its shell with a Claude Code session to
// resume (with the count when there are several). Hovering it opens the
// list of those sessions by name; clicking one focuses that terminal and
// types `claude-resume` in it, which resumes the session.
//
// With nothing to resume it draws nothing, and Herdr hides the block. The
// sessions come from the terminals' herdr-core labels (claude.session,
// claude.title), written by the herdr-claude-session hook; `terminals()` is
// live, so the block follows without polling.

import { View, div } from "gpui-kit";
import { h_flex, v_flex } from "gpui-base";
import { focused, hc, panes, placement, run, terminals, theme } from "herdr";
import { resumable } from "./model.js";

export default class ClaudeResume extends View {
  resume(item) {
    run("pane.focus", { pane: item.pane });
    hc(["send", item.terminal, "claude-resume"]).catch(() => {});
  }

  icon(list, t) {
    return h_flex()
      .id("claude-resume-icon")
      .h(22)
      .px(6)
      .gap(4)
      .items_center()
      .text_size(13)
      .text_color(t.accent)
      .child(div().child("↻"))
      .when(list.length > 1, (el) => el.child(div().text_size(11).font_medium().child(String(list.length))));
  }

  row(item, t) {
    return h_flex()
      .id(`claude-resume-${item.pane}`)
      .h(24)
      .px(8)
      .gap(6)
      .max_w(320)
      .items_center()
      .rounded(5)
      .text_color(t.foreground)
      .when(item.focused, (el) => el.bg(t.selected))
      .hover((s) => s.bg(t.hover))
      // A press that isn't stopped drags the floating block.
      .on_mouse_down("left", (_e, cx) => cx.stop_propagation())
      .on_click((_e, cx) => {
        cx.stop_propagation();
        this.resume(item);
      })
      .child(div().flex_none().text_color(t.accent).child("↻"))
      .child(div().min_w(0).truncate().child(item.title));
  }

  render() {
    const list = resumable(terminals(), panes(), focused()?.tab);
    if (!list.length) return div();
    const t = theme();
    const where = placement();
    if (!where?.hovered && !where?.dragging) return div().px(2).child(this.icon(list, t));
    return v_flex()
      .id("claude-resume")
      .p(4)
      .gap(2)
      .text_size(12)
      .child(div().px(8).pb(2).text_size(11).text_color(t.dim).child("Resume Claude Code"))
      .children(list.map((item) => this.row(item, t)));
  }
}
