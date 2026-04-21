import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../core/a11y_issue.dart';
import '../core/engine.dart';
import '../core/severity.dart';
import '../config/a11y_config.dart';
import 'audit_panel.dart';
import 'issue_painter.dart';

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
  });

  final Widget child;
  final A11yConfig config;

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

  // ── Lifecycle ────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    if (!kDebugMode) return;
    // Keep the semantics tree alive so the engine can inspect it.
    _semanticsHandle = WidgetsBinding.instance.ensureSemantics();
    WidgetsBinding.instance.addObserver(this);
    // First check after the initial layout.
    WidgetsBinding.instance.addPostFrameCallback((_) => _schedule());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _semanticsHandle?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Trigger a re-check whenever device metrics change (rotation, keyboard, …).
  @override
  void didChangeMetrics() {
    if (kDebugMode) _schedule();
  }

  // ── Check scheduling ─────────────────────────────────────────────────────

  /// Schedule a debounced re-check.  Rapid calls (e.g. during a route
  /// transition) are collapsed into a single run 600 ms after the last call.
  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _runChecks);
  }

  void _runChecks() {
    if (!mounted || !kDebugMode || _checking) return;
    _checking = true;

    // Wait until the next frame so layout/semantics are fully up to date.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _checking = false;
        return;
      }

      final RenderObject? renderRoot = _childKey.currentContext
          ?.findRenderObject();

      final List<A11yIssue> fresh = A11yEngine(
        config: widget.config,
      ).analyze(renderRoot: renderRoot);

      widget.config.onIssuesFound?.call(fresh);
      _checking = false;

      if (mounted && _issuesChanged(fresh, _issues)) {
        setState(() => _issues = fresh);
      }
    });
  }

  /// Shallow diff to avoid unnecessary repaints.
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

    // Schedule a check after every build (e.g. navigation changes the screen)
    // using a flag to avoid flooding.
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
          KeyedSubtree(key: _childKey, child: widget.child),

          // ── Issue overlays (non-interactive) ───────────────────────────
          if (_overlaysVisible && _issues.isNotEmpty)
            Positioned.fill(
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: IssuePainter(
                      issues: _issues,
                      selectedIssue: _selectedIssue,
                    ),
                  ),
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
