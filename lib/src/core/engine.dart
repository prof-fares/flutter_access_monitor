import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'a11y_issue.dart';
import '../config/a11y_config.dart';
import '../rules/a11y_rule.dart';
import '../rules/touch_target_rule.dart';
import '../rules/missing_semantics_rule.dart';
import '../rules/contrast_rule.dart';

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

  List<A11yIssue> analyze({RenderObject? renderRoot, Rect? excludeRect}) {
    final List<A11yIssue> issues = [];

    // ── Build the id→RenderObject map ONCE per analyze() call ────────────
    //
    // Why once? Walking the render tree is O(n) in the number of render
    // objects. We do it here rather than inside each rule so it only happens
    // once no matter how many semantics rules are registered.
    //
    // The map is empty in release mode (kDebugMode guard is inside
    // _buildSemanticsMap) and when renderRoot is null, so rules always
    // handle a null renderObject gracefully.
    final Map<int, RenderObject> semanticsMap = renderRoot != null
        ? _buildSemanticsMap(renderRoot)
        : {};

    // ── Semantics-tree rules ─────────────────────────────────────────────
    if (_semanticsRules.isNotEmpty) {
      final SemanticsOwner? owner =
          WidgetsBinding.instance.pipelineOwner.semanticsOwner;
      final SemanticsNode? root = owner?.rootSemanticsNode;
      if (root != null) {
        _walkSemantics(
          root,
          Matrix4.identity(),
          issues,
          excludeRect,
          semanticsMap, // ← threaded through
        );
      }
    }

    // ── Render-tree rules ────────────────────────────────────────────────
    if (_renderRules.isNotEmpty && renderRoot != null) {
      for (final rule in _renderRules) {
        try {
          issues.addAll(rule.checkRenderTree(renderRoot, config));
        } catch (_) {}
      }
    }

    return _deduplicate(
      issues
          .where((i) => i.severity.index <= config.minimumSeverity.index)
          .toList(),
    );
  }

  // ── Semantics→RenderObject map ───────────────────────────────────────────

  /// Walks the render tree rooted at [root] and builds a map from each
  /// [SemanticsNode.id] to the [RenderObject] that owns it.
  ///
  /// A [RenderObject] "owns" a semantics node when [RenderObject.debugSemantics]
  /// returns a non-null value — meaning this render object was responsible for
  /// contributing that node to the semantics tree.
  ///
  /// Only populated in debug mode; returns an empty map otherwise.
  Map<int, RenderObject> _buildSemanticsMap(RenderObject root) {
    final map = <int, RenderObject>{};
    if (!kDebugMode) return map; // ← zero cost in release builds
    _collectSemanticsOwners(root, map);
    return map;
  }

  /// Recursive DFS collector.
  ///
  /// For each [RenderObject], we check [debugSemantics]:
  /// - null  → this render object doesn't directly own a semantics node
  ///           (it may still be part of the semantics tree via a parent's
  ///           node, or it may be excluded from semantics entirely)
  /// - non-null → record id → this render object
  ///
  /// Note: multiple render objects CAN share the same semantics node id
  /// in edge cases (merged semantics). The last one written wins, which is
  /// fine — any of them gives a usable creator chain for the same widget area.
  void _collectSemanticsOwners(RenderObject node, Map<int, RenderObject> map) {
    try {
      // debugSemantics is a debug-only field. In release builds this getter
      // doesn't exist and would throw — but we're already guarded by the
      // kDebugMode check in _buildSemanticsMap.
      final SemanticsNode? semanticsNode = node.debugSemantics;
      if (semanticsNode != null) {
        map[semanticsNode.id] = node;
      }
    } catch (_) {
      // The render object may be in a transient inconsistent state
      // (e.g. during a hot-reload or fast navigation). Skip it.
    }

    // Continue walking all children regardless of whether this node
    // had semantics — children may have their own semantics nodes.
    node.visitChildren((child) => _collectSemanticsOwners(child, map));
  }

  // ── Semantics traversal ──────────────────────────────────────────────────

  void _walkSemantics(
    SemanticsNode node,
    Matrix4 parentTransform,
    List<A11yIssue> issues,
    Rect? excludeRect,
    Map<int, RenderObject> semanticsMap, // ← added
  ) {
    final Matrix4 localTransform = parentTransform.clone();
    if (node.transform != null) {
      localTransform.multiply(node.transform!);
    }
    final Rect globalRect = MatrixUtils.transformRect(
      localTransform,
      node.rect,
    );

    if (excludeRect != null && excludeRect.overlaps(globalRect)) return;

    // Look up the render object for this semantics node.
    // Will be null if the map is empty (release mode) or if this particular
    // node had no direct render-object owner found during the tree walk.
    final RenderObject? renderObject = semanticsMap[node.id];

    for (final rule in _semanticsRules) {
      try {
        issues.addAll(
          rule.check(
            node,
            globalRect,
            config,
            renderObject, // ← passed to every rule
          ),
        );
      } catch (_) {}
    }

    node.visitChildren((child) {
      _walkSemantics(child, localTransform, issues, excludeRect, semanticsMap);
      return true;
    });
  }

  // ── Deduplication ────────────────────────────────────────────────────────

  static List<A11yIssue> _deduplicate(List<A11yIssue> issues) {
    final seen = <String>{};
    return issues.where((issue) {
      final key =
          '${issue.ruleId}|${issue.globalRect.left.round()},'
          '${issue.globalRect.top.round()}';
      return seen.add(key);
    }).toList();
  }
}
