import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../config/navigator_observer.dart';
import '../core/a11y_issue.dart';
import '../core/engine.dart';
import '../core/severity.dart';
import '../config/a11y_config.dart';
import 'audit_panel.dart';
import 'issue_overlay.dart';

/// Wraps your entire application and renders accessibility-issue overlays
/// during **debug** builds only.
///
/// ### Minimal usage
/// ```dart
/// void main() => runApp(
///   A11yAuditOverlay(child: MyApp()),
/// );
/// ```
///
/// ### Custom configuration
/// ```dart
/// A11yAuditOverlay(
///   config: A11yConfig(
///     wcagLevel: WcagLevel.aaa,
///     minimumSeverity: Severity.critical,
///     onIssuesFound: (issues) => print(issues),
///   ),
///   child: MyApp(),
/// )
/// ```
///
/// In **release** mode the widget returns [child] directly with zero overhead.
class A11yAuditOverlay extends StatefulWidget {
  const A11yAuditOverlay({
    super.key,
    required this.child,
    this.config = const A11yConfig(),

    /// FIX #1 — Supply this to get immediate issue-clearing on navigation.
    /// Create one [A11yNavigatorObserver], add it to [MaterialApp.navigatorObservers],
    /// and pass the same instance here.
    this.navigatorObserver,
  });

  final Widget child;
  final A11yConfig config;
  final A11yNavigatorObserver? navigatorObserver;

  @override
  State<A11yAuditOverlay> createState() => _A11yAuditOverlayState();
}

