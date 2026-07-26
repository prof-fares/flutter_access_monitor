import 'package:flutter/rendering.dart';
import '../core/a11y_issue.dart';
import '../core/severity.dart';
import '../config/a11y_config.dart';
import '../config/wcag_level.dart';
import '../utils/color_utills.dart';
import '../utils/debug_creator_utills.dart';
import 'a11y_rule.dart';

/// **A11Y-003** — Text must have sufficient contrast against its background.
///
/// Walks the render tree looking for [RenderParagraph] nodes and attempts
/// to resolve the nearest ancestor background colour via [RenderDecoratedBox]
/// and Material/Scaffold detection.
///
/// WCAG success criteria: 1.4.3 (AA), 1.4.6 (AAA).
class ContrastRule extends RenderA11yRule {
  const ContrastRule();

  @override
  String get id => 'A11Y-003';

  @override
  String get name => 'Insufficient color contrast';

  @override
  List<A11yIssue> checkRenderTree(RenderObject root, A11yConfig config) {
    final List<A11yIssue> issues = [];
    _walk(root, null, config, issues);
    return issues;
  }

  void _walk(
    RenderObject node,
    Color? inheritedBg,
    A11yConfig config,
    List<A11yIssue> issues,
  ) {
    Color? bg = inheritedBg;

    // BoxDecoration with an explicit color (Container, Card, etc.)
    if (node is RenderDecoratedBox) {
      final Decoration d = node.decoration;
      if (d is BoxDecoration && d.color != null) {
        bg = d.color;
      }
    }

    // ColoredBox — used by Scaffold, Material, and explicit ColoredBox widgets
    if (node.runtimeType.toString().contains('ColoredBox') ||
        node.runtimeType.toString().contains('RenderColoredBox')) {
      final props = DiagnosticPropertiesBuilder();
      node.debugFillProperties(props);
      for (final prop in props.properties) {
        if (prop.name == 'color' && prop.value is Color) {
          final c = prop.value as Color;
          if (c.alpha > 0) bg = c;
          break;
        }
      }
    }

    if (node is RenderParagraph && bg != null) {
      _checkParagraph(node, bg, config, issues);
    }

    // Recurse into all children
    node.visitChildren((child) {
      _walk(child, bg, config, issues);
    });
  }

  void _checkParagraph(
    RenderParagraph paragraph,
    Color bg,
    A11yConfig config,
    List<A11yIssue> issues,
  ) {
    if (!paragraph.hasSize || paragraph.size == Size.zero) return;

    final InlineSpan rootSpan = paragraph.text;
    if (rootSpan is! TextSpan) return;

    final Color? fg = _resolveTextColor(rootSpan);
    if (fg == null || fg.alpha == 0) return;

    // Get screen-space position safely
    Rect globalRect;
    try {
      final Offset origin = paragraph.localToGlobal(Offset.zero);
      globalRect = origin & paragraph.size;
    } catch (_) {
      return; // Render object detached from tree
    }

    // Determine if this qualifies as "large text" under WCAG.
    // Large text: ≥ 18 pt regular, or ≥ 14 pt bold.
    final double fontSize = rootSpan.style?.fontSize ?? 14.0;
    final FontWeight weight = rootSpan.style?.fontWeight ?? FontWeight.normal;
    final bool isLarge =
        fontSize >= 18.0 ||
        (fontSize >= 14.0 && weight.index >= FontWeight.bold.index);

    final double ratio = ColorUtils.contrastRatio(fg, bg);
    final double required = _required(config.wcagLevel, isLarge);

    if (ratio >= required) return;

    final Color suggested = ColorUtils.suggestForeground(fg, bg, required);
    final String suggestedHex = ColorUtils.toHex(suggested);
    final double suggestedRatio = ColorUtils.contrastRatio(suggested, bg);
    // In ContrastRule._checkParagraph
    final info = extractCreatorInfo(paragraph); // ← add this
    issues.add(
      A11yIssue(
        ruleId: id,
        title: 'Contrast ratio too low',
        description:
            'Text contrast is ${ratio.toStringAsFixed(2)}:1 — '
            'WCAG ${config.wcagLevel == WcagLevel.aa ? 'AA' : 'AAA'} '
            'requires ${required.toStringAsFixed(1)}:1 '
            'for ${isLarge ? 'large' : 'normal'} text.',
        fixHint:
            'Change text colour to $suggestedHex '
            '(achieves ${suggestedRatio.toStringAsFixed(2)}:1)',
        severity: Severity.critical,
        globalRect: globalRect,
        wcagCriterion: config.wcagLevel == WcagLevel.aa ? '1.4.3' : '1.4.6',
        creatorChain: info.chain,
        widgetType: info.widgetType,
      ),
    );
  }

  /// Recursively resolves the first explicit text colour from a [TextSpan].
  static Color? _resolveTextColor(TextSpan span) {
    if (span.style?.color != null) return span.style!.color;
    if (span.children != null) {
      for (final InlineSpan child in span.children!) {
        if (child is TextSpan) {
          final Color? c = _resolveTextColor(child);
          if (c != null) return c;
        }
      }
    }
    return null;
  }

  static double _required(WcagLevel level, bool large) {
    switch (level) {
      case WcagLevel.aa:
        return large ? ColorUtils.aaLarge : ColorUtils.aaNormal;
      case WcagLevel.aaa:
        return large ? ColorUtils.aaaLarge : ColorUtils.aaaNormal;
    }
  }
}
