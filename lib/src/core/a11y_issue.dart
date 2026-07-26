import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'severity.dart';

/// A single accessibility problem detected in the widget tree.
@immutable
class A11yIssue {
  const A11yIssue({
    required this.ruleId,
    required this.title,
    required this.description,
    required this.fixHint,
    required this.severity,
    required this.globalRect,
    this.wcagCriterion,
    this.creatorChain, // ← NEW
    this.widgetType, // ← NEW
  });

  final String ruleId;
  final String title;
  final String description;
  final String fixHint;
  final Severity severity;

  /// Screen-space bounding box in logical pixels.
  final Rect globalRect;

  /// E.g. "1.4.3", "2.5.5". Null when the rule is not tied to a criterion.
  final String? wcagCriterion;

  /// Debug-only: the widget ancestor chain at the point of the issue.
  /// e.g. "IconButton ← Row ← AppBar ← MyHomeScreen ← ..."
  /// Null in release mode.
  final String? creatorChain;

  /// The immediate widget type that owns this issue, e.g. "IconButton".
  final String? widgetType;

  // ── Equality ────────────────────────────────────────────────────────────
  //
  // FIX #3 — Without these overrides every freshly-constructed A11yIssue
  // compared to the previous one via reference equality and always returned
  // "changed", causing setState + repaint after every check even when the
  // screen had not changed at all.
  //
  // Identity: same rule fired at the same screen position = same issue.
  // We intentionally exclude title/description/fixHint from the key because
  // those strings are derived from ruleId and cannot differ for the same
  // (ruleId, rect) pair.

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is A11yIssue &&
          ruleId == other.ruleId &&
          globalRect == other.globalRect);

  @override
  int get hashCode => Object.hash(ruleId, globalRect);

  @override
  String toString() =>
      'A11yIssue($ruleId, severity: $severity, rect: $globalRect)';
}
