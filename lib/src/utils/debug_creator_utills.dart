import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Holds the extracted debug info from a [RenderObject]'s creator chain.
class DebugCreatorInfo {
  const DebugCreatorInfo({this.chain, this.widgetType});

  /// Ancestor chain string, e.g. "IconButton ← Row ← AppBar ← MyScreen"
  final String? chain;

  /// The immediate widget type, e.g. "IconButton"
  final String? widgetType;
}

/// Extracts widget creator info from [node] in debug mode.
///
/// How it works:
/// 1. [RenderObject.debugCreator] holds a [DebugCreator] instance (a
///    Flutter-internal class in widgets/framework.dart).
/// 2. [DebugCreator] has one field: [Element element] — the element that
///    "owns" this render object.
/// 3. [Element.debugGetCreatorChain] walks up the element tree and returns
///    a formatted ancestor string.
///
/// This is exactly the same mechanism Flutter uses for its own error messages
/// ("The relevant error-causing widget was: ...").
///
/// Returns [DebugCreatorInfo] with null fields in release mode or on failure.
DebugCreatorInfo extractCreatorInfo(RenderObject node) {
  // Zero overhead in release builds — the debugCreator field doesn't
  // even exist in release mode (it's stripped by the compiler).
  if (!kDebugMode) return const DebugCreatorInfo();

  try {
    // debugCreator is typed as `Object?` in RenderObject but is always
    // a DebugCreator instance when set by the framework.
    // DebugCreator is not publicly exported, so we access it dynamically.
    final dynamic creator = node.debugCreator;
    if (creator == null) return const DebugCreatorInfo();

    // DebugCreator.element is the Element that called createRenderObject().
    // Using `as dynamic` to avoid importing the internal DebugCreator type.
    final Element? element = (creator as dynamic).element as Element?;
    if (element == null) return const DebugCreatorInfo();

    // debugGetCreatorChain(n) returns the top-n ancestors joined by " ← "
    // Example: "IconButton ← Row ← AppBar ← Scaffold ← MyHomeScreen ← ..."
    final String chain = element.debugGetCreatorChain(12);

    // The first segment before the first " ← " is the immediate widget type.
    final String widgetType = chain.contains(' ← ')
        ? chain.substring(0, chain.indexOf(' ← '))
        : chain;

    return DebugCreatorInfo(chain: chain, widgetType: widgetType);
  } catch (_) {
    // The element may be unmounted or the creator may be in an unexpected
    // state during a hot reload or fast navigation. Fail silently.
    return const DebugCreatorInfo();
  }
}
