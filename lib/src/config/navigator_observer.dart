import 'package:flutter/material.dart';

/// A [NavigatorObserver] that notifies the [A11yAuditOverlay] whenever a route
/// is pushed, popped, or replaced so stale issues can be cleared immediately.
///
/// ### Setup (one-time, in your app)
///
/// ```dart
/// // 1. Create a single instance — keep it alive (e.g. top-level or in state).
/// final _a11yObserver = A11yNavigatorObserver();
///
/// // 2. Hand it to MaterialApp.
/// MaterialApp(
///   navigatorObservers: [_a11yObserver],
///   home: const MyHomePage(),
/// )
///
/// // 3. Pass the same instance to the overlay.
/// A11yAuditOverlay(
///   navigatorObserver: _a11yObserver,
///   child: MaterialApp( ... ),
/// )
/// ```
///
/// When a route transition starts the overlay **immediately** clears the old
/// issue list so no stale overlays are visible during the animation, then
/// re-runs the audit once the new screen has settled.
class A11yNavigatorObserver extends NavigatorObserver with ChangeNotifier {
  // ── NavigatorObserver callbacks ──────────────────────────────────────────

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _onRouteEvent();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _onRouteEvent();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _onRouteEvent();

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _onRouteEvent();

  // ── Internal ─────────────────────────────────────────────────────────────

  void _onRouteEvent() {
    // NavigatorObserver callbacks can fire during the Navigator's own build
    // phase (e.g. restoreState / _firstBuild on app start-up).  Calling
    // notifyListeners() synchronously at that point causes any listener that
    // calls setState() to throw "setState() called during build".
    //
    // Deferring to addPostFrameCallback guarantees the notification is
    // delivered only after the current frame is fully committed, which is
    // always a safe moment to mutate widget state.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }
}
