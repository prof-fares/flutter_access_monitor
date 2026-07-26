<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://img.shields.io/pub/v/flutter_access_monitor?label=pub.dev&logo=flutter&color=blue">
  <img alt="pub.dev" src="https://img.shields.io/pub/v/flutter_access_monitor?label=pub.dev&logo=flutter">
</picture>
![License](https://img.shields.io/badge/license-MIT-green)
![Flutter](https://img.shields.io/badge/Flutter-%3E%3D1.17.0-blue?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-%5E3.11.0-blue?logo=dart)

# Flutter Access Monitor

**Real-time WCAG accessibility auditing for Flutter apps — debug only, zero overhead in production.**

Flutter Access Monitor automatically scans your widget tree for accessibility violations and renders visual overlays directly on the offending widgets. Catch contrast ratio failures, missing semantics labels, and undersized touch targets **before** they reach users.

```dart
void main() => runApp(
  A11yAuditOverlay(child: MyApp()),
);
```

---

## Features

- **3 built-in WCAG rules** — touch targets (2.5.5), missing labels (4.1.2 / 1.1.1), colour contrast (1.4.3 / 1.4.6)
- **Visual overlays** — coloured borders + tappable badges highlight every issue inline
- **Audit panel** — expandable bottom sheet with descriptions, fix hints, and widget creator chains
- **Floating audit button** — shows issue count at a glance, toggles overlays on/off
- **Debounced re-audit** — automatically rescans on scroll, rotation, and navigation
- **Navigator integration** — clears stale issues the instant a route transition starts
- **Configurable** — WCAG AA/AAA, severity filtering, per-rule toggles, minimum touch target size
- **Production-safe** — completely stripped in release builds (not a single extra widget or traversal)
- **Zero dependencies** — built entirely on `package:flutter`, no third-party packages

---

## Installation

```yaml
dependencies:
  flutter_access_monitor: ^0.0.6
```

Then run:

```bash
flutter pub get
```

---

## Quick Start

Wrap your root widget with `A11yAuditOverlay`. That's it.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_access_monitor/flutter_access_monitor.dart';

void main() {
  runApp(
    A11yAuditOverlay(
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: const MyHomePage(),
    );
  }
}
```

In **debug mode** you'll see a floating badge in the bottom-right corner showing the issue count. Tap it to open the audit panel. In **release mode** the overlay vanishes completely — zero impact.

---

## Usage

### Configuration

Customize which checks run and how strict they are:

```dart
A11yAuditOverlay(
  config: A11yConfig(
    wcagLevel: WcagLevel.aaa,       // Stricter AAA thresholds
    minimumSeverity: Severity.warning, // Ignore 'info' issues
    minimumTouchTargetSize: 48.0,     // Your own minimum
    checkTouchTargets: true,
    checkSemanticsLabels: true,
    checkContrast: true,
    showFloatingButton: true,
    onIssuesFound: (issues) {
      // Send to your analytics or CI logger
      debugPrint('[A11y] ${issues.length} issue(s) found');
    },
  ),
  child: const MyApp(),
)
```

### All Config Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `wcagLevel` | `WcagLevel` | `aa` | Conformance level for contrast thresholds |
| `minimumTouchTargetSize` | `double` | `44.0` | Minimum touch target dimension (logical px) |
| `checkTouchTargets` | `bool` | `true` | Enable A11Y-001 (touch target size) |
| `checkSemanticsLabels` | `bool` | `true` | Enable A11Y-002 (missing labels) |
| `checkContrast` | `bool` | `true` | Enable A11Y-003 (colour contrast) |
| `minimumSeverity` | `Severity` | `warning` | Minimum severity to surface |
| `onIssuesFound` | callback | `null` | Fired after every scan |
| `showFloatingButton` | `bool` | `true` | Show/hide the floating audit button |

### Navigator Integration

For immediate issue-clearing on route transitions, use `A11yNavigatorObserver`:

```dart
// 1. Create a shared instance (top-level or state field)
final _a11yObserver = A11yNavigatorObserver();

// 2. Add to MaterialApp
MaterialApp(
  navigatorObservers: [_a11yObserver],
  home: const MyHomePage(),
)

// 3. Pass to the overlay
A11yAuditOverlay(
  navigatorObserver: _a11yObserver,
  child: MaterialApp( ... ),
)
```

Now when the user navigates, stale overlays clear instantly and a fresh audit runs after the transition completes.

### Callback Integration

Use `onIssuesFound` to pipe issues into your own tooling:

```dart
A11yAuditOverlay(
  config: A11yConfig(
    onIssuesFound: (issues) {
      // Log to console
      for (final issue in issues) {
        debugPrint('[${issue.ruleId}] ${issue.title} @ ${issue.globalRect}');
      }
    },
  ),
  child: const MyApp(),
)
```

---

## Rules Reference

| ID | Rule | WCAG Criterion | Severity | Description |
|----|------|---------------|----------|-------------|
| A11Y-001 | Touch target too small | [2.5.5](https://www.w3.org/WAI/WCAG21/Understanding/target-size.html) | Critical | Interactive element smaller than 44×44 pt |
| A11Y-002 | Missing semantics label | [4.1.2](https://www.w3.org/WAI/WCAG21/Understanding/name-role-value.html) / [1.1.1](https://www.w3.org/WAI/WCAG21/Understanding/non-text-content.html) | Critical | Interactive element or image with no accessible name |
| A11Y-003 | Insufficient colour contrast | [1.4.3](https://www.w3.org/WAI/WCAG21/Understanding/contrast-minimum.html) (AA) / [1.4.6](https://www.w3.org/WAI/WCAG21/Understanding/contrast-enhanced.html) (AAA) | Critical | Text contrast below required ratio |

Each issue includes:
- The affected **widget type** and its **creator chain** (e.g. `IconButton ← Row ← AppBar ← MyScreen`)
- A human-readable **description** of the violation
- An actionable **fix hint** (including a suggested colour hex for contrast failures)
- The **screen-space bounding box** so you can locate it visually

---

## Architecture

```
┌─────────────────────────────────────────────┐
│               A11yAuditOverlay               │
│  ┌───────────────────────────────────────┐   │
│  │           App content (child)         │   │
│  └───────────────────────────────────────┘   │
│  ┌───────────────────────────────────────┐   │
│  │         IssueOverlayLayer              │   │
│  │  (badges + borders + tooltips)         │   │
│  └───────────────────────────────────────┘   │
│  ┌───────────────────────────────────────┐   │
│  │         AuditPanel (bottom sheet)      │   │
│  └───────────────────────────────────────┘   │
│  ┌──────┐                                    │
│  │  FAB │ (floating audit button)            │
│  └──────┘                                    │
└─────────────────────────────────────────────┘
         │
         ▼ (on scroll / route change / timer)
┌─────────────────────────────────────────────┐
│               A11yEngine                     │
│  ┌────────────┐  ┌────────────────────┐     │
│  │Semantics   │  │Render tree rules   │     │
│  │tree rules  │  │(ContrastRule)      │     │
│  │(TouchTarget│  └────────────────────┘     │
│  │ Missing-   │                              │
│  │ Semantics) │                              │
│  └────────────┘                              │
└─────────────────────────────────────────────┘
```

The engine runs two passes:
1. **Semantics tree walk** — checks every `SemanticsNode` for touch target size and missing labels
2. **Render tree walk** — inspects `RenderParagraph` nodes for colour contrast

---

## Debug vs Release Mode

| Aspect | Debug | Release |
|--------|-------|---------|
| Overlay rendering | Full visual overlays | Child returned as-is |
| Engine traversal | Semantics + render tree scan | No traversal |
| Performance cost | Some (debounced, off-main-thread-safe) | **Zero** |
| Floating button | Visible (configurable) | Hidden |
| Code size | All audit code included | Tree-shaken by compiler |

The `kDebugMode` guard at the top of `build()` ensures every audit widget is compiled away in release builds — there is literally no way for audit code to run on a user's device.

---

## Example

Run the included example app to see all three rules fire:

```bash
cd example
flutter run
```

The example demonstrates:
- A 28×28 icon button (too small — A11Y-001)
- An IconButton with no tooltip (no label — A11Y-002)
- Grey text on white (~2.3:1 — A11Y-003)
- An image with no semanticLabel (no alt text — A11Y-002)
- Correct implementations that produce zero issues

---

## Limitations

- **Contrast detection** inspects `RenderParagraph` and resolves background colour from `RenderDecoratedBox` / `ColoredBox` ancestors. It may miss backgrounds set via custom `Container` builders or `Theme`-only colours. Consider it a helpful assistant, not a substitute for a full contrast analyser.
- **Dynamic `Theme.of(context)` backgrounds** are not resolved at the render-object level. The rule only sees colours that are concretely applied to a render object.
- The semantics tree scan runs on the Flutter framework thread and walks every semantics node. For extremely deep trees with thousands of nodes, the debounce (600 ms) keeps things responsive.

---

## Contributing

Contributions are welcome! Please see the [contributing guidelines](CONTRIBUTING.md) and our [developer docs](DEVELOPER.md).

1. Fork the repository
2. Create a feature branch (`git checkout -b feat/my-feature`)
3. Commit your changes (`git commit -m 'Add feature'`)
4. Push to the branch (`git push origin feat/my-feature`)
5. Open a Pull Request

---

## License

```
MIT License

Copyright (c) 2026 Fares Mohamed

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