class _A11yAuditOverlayState extends State<A11yAuditOverlay>
    with WidgetsBindingObserver {
  // ── State ────────────────────────────────────────────────────────────────
  List<A11yIssue> _issues = [];
  A11yIssue? _selectedIssue;
  bool _panelOpen = false;
  bool _overlaysVisible = true;

  // ── Internals ────────────────────────────────────────────────────────────
  final GlobalKey _childKey = GlobalKey();
  SemanticsHandle? _semanticsHandle;
  Timer? _debounce;
  bool _checking = false;
  bool _buildPending = false;

  // FIX #7 — Engine is created once and reused across all checks.
  // Previously a new A11yEngine was instantiated inside _runChecks on every
  // debounce tick, allocating fresh rule lists each time for no reason.
  late A11yEngine _engine;

  // ── Lifecycle ────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    if (!kDebugMode) return;

    _engine = A11yEngine(config: widget.config);

    // Keep the semantics tree alive so the engine can inspect it.
    _semanticsHandle = WidgetsBinding.instance.ensureSemantics();
    WidgetsBinding.instance.addObserver(this);

    // FIX #1 — Subscribe to route changes. When a route fires we immediately
    // clear stale issues so no ghost overlays appear during the transition,
    // then schedule a fresh check once the new screen has settled.
    widget.navigatorObserver?.addListener(_onRouteChanged);

    // First check after the initial layout.
    WidgetsBinding.instance.addPostFrameCallback((_) => _schedule());
  }

  @override
  void didUpdateWidget(A11yAuditOverlay old) {
    super.didUpdateWidget(old);
    if (!kDebugMode) return;

    // Re-wire the observer if the instance changed between builds.
    if (old.navigatorObserver != widget.navigatorObserver) {
      old.navigatorObserver?.removeListener(_onRouteChanged);
      widget.navigatorObserver?.addListener(_onRouteChanged);
    }

    // Rebuild the engine when config changes.
    if (old.config != widget.config) {
      _engine = A11yEngine(config: widget.config);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _semanticsHandle?.dispose();
    widget.navigatorObserver?.removeListener(_onRouteChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Trigger a re-check whenever device metrics change (rotation, keyboard, …).
  @override
  void didChangeMetrics() {
    if (kDebugMode) _schedule();
  }

  // ── Navigation handling ──────────────────────────────────────────────────

  /// FIX #1 — Called the moment a route event fires.
  ///
  /// Clears the issue list and closes the panel immediately (so no stale
  /// overlays are visible during the animation), then schedules a fresh check.
  ///
  /// The debounce uses a longer delay here than the normal 600 ms to ensure
  /// the route's enter animation has fully completed before we scan the new
  /// screen.  Most Flutter route transitions animate for 300–400 ms;
  /// 700 ms gives a comfortable margin.
  void _onRouteChanged() {
    if (!mounted) return;
    setState(() {
      _issues = [];
      _selectedIssue = null;
      _panelOpen = false;
    });
    _schedule(delay: const Duration(milliseconds: 700));
  }

  // ── Check scheduling ─────────────────────────────────────────────────────

  /// Schedule a debounced re-check.  Rapid calls (e.g. during a route
  /// transition) are collapsed into a single run [delay] after the last call.
  void _schedule({Duration delay = const Duration(milliseconds: 600)}) {
    _debounce?.cancel();
    _debounce = Timer(delay, _runChecks);
  }

  void _runChecks() {
    if (!mounted || !kDebugMode) return;

    // Guard against overlapping runs.  If a check is already in-flight we
    // reschedule rather than silently dropping the request — this prevents
    // the flag from acting as a permanent gate after a scroll fires during
    // an ongoing check.
    if (_checking) {
      _schedule();
      return;
    }

    _checking = true;
    // myLog("_runChecks started");

    // scheduleFrame() ensures addPostFrameCallback fires even on a fully
    // idle screen (no animations, no rebuilds).
    WidgetsBinding.instance.scheduleFrame();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // myLog("_runChecks postFrame mounted=$mounted");
      if (!mounted) {
        _checking = false;
        return;
      }

      final RenderObject? renderRoot = _childKey.currentContext
          ?.findRenderObject();

      final List<A11yIssue> fresh = _engine.analyze(renderRoot: renderRoot);

      widget.config.onIssuesFound?.call(fresh);
      _checking = false;

      if (mounted && _issuesChanged(fresh, _issues)) {
        // myLog("_runChecks: issues changed → repaint");
        setState(() => _issues = fresh);
      }
    });
  }

  /// Shallow diff — relies on [A11yIssue.==] being correctly implemented.
  static bool _issuesChanged(List<A11yIssue> a, List<A11yIssue> b) {
    if (a.length != b.length) return true;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return true;
    }
    return false;
  }

  // ── UI helpers ───────────────────────────────────────────────────────────

  void _togglePanel() => setState(() {
    _panelOpen = !_panelOpen;
    if (!_panelOpen) _selectedIssue = null;
  });

  void _selectIssue(A11yIssue? issue) => setState(() => _selectedIssue = issue);

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // ── RELEASE MODE: zero overhead ──────────────────────────────────────
    if (!kDebugMode) return widget.child;

    // Schedule a check after every build (e.g. navigation changes the screen).
    if (!_buildPending) {
      _buildPending = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _buildPending = false;
        _schedule();
      });
    }

    // Wrap in Directionality so our overlay widgets (FAB, panel) render
    // correctly even when placed before MaterialApp.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          // ── App content ────────────────────────────────────────────────
          // NotificationListener re-audits whenever any scroll occurs so the
          // IssuePainter always paints up-to-date screen positions.  A short
          // debounce (120 ms) keeps it responsive without hammering the engine
          // on every pixel of the scroll.
          NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (kDebugMode) {
                _schedule(delay: const Duration(milliseconds: 120));
              }
              return false; // do not absorb the notification
            },
            child: KeyedSubtree(key: _childKey, child: widget.child),
          ),

          // ── Issue overlays (tappable badge + tooltip) ─────────────────
          if (_overlaysVisible && _issues.isNotEmpty)
            Positioned.fill(
              child: ExcludeSemantics(
                child: IssueOverlayLayer(
                  issues: _issues,
                  selectedIssue: _selectedIssue,
                  onIssueSelected: _selectIssue,
                ),
              ),
            ),

          // ── Floating audit button ──────────────────────────────────────
          if (widget.config.showFloatingButton)
            Positioned(
              bottom: MediaQuery.of(context).padding.bottom + 80,
              right: 12,
              child: ExcludeSemantics(
                child: _AuditFab(
                  issues: _issues,
                  panelOpen: _panelOpen,
                  overlaysVisible: _overlaysVisible,
                  onTap: _togglePanel,
                  onToggleOverlays: () =>
                      setState(() => _overlaysVisible = !_overlaysVisible),
                ),
              ),
            ),

          // ── Audit panel ────────────────────────────────────────────────
          if (_panelOpen)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ExcludeSemantics(
                child: AuditPanel(
                  issues: _issues,
                  selectedIssue: _selectedIssue,
                  onIssueSelected: _selectIssue,
                  onClose: _togglePanel,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── _AuditFab ─────────────────────────────────────────────────────────────

class _AuditFab extends StatelessWidget {
  const _AuditFab({
    required this.issues,
    required this.panelOpen,
    required this.overlaysVisible,
    required this.onTap,
    required this.onToggleOverlays,
  });

  final List<A11yIssue> issues;
  final bool panelOpen;
  final bool overlaysVisible;
  final VoidCallback onTap;
  final VoidCallback onToggleOverlays;

  @override
  Widget build(BuildContext context) {
    final int nCritical = issues
        .where((i) => i.severity == Severity.critical)
        .length;
    final int nWarning = issues
        .where((i) => i.severity == Severity.warning)
        .length;

    final Color accent = nCritical > 0
        ? const Color(0xFFE24B4A)
        : nWarning > 0
        ? const Color(0xFFEF9F27)
        : const Color(0xFF1D9E75);

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Toggle overlays button
        GestureDetector(
          onTap: onToggleOverlays,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.65),
              shape: BoxShape.circle,
            ),
            child: Icon(
              overlaysVisible
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: Colors.white.withOpacity(0.9),
              size: 14,
            ),
          ),
        ),
        const SizedBox(width: 6),
        // Main chip
        GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.accessibility_new_rounded,
                  color: Colors.white,
                  size: 15,
                ),
                const SizedBox(width: 5),
                Text(
                  issues.isEmpty
                      ? 'A11y ✓'
                      : '${issues.length} issue${issues.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                  ),
                ),
                if (panelOpen) ...[
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
