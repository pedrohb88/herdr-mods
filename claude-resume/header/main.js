// claude-resume-header: the layout's own pane header (base-main.js, copied by
// claude-resume/install.sh from the header mod the layout used) with a small
// "↻" at its right end while the pane's terminal sits at its shell with a
// Claude Code session recorded on it. Hovering it shows the session's name;
// clicking it focuses the pane and types `claude-resume` there, which resumes it.
//
// Don't edit: install.sh rebuilds this folder from the wrapped header. The
// layout keeps what it wrapped in this header's props (`claude-resume`), so
// uninstalling puts it back.

import { div } from "gpui-kit";
import { h_flex } from "gpui-base";
import { hc, props, run, terminals, theme } from "herdr";
import Base from "./base-main.js";

const UNNAMED = "Claude Code session";

// This pane's terminal's session, when it sits at its shell and has one.
function session() {
  const address = props()?.terminal;
  const t = address && terminals().find((x) => x.address === address);
  if (!t?.program?.shell || !t.labels?.["claude.session"]) return null;
  return { terminal: address, title: t.labels["claude.title"] || UNNAMED };
}

export default class ClaudeResumeHeader extends Base {
  render(cx) {
    const head = super.render(cx);
    const s = session();
    if (!s) return head;
    const t = theme();
    const open = Boolean(this.claudeHover);
    return h_flex()
      .size_full()
      .child(div().flex_1().min_w(0).h_full().child(head))
      .child(
        h_flex()
          .flex_none()
          .h_full()
          .pr(8)
          .pl(4)
          .items_center()
          .bg(t.background)
          .child(
            h_flex()
              .id(`claude-resume-${props()?.pane}`)
              .h(20)
              .px(6)
              .gap(5)
              .max_w(280)
              .items_center()
              .rounded(5)
              .border_1()
              .border_color(t.accent)
              .text_size(11.5)
              .text_color(t.accent)
              .when(open, (el) => el.bg(t.hover))
              .on_hover((hovered, cx) => {
                this.claudeHover = hovered;
                cx.notify();
              })
              .on_mouse_down("left", (_e, cx) => cx.stop_propagation())
              .on_click((_e, cx) => {
                cx.stop_propagation();
                const pane = props()?.pane;
                if (pane) run("pane.focus", { pane });
                hc(["send", s.terminal, "claude-resume"]).catch(() => {});
              })
              .child(div().flex_none().child("↻"))
              .when(open, (el) => el.child(div().min_w(0).truncate().font_medium().child(s.title))),
          ),
      );
  }
}
