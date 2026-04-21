import 'package:flutter/rendering.dart';
import 'package:flutter/semantics.dart';
import '../core/a11y_issue.dart';
import '../config/a11y_config.dart';

/// Base class for rules that inspect the **semantics** tree.
///
/// Implement [check] to receive a single [SemanticsNode] and its pre-computed
/// global bounding rect.  Return an empty list if the node is healthy.
abstract class A11yRule {
  const A11yRule();

  /// Unique identifier, e.g. "A11Y-001".
  String get id;

  /// Human-readable rule name.
  String get name;

  /// Inspect [node] (at [globalRect] in screen logical pixels) and return
  /// any detected [A11yIssue]s.
  List<A11yIssue> check(SemanticsNode node, Rect globalRect, A11yConfig config);
}

/// Base class for rules that must inspect the **render** tree directly.
///
/// Useful for rules that require layout information not available in the
/// semantics tree (e.g. exact pixel colors for contrast analysis).
abstract class RenderA11yRule {
  const RenderA11yRule();

  String get id;
  String get name;

  /// Walk [root] and return all detected issues.
  List<A11yIssue> checkRenderTree(RenderObject root, A11yConfig config);
}
