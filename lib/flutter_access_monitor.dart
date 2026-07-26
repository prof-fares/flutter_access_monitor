/// A Flutter developer tool that automatically detects WCAG accessibility
/// issues during **debug** builds and renders visual overlays — zero impact
/// in release mode.
///
/// ## Quick start
/// ```dart
/// void main() => runApp(
///   A11yAuditOverlay(child: MyApp()),
/// );
/// ```
///
/// ## What it checks
///
/// | Rule      | Version | What                                      |
/// |-----------|---------|-------------------------------------------|
/// | A11Y-001  | v0.1    | Touch target < 44×44 pt (WCAG 2.5.5)     |
/// | A11Y-002  | v0.1    | Interactive/image missing label (WCAG 4.1.2 / 1.1.1) |
/// | A11Y-003  | v0.2    | Contrast ratio below WCAG AA/AAA (1.4.3)  |
library flutter_a11y_audit;

// Core models
export 'src/core/a11y_issue.dart';
export 'src/core/severity.dart';

// Configuration
export 'src/config/a11y_config.dart';
export 'src/config/wcag_level.dart';
// Navigation  ← NEW in this release
export 'src/config/navigator_observer.dart';
// Rules (exported for custom rule extension)
export 'src/rules/a11y_rule.dart';

// Utilities (exported for testing and custom rules)
export 'src/utils/color_utills.dart';

// Main widget
export 'src/ui/a11y_audit_overlay.dart';
