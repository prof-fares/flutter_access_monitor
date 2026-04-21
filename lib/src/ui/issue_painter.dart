import 'package:flutter/material.dart';
import '../core/a11y_issue.dart';
import '../core/severity.dart';

/// [CustomPainter] that draws a coloured border and subtle fill over each
/// [A11yIssue] rect.
///
/// Critical issues render in red, warnings in amber, info in blue.
/// The selected issue gets a thicker border and stronger fill.
class IssuePainter extends CustomPainter {
  const IssuePainter({required this.issues, this.selectedIssue});

  final List<A11yIssue> issues;
  final A11yIssue? selectedIssue;

  @override
  void paint(Canvas canvas, Size size) {
    for (final issue in issues) {
      final bool selected = issue == selectedIssue;
      final Color color = _colorFor(issue.severity);

      final Paint fill = Paint()
        ..color = color.withOpacity(selected ? 0.18 : 0.10)
        ..style = PaintingStyle.fill;

      final Paint border = Paint()
        ..color = color.withOpacity(selected ? 1.0 : 0.85)
        ..strokeWidth = selected ? 2.5 : 1.8
        ..style = PaintingStyle.stroke;

      // Inset by 1 px so the border sits just inside the widget bounds
      final Rect rect = issue.globalRect.deflate(0.5);
      if (rect.isEmpty) continue;

      final RRect rrect = RRect.fromRectAndRadius(
        rect,
        const Radius.circular(4),
      );
      canvas.drawRRect(rrect, fill);
      canvas.drawRRect(rrect, border);

      // Draw a small severity indicator square in the top-right corner
      if (!selected) {
        final Rect dot = Rect.fromLTWH(rect.right - 6, rect.top - 6, 12, 12);
        canvas.drawCircle(dot.center, 5, Paint()..color = color);
        canvas.drawCircle(
          dot.center,
          5,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }
  }

  @override
  bool shouldRepaint(IssuePainter old) =>
      old.issues != issues || old.selectedIssue != selectedIssue;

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
}
