import 'package:flutter/rendering.dart';
import 'severity.dart';

/// A single accessibility problem detected in the widget tree.
class A11yIssue {
  const A11yIssue({
    required this.ruleId,
    required this.title,
    required this.description,
    required this.fixHint,
    required this.severity,
    required this.globalRect,
    this.wcagCriterion,
  });

  /// Unique rule identifier, e.g. "A11Y-001".
  final String ruleId;

  /// Short human-readable title shown in the audit panel.
  final String title;

  /// Full description of what is wrong.
  final String description;

  /// Concrete code hint for fixing the issue.
  final String fixHint;

  /// Severity level.
  final Severity severity;

  /// Bounding rect of the affected widget in screen (global) logical pixels.
  final Rect globalRect;

  /// WCAG 2.1 success criterion reference, e.g. "1.4.3".
  final String? wcagCriterion;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is A11yIssue &&
          ruleId == other.ruleId &&
          globalRect == other.globalRect;

  @override
  int get hashCode => Object.hash(ruleId, globalRect);

  @override
  String toString() => 'A11yIssue($ruleId — $title @ $globalRect)';
}
