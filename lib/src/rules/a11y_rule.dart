import 'package:flutter/rendering.dart';
import 'package:flutter/semantics.dart';
import '../core/a11y_issue.dart';
import '../config/a11y_config.dart';

/// Base class for rules that inspect the **semantics** tree.
abstract class A11yRule {
  const A11yRule();

  String get id;
  String get name;

  /// Inspect [node] (at [globalRect] in screen logical pixels) and return
  /// any detected [A11yIssue]s.
  ///
  /// [renderObject] is the [RenderObject] that owns this semantics node.
  /// It is provided in debug mode only (null in release or if the mapping
  /// fails). Use it exclusively for [extractCreatorInfo] — do not rely on
  /// it for layout decisions.
  List<A11yIssue> check(
    SemanticsNode node,
    Rect globalRect,
    A11yConfig config,
    RenderObject? renderObject, // ← NEW
  );
}

/// Base class for rules that inspect the **render** tree directly.
abstract class RenderA11yRule {
  const RenderA11yRule();

  String get id;
  String get name;

  List<A11yIssue> checkRenderTree(RenderObject root, A11yConfig config);
}
