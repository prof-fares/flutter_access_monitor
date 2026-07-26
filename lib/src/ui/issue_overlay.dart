import 'dart:ui';

import 'package:flutter/material.dart';
import '../core/a11y_issue.dart';
import '../core/severity.dart';

/// Renders one coloured border + tappable badge for every [A11yIssue].
///
/// Each badge sits at the top-right corner of the issue rect. Tapping it
/// shows an inline tooltip card with the full issue details; tapping anywhere
/// outside dismisses it.
class IssueOverlayLayer extends StatefulWidget {
  const IssueOverlayLayer({
    super.key,
    required this.issues,
    required this.selectedIssue,
    required this.onIssueSelected,
  });

  final List<A11yIssue> issues;
  final A11yIssue? selectedIssue;
  final ValueChanged<A11yIssue?> onIssueSelected;

  @override
  State<IssueOverlayLayer> createState() => _IssueOverlayLayerState();
}

class _IssueOverlayLayerState extends State<IssueOverlayLayer> {
  A11yIssue? _activeTooltip;

  void _toggle(A11yIssue issue) {
    setState(() {
      _activeTooltip = _activeTooltip == issue ? null : issue;
    });
    widget.onIssueSelected(_activeTooltip);
  }

  void _dismiss() {
    if (_activeTooltip != null) {
      setState(() => _activeTooltip = null);
      widget.onIssueSelected(null);
    }
  }

  @override
  void didUpdateWidget(IssueOverlayLayer old) {
    super.didUpdateWidget(old);
    // If the issues list changed (e.g. after a re-audit), clear the tooltip
    // so it doesn't point at a stale issue.
    if (old.issues != widget.issues) {
      _activeTooltip = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size screen = MediaQuery.of(context).size;

    return Stack(
      children: [
        // Tap-outside dismissal layer — only active when a tooltip is open.
        if (_activeTooltip != null)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _dismiss,
              child: const SizedBox.expand(),
            ),
          ),

        // One overlay per issue.
        for (final issue in widget.issues)
          _IssueOverlay(
            key: ValueKey('${issue.ruleId}_${issue.globalRect}'),
            issue: issue,
            isSelected: widget.selectedIssue == issue,
            tooltipOpen: _activeTooltip == issue,
            screenSize: screen,
            onTap: () => _toggle(issue),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Single issue overlay (border + badge + tooltip)
// ─────────────────────────────────────────────────────────────────────────────

class _IssueOverlay extends StatelessWidget {
  const _IssueOverlay({
    super.key,
    required this.issue,
    required this.isSelected,
    required this.tooltipOpen,
    required this.screenSize,
    required this.onTap,
  });

  final A11yIssue issue;
  final bool isSelected;
  final bool tooltipOpen;
  final Size screenSize;
  final VoidCallback onTap;

  static const double _badgeSize = 20;
  static const double _tooltipWidth = 240;

  @override
  Widget build(BuildContext context) {
    final Rect r = issue.globalRect;
    if (r.isEmpty) return const SizedBox.shrink();

    final Color color = _colorFor(issue.severity);

    // Badge sits at the top-right corner, half inside / half outside.
    final double badgeLeft = r.right - _badgeSize / 2;
    final double badgeTop = r.top - _badgeSize / 2;

    // Tooltip: prefer right of badge; flip left if it would overflow.
    final double tooltipLeft =
        (badgeLeft + _badgeSize + 4 + _tooltipWidth > screenSize.width)
        ? (r.left - _tooltipWidth - 4).clamp(
            4,
            screenSize.width - _tooltipWidth - 4,
          )
        : (badgeLeft + _badgeSize / 2 + 4).clamp(
            4,
            screenSize.width - _tooltipWidth - 4,
          );

    // Tooltip: prefer below badge; flip above if it would overflow.
    final double tooltipRawTop = badgeTop - _badgeSize / 2;
    final double tooltipTop = (tooltipRawTop + 140 > screenSize.height)
        ? (tooltipRawTop - 140).clamp(4, screenSize.height - 4)
        : tooltipRawTop.clamp(4, screenSize.height - 4);

    return Stack(
      children: [
        // ── Coloured border around the widget ─────────────────────────────
        Positioned(
          left: r.left,
          top: r.top,
          width: r.width,
          height: r.height,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: CustomPaint(
                painter: _BorderPainter(
                  color: color,
                  selected: isSelected || tooltipOpen,
                ),
              ),
            ),
          ),
        ),

        // ── Tappable badge ────────────────────────────────────────────────
        Positioned(
          left: badgeLeft,
          top: badgeTop,
          width: _badgeSize,
          height: _badgeSize,
          child: ExcludeSemantics(
            child: GestureDetector(
              onTap: onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: tooltipOpen ? color : color.withOpacity(0.9),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.45),
                      blurRadius: tooltipOpen ? 8 : 4,
                      spreadRadius: tooltipOpen ? 1 : 0,
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    _iconFor(issue.severity),
                    color: Colors.white,
                    size: 11,
                  ),
                ),
              ),
            ),
          ),
        ),

        // ── Tooltip card ──────────────────────────────────────────────────
        if (tooltipOpen)
          Positioned(
            left: tooltipLeft,
            top: tooltipTop,
            width: _tooltipWidth,
            child: ExcludeSemantics(
              child: _TooltipCard(issue: issue, accentColor: color),
            ),
          ),
      ],
    );
  }

  static Color _colorFor(Severity s) {
    switch (s) {
      case Severity.critical:
        return const Color(0xFFE24B4A);
      case Severity.warning:
        return const Color(0xFFEF9F27);
      case Severity.info:
        return const Color(0xFF378ADD);
    }
  }

  static IconData _iconFor(Severity s) {
    switch (s) {
      case Severity.critical:
        return Icons.error_rounded;
      case Severity.warning:
        return Icons.warning_amber_rounded;
      case Severity.info:
        return Icons.info_rounded;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Border painter (dashed when selected)
// ─────────────────────────────────────────────────────────────────────────────

class _BorderPainter extends CustomPainter {
  const _BorderPainter({required this.color, required this.selected});

  final Color color;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1);
    final RRect rrect = RRect.fromRectAndRadius(rect, const Radius.circular(5));

    // Fill
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = color.withOpacity(selected ? 0.20 : 0.10)
        ..style = PaintingStyle.fill,
    );

    if (selected) {
      // Solid thicker border when selected / tooltip open
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = color
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke,
      );
    } else {
      // Dashed border at rest — more precise than a solid one
      _drawDashedRRect(canvas, rrect, color.withOpacity(0.9), 1.6);
    }
  }

  void _drawDashedRRect(
    Canvas canvas,
    RRect rrect,
    Color color,
    double strokeWidth,
  ) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final Path path = Path()..addRRect(rrect);
    final PathMetrics metrics = path.computeMetrics();

    const double dashLen = 6;
    const double gapLen = 4;

    for (final PathMetric metric in metrics) {
      double dist = 0;
      bool draw = true;
      while (dist < metric.length) {
        final double len = draw ? dashLen : gapLen;
        if (draw) {
          canvas.drawPath(metric.extractPath(dist, dist + len), paint);
        }
        dist += len;
        draw = !draw;
      }
    }
  }

  @override
  bool shouldRepaint(_BorderPainter old) =>
      old.color != color || old.selected != selected;
}

