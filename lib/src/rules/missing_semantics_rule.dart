import 'package:flutter/rendering.dart';
import 'package:flutter/semantics.dart';
import '../core/a11y_issue.dart';
import '../core/severity.dart';
import '../config/a11y_config.dart';
import '../utils/debug_creator_utills.dart';
import 'a11y_rule.dart';

class MissingSemanticsRule extends A11yRule {
  const MissingSemanticsRule();

  @override
  String get id => 'A11Y-002';

  @override
  String get name => 'Missing semantics label';

  @override
  List<A11yIssue> check(
    SemanticsNode node,
    Rect globalRect,
    A11yConfig config,
    RenderObject? renderObject, // ← NEW
  ) {
    final SemanticsData data = node.getSemanticsData();
    final bool isInteractive = _isInteractive(node, data);
    final bool isImage = node.hasFlag(SemanticsFlag.isImage);
    if (!isInteractive && !isImage) return const [];

    if (node.label.isNotEmpty ||
        node.tooltip.isNotEmpty ||
        node.hint.isNotEmpty) {
      return const [];
    }
    if (node.hasFlag(SemanticsFlag.isTextField) && node.value.isNotEmpty) {
      return const [];
    }

    // Extract creator info once, reuse for both issue types below.
    final info = renderObject != null
        ? extractCreatorInfo(renderObject)
        : const DebugCreatorInfo();

    final String type = _typeName(node);

    if (isImage) {
      return [
        A11yIssue(
          ruleId: id,
          title: 'Image missing description',
          description:
              'Image has no semanticLabel. Screen readers will announce '
              '"image" with no context.',
          fixHint:
              'Add semanticLabel: "describe the image" to Image(), or set\n'
              'excludeFromSemantics: true if the image is purely decorative.',
          severity: Severity.critical,
          globalRect: globalRect,
          wcagCriterion: '1.1.1',
          creatorChain: info.chain, // ← NEW
          widgetType: info.widgetType, // ← NEW
        ),
      ];
    }

    return [
      A11yIssue(
        ruleId: id,
        title: '$type has no accessible label',
        description:
            '$type is interactive but has no semantics label — '
            'a screen reader user will hear only "$type" with no '
            'description of what it does.',
        fixHint:
            'Wrap with Semantics(label: "describe the action", child: ...)\n'
            'or add tooltip: "..." to IconButton.',
        severity: Severity.critical,
        globalRect: globalRect,
        wcagCriterion: '4.1.2',
        creatorChain: info.chain, // ← NEW
        widgetType: info.widgetType, // ← NEW
      ),
    ];
  }

  static bool _isInteractive(SemanticsNode node, SemanticsData data) {
    return data.hasAction(SemanticsAction.tap) ||
        data.hasAction(SemanticsAction.longPress) ||
        node.hasFlag(SemanticsFlag.isButton) ||
        node.hasFlag(SemanticsFlag.isLink) ||
        node.hasFlag(SemanticsFlag.isSlider);
  }

  static String _typeName(SemanticsNode node) {
    if (node.hasFlag(SemanticsFlag.isButton)) return 'Button';
    if (node.hasFlag(SemanticsFlag.isLink)) return 'Link';
    if (node.hasFlag(SemanticsFlag.isSlider)) return 'Slider';
    if (node.hasFlag(SemanticsFlag.isTextField)) return 'TextField';
    return 'Interactive element';
  }
}
