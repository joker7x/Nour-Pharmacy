import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/tokens.dart';
import 'swipe_back.dart';

/// The frame every second-level screen wears, taken from the design pages: a
/// top row with the way back, the count as a line of small type over the page
/// name, an optional row of tabs, the list, and one action pinned to the
/// bottom edge.
class SubPage extends StatelessWidget {
  const SubPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.body,
    this.actionIcon,
    this.onAction,
    this.extraActions = const [],
    this.tabs = const [],
    this.tab = 0,
    this.onTab,
    this.footer,
    this.notice,
    this.back = '/more',
  });

  final String title;
  final String subtitle;
  final Widget body;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  /// More actions on the same top row, after the pencil.
  final List<Widget> extraActions;
  final List<String> tabs;
  final int tab;
  final ValueChanged<int>? onTab;
  final Widget? footer;

  /// What the page has to tell him, said inside the page rather than over it.
  final Widget? notice;
  final String back;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return SwipeBack(
      child: Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => context.canPop()
                        ? context.pop()
                        : context.go(back),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(Icons.arrow_forward_ios_rounded,
                          size: 18, color: palette.ink),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: TextStyle(
                                fontSize: 12, color: palette.muted)),
                        // A hair of air, so the small line's tails never touch
                        // the page name under it.
                        const SizedBox(height: 3),
                        Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: palette.ink,
                                letterSpacing: -0.6)),
                      ],
                    ),
                  ),
                  if (actionIcon != null) ...[
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: onAction,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(actionIcon!, size: 20, color: palette.ink),
                      ),
                    ),
                  ],
                  ...extraActions,
                ],
              ),
            ),
            if (tabs.isNotEmpty)
              Container(
                decoration: BoxDecoration(
                  border: Border.symmetric(
                      horizontal: BorderSide(color: palette.line)),
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < tabs.length; i++)
                      Expanded(
                        child: InkWell(
                          onTap: onTab == null ? null : () => onTab!(i),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  width: 2,
                                  color: i == tab
                                      ? palette.accent
                                      : Colors.transparent,
                                ),
                              ),
                            ),
                            child: Text(
                              tabs[i],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: i == tab
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color:
                                    i == tab ? palette.accent : palette.muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            if (notice != null) notice!,
            Expanded(child: body),
            if (footer != null)
              Container(
                decoration: BoxDecoration(
                  color: palette.surface,
                  border: Border(top: BorderSide(color: palette.line)),
                ),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: footer,
              ),
          ],
        ),
      ),
      ),
    );
  }
}

/// One line of a second-level list: what it is on the right, the number that
/// matters on the left, and a small caption under the number.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    this.caption,
    this.tag,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String value;
  final String? caption;
  final Widget? tag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: palette.line)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: palette.ink)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style:
                          TextStyle(fontSize: 11.5, color: palette.muted)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: palette.ink,
                        fontFeatures: const [
                          FontFeature.tabularFigures()
                        ])),
                if (caption != null)
                  Text(caption!,
                      style: TextStyle(fontSize: 10.5, color: palette.muted)),
                if (tag != null) ...[
                  const SizedBox(height: 2),
                  tag!,
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The pill that sits under a number in the design: خلص, ناقص, قريب.
class MiniTag extends StatelessWidget {
  const MiniTag(this.text, {super.key, this.tone = TagTone.warm});

  final String text;
  final TagTone tone;

  @override
  Widget build(BuildContext context) {
    final palette = kPalette;
    final (bg, fg) = switch (tone) {
      TagTone.warm => (palette.warm, palette.onWarm),
      TagTone.hot => (palette.hot, palette.onHot),
      TagTone.accent => (palette.tint, palette.accent),
      TagTone.neutral => (palette.tint, palette.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(5)),
      child: Text(text,
          style: TextStyle(
              fontSize: 10, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

enum TagTone { warm, hot, accent, neutral }

/// The one action a second-level page carries, full width on the bottom edge.
class PageAction extends StatelessWidget {
  const PageAction({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
    this.busy = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton.icon(
        onPressed: busy ? null : onPressed,
        icon: busy
            ? const SizedBox(
                width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(icon, size: 20),
        label: Text(label),
      ),
    );
  }
}
