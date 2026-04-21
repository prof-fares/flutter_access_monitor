import 'package:flutter/rendering.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'a11y_issue.dart';
import '../config/a11y_config.dart';
import '../rules/a11y_rule.dart';
import '../rules/touch_target_rule.dart';
import '../rules/missing_semantics_rule.dart';
import '../rules/contrast_rule.dart';

/// Runs all enabled accessibility rules against the current widget tree and
/// returns the complete list of detected [A11yIssue]s.
///
/// Semantics-based rules (touch targets, label checks) walk the Flutter
/// semantics tree.  Render-tree-based rules (contrast) walk [RenderObject]s.
class A11yEngine {
  A11yEngine({required this.config})
    : _semanticsRules = [
        if (config.checkTouchTargets) const TouchTargetRule(),
        if (config.checkSemanticsLabels) const MissingSemanticsRule(),
      ],
      _renderRules = [if (config.checkContrast) const ContrastRule()];

  final A11yConfig config;
  final List<A11yRule> _semanticsRules;
  final List<RenderA11yRule> _renderRules;

  /// Analyse the widget tree rooted at [renderRoot] and return all issues.
  ///
  /// [renderRoot] should be the render object of the application content
  /// (not the overlay itself) to avoid false positives from the audit UI.
  List<A11yIssue> analyze({RenderObject? renderRoot}) {
    final List<A11yIssue> issues = [];

    // ── Semantics-tree rules ─────────────────────────────────────────────
    if (_semanticsRules.isNotEmpty) {
      final SemanticsOwner? owner =
          WidgetsBinding.instance.pipelineOwner.semanticsOwner;
      final SemanticsNode? root = owner?.rootSemanticsNode;
      if (root != null) {
        _walkSemantics(root, Matrix4.identity(), issues);
      }
    }

    // ── Render-tree rules ────────────────────────────────────────────────
    if (_renderRules.isNotEmpty && renderRoot != null) {
      for (final rule in _renderRules) {
        try {
          issues.addAll(rule.checkRenderTree(renderRoot, config));
        } catch (_) {
          // Render tree may be temporarily inconsistent; skip this pass.
        }
      }
    }

    // Apply minimum-severity filter and deduplicate by (ruleId, rect).
    return _deduplicate(
      issues
          .where((i) => i.severity.index <= config.minimumSeverity.index)
          .toList(),
    );
  }

  // ── Semantics traversal ──────────────────────────────────────────────────

  void _walkSemantics(
    SemanticsNode node,
    Matrix4 parentTransform,
    List<A11yIssue> issues,
  ) {
    // Accumulate transforms: each node's transform maps local → parent coords.
    final Matrix4 localTransform = parentTransform.clone();
    if (node.transform != null) {
      localTransform.multiply(node.transform!);
    }
    final Rect globalRect = MatrixUtils.transformRect(
      localTransform,
      node.rect,
    );

    for (final rule in _semanticsRules) {
      try {
        issues.addAll(rule.check(node, globalRect, config));
      } catch (_) {
        // Semantics node may be disposed mid-walk; skip.
      }
    }

    node.visitChildren((child) {
      _walkSemantics(child, localTransform, issues);
      return true;
    });
  }

  // ── Deduplication ────────────────────────────────────────────────────────

  static List<A11yIssue> _deduplicate(List<A11yIssue> issues) {
    final seen = <String>{};
    return issues.where((issue) {
      final key =
          '${issue.ruleId}|${issue.globalRect.left.round()},${issue.globalRect.top.round()}';
      return seen.add(key);
    }).toList();
  }
}
