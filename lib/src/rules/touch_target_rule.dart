import 'package:flutter/rendering.dart';
import 'package:flutter/semantics.dart';
import '../core/a11y_issue.dart';
import '../core/severity.dart';
import '../config/a11y_config.dart';
import 'a11y_rule.dart';

/// **A11Y-001** — Interactive elements must meet the minimum touch target size.
///
/// WCAG success criterion 2.5.5 (AA) recommends 44×44 CSS pixels.
/// On mobile, small targets cause mis-taps for users with motor impairments.
class TouchTargetRule extends A11yRule {
  const TouchTargetRule();

  @override
  String get id => 'A11Y-001';

  @override
  String get name => 'Touch target too small';

  @override
  List<A11yIssue> check(
    SemanticsNode node,
    Rect globalRect,
    A11yConfig config,
  ) {
    if (!_isInteractive(node)) return const [];

    final double min = config.minimumTouchTargetSize;
    final double w = globalRect.width;
    final double h = globalRect.height;

    if (w >= min && h >= min) return const [];

    return [
      A11yIssue(
        ruleId: id,
        title: 'Touch target too small',
        description:
            'Interactive element is ${w.toStringAsFixed(0)}×'
            '${h.toStringAsFixed(0)} pt — minimum is '
            '${min.toStringAsFixed(0)}×${min.toStringAsFixed(0)} pt.',
        fixHint: w < min
            ? 'Add padding or set minimumSize: MaterialStatePropertyAll('
                  'Size(${min.toStringAsFixed(0)}, ${min.toStringAsFixed(0)}))'
            : 'Increase widget height to at least ${min.toStringAsFixed(0)} pt.',
        severity: Severity.critical,
        globalRect: globalRect,
        wcagCriterion: '2.5.5',
      ),
    ];
  }

  /// Returns true for any node a user can interact with via tap, long-press,
  /// or assistive technology actions.
  static bool _isInteractive(SemanticsNode node) {
    return node.getSemanticsData().hasAction(SemanticsAction.tap) ||
        node.getSemanticsData().hasAction(SemanticsAction.longPress) ||
        node.hasFlag(SemanticsFlag.isButton) ||
        node.hasFlag(SemanticsFlag.isTextField) ||
        node.hasFlag(SemanticsFlag.isLink) ||
        node.hasFlag(SemanticsFlag.isSlider) ||
        node.hasFlag(SemanticsFlag.hasCheckedState) ||
        node.hasFlag(SemanticsFlag.hasToggledState);
  }
}
