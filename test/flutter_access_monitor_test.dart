import 'package:flutter/material.dart';
import 'package:flutter_access_monitor/flutter_access_monitor.dart';
import 'package:flutter_access_monitor/src/config/a11y_config.dart';
import 'package:flutter_access_monitor/src/ui/a11y_audit_overlay.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // ── ColorUtils ──────────────────────────────────────────────────────────
  group('ColorUtils', () {
    test('black on white has maximum contrast (21:1)', () {
      final double ratio = ColorUtils.contrastRatio(Colors.black, Colors.white);
      expect(ratio, closeTo(21.0, 0.1));
    });

    test('white on white has minimum contrast (1:1)', () {
      final double ratio = ColorUtils.contrastRatio(Colors.white, Colors.white);
      expect(ratio, closeTo(1.0, 0.01));
    });

    test('passes WCAG AA for dark text on light background', () {
      // Navy (#001F5A) on white — should comfortably pass AA
      const Color text = Color(0xFF001F5A);
      const Color bg = Color(0xFFFFFFFF);
      expect(ColorUtils.contrastRatio(text, bg), greaterThanOrEqualTo(4.5));
    });

    test('fails WCAG AA for light grey on white', () {
      // #BBBBBB on white — common failing combination
      const Color text = Color(0xFFBBBBBB);
      const Color bg = Color(0xFFFFFFFF);
      expect(ColorUtils.contrastRatio(text, bg), lessThan(4.5));
    });

    test('suggestForeground returns a colour that passes target ratio', () {
      const Color fg = Color(0xFFBBBBBB);
      const Color bg = Color(0xFFFFFFFF);
      final Color suggested = ColorUtils.suggestForeground(fg, bg, 4.5);
      expect(
        ColorUtils.contrastRatio(suggested, bg),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('semi-transparent foreground is blended before ratio calculation', () {
      // 50% black on white ≈ #808080 on white — should be around 3.9:1
      const Color fg = Color(0x80000000); // black @ 50% alpha
      const Color bg = Colors.white;
      final double ratio = ColorUtils.contrastRatio(fg, bg);
      expect(ratio, greaterThan(1.0));
      expect(ratio, lessThan(21.0));
    });

    test('toHex produces uppercase 6-char hex with #', () {
      expect(ColorUtils.toHex(const Color(0xFF1A2B3C)), '#1A2B3C');
      expect(ColorUtils.toHex(Colors.black), '#000000');
      expect(ColorUtils.toHex(Colors.white), '#FFFFFF');
    });
  });

  // ── A11yAuditOverlay ────────────────────────────────────────────────────
  group('A11yAuditOverlay', () {
    testWidgets('renders child without modification in release mode', (
      tester,
    ) async {
      // We can only test the debug branch in tests, but we verify the widget
      // builds successfully.
      await tester.pumpWidget(
        A11yAuditOverlay(
          config: const A11yConfig(showFloatingButton: false),
          child: const MaterialApp(home: Scaffold(body: Text('hello'))),
        ),
      );
      expect(find.text('hello'), findsOneWidget);
    });

    testWidgets('floating button appears in debug mode', (tester) async {
      await tester.pumpWidget(
        A11yAuditOverlay(
          child: const MaterialApp(home: Scaffold(body: Text('hello'))),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1000));
      // FAB text is either 'A11y ✓' or 'N issues'
      expect(find.textContaining(RegExp(r'A11y|issue')), findsWidgets);
    });
  });

  // ── A11yConfig ──────────────────────────────────────────────────────────
  group('A11yConfig', () {
    test('defaults are production-safe', () {
      const config = A11yConfig();
      expect(config.wcagLevel, WcagLevel.aa);
      expect(config.minimumTouchTargetSize, 44.0);
      expect(config.checkTouchTargets, true);
      expect(config.checkSemanticsLabels, true);
      expect(config.checkContrast, true);
    });
  });
}