// ─────────────────────────────────────────────────────────────────────────────
// Tooltip card
// ─────────────────────────────────────────────────────────────────────────────

class _TooltipCard extends StatelessWidget {
  const _TooltipCard({required this.issue, required this.accentColor});

  final A11yIssue issue;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: 1,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1C1C1E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accentColor.withOpacity(0.55), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.45),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header bar
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.18),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(11),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _severityIcon(issue.severity),
                      color: accentColor,
                      size: 13,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        issue.title,
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.1,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 4),
                    _SeverityChip(severity: issue.severity, color: accentColor),
                  ],
                ),
              ),

              // Body
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                child: Text(
                  issue.description,
                  style: const TextStyle(
                    color: Color(0xFFD1D1D6),
                    fontSize: 10.5,
                    height: 1.45,
                  ),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              // Fix hint
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 2, 10, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      color: Color(0xFF8E8E93),
                      size: 10,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        issue.fixHint,
                        style: const TextStyle(
                          color: Color(0xFF8E8E93),
                          fontSize: 10,
                          fontStyle: FontStyle.italic,
                          height: 1.4,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              // WCAG criterion tag
              if (issue.wcagCriterion != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'WCAG ${issue.wcagCriterion}',
                      style: TextStyle(
                        color: accentColor.withOpacity(0.9),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _severityIcon(Severity s) {
    switch (s) {
      case Severity.critical:
        return Icons.error_rounded;
      case Severity.warning:
        return Icons.warning_amber_rounded;
      case Severity.info:
        return Icons.info_rounded;
    }
  }
}

class _SeverityChip extends StatelessWidget {
  const _SeverityChip({required this.severity, required this.color});

  final Severity severity;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final String label = switch (severity) {
      Severity.critical => 'CRITICAL',
      Severity.warning => 'WARNING',
      Severity.info => 'INFO',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.22),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.45), width: 0.5),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 8,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
