import 'package:flutter/material.dart';
import 'package:flutter_access_monitor/flutter_access_monitor.dart';

/// Example app that intentionally contains accessibility issues so you can see
/// flutter_a11y_audit's overlays in action.
///
/// Issues present:
///   ① Tiny icon button (A11Y-001 — touch target 28×28 pt)
///   ② Icon without semantics label (A11Y-002)
///   ③ Low-contrast text (A11Y-003 — grey on white)
///   ④ Image without alt text (A11Y-002)
///
/// The green card shows a correctly accessible button for comparison.
void main() {
  runApp(
    A11yAuditOverlay(
      config: A11yConfig(
        wcagLevel: WcagLevel.aa,
        minimumSeverity: Severity.warning,
        onIssuesFound: (issues) {
          debugPrint('[A11y] Found ${issues.length} issue(s)');
          for (final i in issues) {
            debugPrint('  ${i.ruleId} — ${i.title}');
          }
        },
      ),
      child: const ExampleApp(),
    ),
  );
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'A11y Audit — Example',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF534AB7),
        useMaterial3: true,
      ),
      home: const ExampleScreen(),
    );
  }
}

class ExampleScreen extends StatefulWidget {
  const ExampleScreen({super.key});

  @override
  State<ExampleScreen> createState() => _ExampleScreenState();
}

class _ExampleScreenState extends State<ExampleScreen> {
  bool _toggled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('flutter_a11y_audit demo'),
        backgroundColor: const Color(0xFF534AB7),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionLabel('Issues detected by the package'),
            const SizedBox(height: 8),

            // ── ① Touch target too small ──────────────────────────────
            _IssueCard(
              label: '① Touch target too small (A11Y-001)',
              color: const Color(0xFFFCEBEB),
              borderColor: const Color(0xFFE24B4A),
              child: Row(
                children: [
                  const Text('A tiny icon button: '),
                  // 28×28 — below the 44×44 minimum
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.star, size: 16),
                      onPressed: () {},
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // ── ② Missing semantics label ─────────────────────────────
            _IssueCard(
              label: '② Icon button with no label (A11Y-002)',
              color: const Color(0xFFFCEBEB),
              borderColor: const Color(0xFFE24B4A),
              child: Row(
                children: [
                  const Text('No tooltip or semantics: '),
                  // No tooltip — screen reader says "button" only
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // ── ③ Low contrast ────────────────────────────────────────
            _IssueCard(
              label: '③ Low-contrast text (A11Y-003)',
              color: const Color(0xFFFCEBEB),
              borderColor: const Color(0xFFE24B4A),
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: const Text(
                  'This grey text has a contrast ratio of ~2.3:1 — '
                  'far below the 4.5:1 WCAG AA minimum.',
                  style: TextStyle(
                    color: Color(0xFFBBBBBB), // ← low contrast
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // ── ④ Image without description ───────────────────────────
            _IssueCard(
              label: '④ Image with no alt text (A11Y-002)',
              color: const Color(0xFFFCEBEB),
              borderColor: const Color(0xFFE24B4A),
              child: Image.network(
                'https://picsum.photos/200/80',
                // No semanticLabel — screen readers cannot describe this
                width: 200,
                height: 80,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 200,
                  height: 80,
                  color: const Color(0xFFEEEEEE),
                  child: const Center(child: Text('Image placeholder')),
                ),
              ),
            ),
            const SizedBox(height: 24),

            _SectionLabel('Correct implementations (no issues)'),
            const SizedBox(height: 8),

            // ── ✓ Correct button ──────────────────────────────────────
            _IssueCard(
              label: '✓ Properly labelled icon button',
              color: const Color(0xFFE1F5EE),
              borderColor: const Color(0xFF1D9E75),
              child: Row(
                children: [
                  const Text('With tooltip: '),
                  IconButton(
                    tooltip: 'Add to favourites',
                    icon: const Icon(Icons.favorite_border),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // ── ✓ Correct contrast ────────────────────────────────────
            _IssueCard(
              label: '✓ High-contrast text (ratio ≈ 12:1)',
              color: const Color(0xFFE1F5EE),
              borderColor: const Color(0xFF1D9E75),
              child: const Text(
                'Dark text on a white background passes WCAG AA easily.',
                style: TextStyle(color: Color(0xFF1A1A2E), fontSize: 14),
              ),
            ),
            const SizedBox(height: 10),

            // ── ✓ Toggle with correct semantics ───────────────────────
            _IssueCard(
              label: '✓ Switch with full semantics',
              color: const Color(0xFFE1F5EE),
              borderColor: const Color(0xFF1D9E75),
              child: Semantics(
                label: 'Enable notifications',
                toggled: _toggled,
                child: SwitchListTile(
                  title: const Text('Enable notifications'),
                  value: _toggled,
                  onChanged: (v) => setState(() => _toggled = v),
                ),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

// ── Internal helper widgets ──────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Color(0xFF534AB7),
        letterSpacing: 0.2,
      ),
    );
  }
}

class _IssueCard extends StatelessWidget {
  const _IssueCard({
    required this.label,
    required this.child,
    required this.color,
    required this.borderColor,
  });

  final String label;
  final Widget child;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: borderColor.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
