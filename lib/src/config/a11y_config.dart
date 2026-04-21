import '../core/a11y_issue.dart';
import '../core/severity.dart';
import 'wcag_level.dart';

/// Configuration for [A11yAuditOverlay].
///
/// All options have sensible defaults — the simplest usage is:
/// ```dart
/// A11yAuditOverlay(child: MyApp())
/// ```
class A11yConfig {
  const A11yConfig({
    this.wcagLevel = WcagLevel.aa,
    this.minimumTouchTargetSize = 44.0,
    this.checkTouchTargets = true,
    this.checkSemanticsLabels = true,
    this.checkContrast = true,
    this.minimumSeverity = Severity.warning,
    this.onIssuesFound,
    this.showFloatingButton = true,
  });

  /// WCAG conformance level used for contrast ratio thresholds.
  final WcagLevel wcagLevel;

  /// Minimum touch target dimension in logical pixels.
  /// WCAG 2.5.5 recommends 44×44 pt.
  final double minimumTouchTargetSize;

  /// Enable/disable the touch target size rule (A11Y-001).
  final bool checkTouchTargets;

  /// Enable/disable the missing semantics label rule (A11Y-002).
  final bool checkSemanticsLabels;

  /// Enable/disable the color contrast rule (A11Y-003).
  final bool checkContrast;

  /// Only surface issues at or above this severity.
  ///
  /// Severity order (most → least severe): critical → warning → info.
  final Severity minimumSeverity;

  /// Optional callback fired each time the issue list is refreshed.
  final void Function(List<A11yIssue> issues)? onIssuesFound;

  /// Whether to show the floating audit button on screen.
  final bool showFloatingButton;
}
