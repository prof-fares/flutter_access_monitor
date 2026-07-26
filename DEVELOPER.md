# Developer Documentation — flutter_access_monitor

Internal architecture, conventions, and extension guide for contributors.

---

## Table of Contents

1. [Project Structure](#1-project-structure)
2. [Architecture Overview](#2-architecture-overview)
3. [Core Classes](#3-core-classes)
4. [Rule System](#4-rule-system)
5. [Engine Mechanics](#5-engine-mechanics)
6. [UI Overlay Layer](#6-ui-overlay-layer)
7. [Adding a New Rule](#7-adding-a-new-rule)
8. [Debug Utilities](#8-debug-utilities)
9. [Performance Considerations](#9-performance-considerations)
10. [Testing](#10-testing)
11. [Conventions](#11-conventions)

---

## 1. Project Structure

```
lib/
├── flutter_access_monitor.dart       # Public API barrel file
├── src/
│   ├── config/
│   │   ├── a11y_config.dart          # A11yConfig — user-facing settings
│   │   ├── navigator_observer.dart   # A11yNavigatorObserver
│   │   └── wcag_level.dart           # WcagLevel enum
│   ├── core/
│   │   ├── a11y_issue.dart           # A11yIssue model
│   │   ├── engine.dart               # A11yEngine — scan orchestrator
│   │   ├── rule_runner.dart          # (reserved, currently empty)
│   │   └── severity.dart             # Severity enum
│   ├── rules/
│   │   ├── a11y_rule.dart            # A11yRule & RenderA11yRule base classes
│   │   ├── contrast_rule.dart        # A11Y-003
│   │   ├── duplicate_label_rule.dart  # (reserved, currently empty)
│   │   ├── missing_semantics_rule.dart # A11Y-002
│   │   └── touch_target_rule.dart     # A11Y-001
│   ├── ui/
│   │   ├── a11y_audit_overlay.dart   # Main overlay widget + _AuditFab
│   │   ├── audit_panel.dart          # Bottom sheet issue list
│   │   ├── issue_overlay.dart        # Badges, borders, tooltips
│   │   └── issue_painter.dart        # CustomPainter fallback
│   └── utils/
│       ├── color_utills.dart         # WCAG colour math
│       └── debug_creator_utills.dart # Widget creator-chain extraction
example/
└── main.dart                         # Demo app with intentional violations
test/
└── flutter_access_monitor_test.dart  # Unit + widget tests
```

---

## 2. Architecture Overview

The system has three layers:

```
┌──────────────────────────────────────────────┐
│              UI Layer (overlays)              │
│  A11yAuditOverlay → IssueOverlayLayer        │
│                   → AuditPanel                │
│                   → _AuditFab                 │
└──────────────────────┬───────────────────────┘
                       │ triggers
                       ▼
┌──────────────────────────────────────────────┐
│             Engine Layer                      │
│  A11yEngine.analyze(renderRoot)              │
│    ├── Semantics tree walk (A11yRule list)    │
│    └── Render tree walk   (RenderA11yRule)  │
└──────────────────────────────────────────────┘
                       │ produces
                       ▼
┌──────────────────────────────────────────────┐
│             Model Layer                       │
│  List<A11yIssue>                              │
│    ├── Severity (critical / warning / info)   │
│    ├── globalRect (screen-space bounding box) │
│    ├── wcagCriterion, creatorChain, widgetType│
│    └── fixHint (actionable suggestion)        │
└──────────────────────────────────────────────┘
```

**Key design decisions:**

- **Two rule types** — semantics rules (`A11yRule`) inspect `SemanticsNode` tree; render rules (`RenderA11yRule`) walk `RenderObject` tree. This separation avoids coupling render-object logic into every rule.
- **Single render-tree walk** — `_buildSemanticsMap()` walks the render tree once to build a `Map<semanticsId → RenderObject>`, then threads it through the semantics traversal so each rule can access its owning render object without additional walks.
- **Debounced scheduling** — scans are triggered by scroll, rotation, navigation, and post-build callbacks, but collapsed via a `Timer` delay (600 ms normal, 700 ms after navigation, 120 ms on scroll).
- **kDebugMode everywhere** — every path that touches audit code is guarded by `kDebugMode` so the compiler tree-shakes all audit logic in release builds.

---

## 3. Core Classes

### A11yIssue (`src/core/a11y_issue.dart`)

Immutable value object representing a single detected problem.

| Field | Type | Description |
|-------|------|-------------|
| `ruleId` | `String` | e.g. `"A11Y-001"` |
| `title` | `String` | Short human-readable name |
| `description` | `String` | Detailed violation description |
| `fixHint` | `String` | Actionable suggestion (may include code) |
| `severity` | `Severity` | critical / warning / info |
| `globalRect` | `Rect` | Screen-space bounding box in logical px |
| `wcagCriterion` | `String?` | e.g. `"1.4.3"`, `"2.5.5"` |
| `creatorChain` | `String?` | Widget ancestor chain, debug-only |
| `widgetType` | `String?` | Immediate widget type, e.g. `"IconButton"` |

**Equality** is based on `ruleId + globalRect` — the same rule at the same position is considered the same issue. This prevents unnecessary `setState`/repaint cycles.

### Severity (`src/core/severity.dart`)

```
critical (index 0) > warning (index 1) > info (index 2)
```

Filtering: `issue.severity.index <= config.minimumSeverity.index`

### WcagLevel (`src/config/wcag_level.dart`)

| Level | Normal text | Large text |
|-------|-------------|------------|
| `aa` | ≥ 4.5:1 | ≥ 3.0:1 |
| `aaa` | ≥ 7.0:1 | ≥ 4.5:1 |

### A11yConfig (`src/config/a11y_config.dart`)

Immutable configuration object. Defaults are chosen for WCAG AA compliance.

### A11yNavigatorObserver (`src/config/navigator_observer.dart`)

Mixes `ChangeNotifier` into `NavigatorObserver`. On every route event (push, pop, replace, remove), it defers notification via `addPostFrameCallback` to avoid calling `setState` during the Navigator's own build phase.

---

## 4. Rule System

### A11yRule (semantics tree)

```dart
abstract class A11yRule {
  String get id;
  String get name;
  List<A11yIssue> check(
    SemanticsNode node,
    Rect globalRect,
    A11yConfig config,
    RenderObject? renderObject,
  );
}
```

Rules receive a single semantics node and its screen-space rect. They return issues for that node or an empty list.

The `renderObject` parameter is the `RenderObject` that owns this semantics node (debug-only, may be null). Use it exclusively for `extractCreatorInfo()` — never for layout decisions.

### RenderA11yRule (render tree)

```dart
abstract class RenderA11yRule {
  String get id;
  String get name;
  List<A11yIssue> checkRenderTree(RenderObject root, A11yConfig config);
}
```

Rules receive the entire render tree root and walk it themselves. Currently only `ContrastRule` uses this.

### Built-in rules

| Class | ID | Type | What it checks |
|-------|----|------|----------------|
| `TouchTargetRule` | A11Y-001 | `A11yRule` | Interactive semantics node smaller than config.minimumTouchTargetSize |
| `MissingSemanticsRule` | A11Y-002 | `A11yRule` | Interactive or image node with no label/tooltip/hint |
| `ContrastRule` | A11Y-003 | `RenderA11yRule` | RenderParagraph text contrast against resolved background |

---

## 5. Engine Mechanics

`A11yEngine.analyze({renderRoot, excludeRect})` runs two passes:

### Pass 1: Semantics tree

```
_getSemanticsOwner().rootSemanticsNode
  └─ _walkSemantics(node, transform, issues, excludeRect, semanticsMap)
       ├─ transform rect to screen-space
       ├─ check excludeRect overlap
       ├─ look up renderObject from semanticsMap[node.id]
       ├─ run every A11yRule.check(node, rect, config, renderObject)
       └─ recurse into children
```

The `semanticsMap` is built once per `analyze()` call via `_buildSemanticsMap(renderRoot)`. This maps each `SemanticsNode.id` → owning `RenderObject` by walking the render tree and checking `node.debugSemantics`. This is a `kDebugMode`-only operation.

### Pass 2: Render tree

```
for each RenderA11yRule:
  rule.checkRenderTree(renderRoot, config)
```

Currently only `ContrastRule` uses this. It walks the render tree tracking inherited background colours and inspecting `RenderParagraph` nodes.

### Deduplication

After both passes, issues are deduplicated by `ruleId + rounded position` and filtered by `minimumSeverity`.

---

## 6. UI Overlay Layer

### A11yAuditOverlay (`src/ui/a11y_audit_overlay.dart`)

`StatefulWidget` that wraps the entire app in a `Stack`:

1. **App content** (`KeyedSubtree` with `GlobalKey` for render-root access)
2. **IssueOverlayLayer** — coloured borders + tappable badges + tooltip cards
3. **_AuditFab** — floating button with issue count, colour-coded by worst severity
4. **AuditPanel** — sliding bottom sheet with expandable issue list

**Scheduling chain:**

```
build() ──► addPostFrameCallback ──► _schedule() ──► Timer(delay) ──► _runChecks()
                                                                         │
ScrollNotification ──► _schedule(120ms) ─────────────────────────────────┘
didChangeMetrics ───► _schedule(600ms)
_onRouteChanged ────► clear issues + _schedule(700ms)
```

The `_issuesChanged()` method compares old and new issue lists using `A11yIssue.==` to avoid unnecessary repaints.

### IssueOverlayLayer (`src/ui/issue_overlay.dart`)

For each issue:
- **`_BorderPainter`** draws a rounded-rect border (dashed at rest, solid when selected) using `CustomPaint`
- A **circular badge** sits at the top-right corner of the issue rect — tapping it opens a tooltip card
- The **tooltip card** (`_TooltipCard`) shows severity, title, description, fix hint, and WCAG criterion in a dark-themed popup
- Tooltip positioning is computed to avoid overflowing the screen edges

### AuditPanel (`src/ui/audit_panel.dart`)

- Header with issue counts per severity (coloured chips)
- Scrollable `ListView` of `_IssueRow` widgets
- Each row expands on tap to show description, fix hint in a monospace block, and the widget creator chain

### IssuePainter (`src/ui/issue_painter.dart`)

A `CustomPainter` fallback (less interactive than `IssueOverlayLayer`). Renders coloured borders and severity dots. Used as an alternative overlay strategy.

---

## 7. Adding a New Rule

### Semantics rule (most common)

1. Create a file in `lib/src/rules/` extending `A11yRule`:

```dart
class MyNewRule extends A11yRule {
  const MyNewRule();

  @override
  String get id => 'A11Y-004';

  @override
  String get name => 'Description of the rule';

  @override
  List<A11yIssue> check(
    SemanticsNode node,
    Rect globalRect,
    A11yConfig config,
    RenderObject? renderObject,
  ) {
    // Check node flags, data, label, etc.
    // Return issues or empty list.
  }
}
```

2. Register it in `A11yEngine` (`lib/src/core/engine.dart`):

```dart
_semanticsRules = [
  if (config.checkTouchTargets) const TouchTargetRule(),
  if (config.checkSemanticsLabels) const MissingSemanticsRule(),
  if (config.checkMyNewRule) const MyNewRule(),   // ← add here
];
```

3. Add a toggle in `A11yConfig`:

```dart
final bool checkMyNewRule;
```

### Render rule (for render-object inspection)

1. Extend `RenderA11yRule`:

```dart
class MyRenderRule extends RenderA11yRule {
  const MyRenderRule();

  @override
  String get id => 'A11Y-005';

  @override
  String get name => 'Description';

  @override
  List<A11yIssue> checkRenderTree(RenderObject root, A11yConfig config) {
    // Walk render tree and return issues
  }
}
```

2. Register in `_renderRules` list in `A11yEngine`.

### Issue creation pattern

```dart
final info = renderObject != null
    ? extractCreatorInfo(renderObject)
    : const DebugCreatorInfo();

return [
  A11yIssue(
    ruleId: id,
    title: '...',
    description: '...',
    fixHint: '...',
    severity: Severity.critical,
    globalRect: globalRect,
    wcagCriterion: 'X.X.X',
    creatorChain: info.chain,
    widgetType: info.widgetType,
  ),
];
```

---

## 8. Debug Utilities

### extractCreatorInfo (`src/utils/debug_creator_utills.dart`)

Accesses `RenderObject.debugCreator` (a Flutter-internal `DebugCreator`) to extract the widget element chain. This is the same mechanism Flutter uses for its "The relevant error-causing widget was: ..." error messages.

```dart
final info = extractCreatorInfo(renderObject);
info.chain       // e.g. "IconButton ← Row ← AppBar ← MyHomeScreen ← ..."
info.widgetType  // e.g. "IconButton"
```

Returns empty `DebugCreatorInfo` in release mode (fields are null).

### ColorUtils (`src/utils/color_utills.dart`)

WCAG 2.1 colour contrast utilities:

- `relativeLuminance(Color)` — WCAG-specified luminance formula
- `contrastRatio(fg, bg)` — (L1 + 0.05) / (L2 + 0.05), blends semi-transparent fg over bg
- `suggestForeground(fg, bg, targetRatio)` — darkens then lightens `fg` to find a colour that passes
- `toHex(Color)` — e.g. `#1A2B3C`

---

## 9. Performance Considerations

| Mechanism | Why |
|-----------|-----|
| **kDebugMode guards** | Release builds compile out all audit code — zero instructions emitted |
| **Single render-tree walk** | `_buildSemanticsMap()` runs once per scan, not per rule |
| **Debounced scheduling** | Multiple triggers (scroll, build) collapse into one scan |
| **Issue equality** | `A11yIssue.==` prevents redundant `setState` when nothing changed |
| **Engine reuse** | Engine instance is created once in `initState` and reused, not re-allocated per scan |
| **Deduplication** | Same rule at the same position produces one issue, not duplicates from overlapping semantics nodes |
| **silent catch blocks** | All rule checks are wrapped in try/catch — a failing rule never crashes the app |
| **addPostFrameCallback** | Route change notifications are deferred to avoid `setState` during build |

### Known performance characteristics

- Semantics tree walk visits every node — O(n) in node count. For apps with thousands of semantics nodes the 600 ms debounce keeps things responsive.
- Contrast rule walks every render object — O(n) in render object count. Only fires when `checkContrast` is enabled.
- The `_buildSemanticsMap` walk is redundant with the render-tree walk in `ContrastRule`. A future optimisation could merge these into a single pass.

---

## 10. Testing

### Running tests

```bash
flutter test
```

### Test coverage

| Area | File | Type |
|------|------|------|
| ColorUtils | `test/...test.dart` | Unit tests (contrast ratios, hex conversion, blending, suggestForeground) |
| A11yAuditOverlay | `test/...test.dart` | Widget tests (renders child, FAB appears in debug) |
| A11yConfig | `test/...test.dart` | Unit test (default values) |

### Writing tests

- Use `flutter_test` (not `test` alone) since the package depends on Flutter's rendering.
- Widget tests for `A11yAuditOverlay` require pumping with `pumpWidget` and waiting for the debounce to fire.
- Colour math tests are pure unit tests (no `WidgetsBinding` needed).
- For rule tests, construct `SemanticsNode` objects or use `tester.pumpWidget` with known-violating widgets.

### Testing philosophy

- Core colour math is unit-tested exhaustively (boundary conditions, edge cases).
- Widget rendering is tested at the integration level (does the overlay appear, does the child render).
- Individual rule logic is tested implicitly through the example app — run it and verify the expected issues appear.

---

## 11. Conventions

### Code style

- **No comments** in source code unless the logic is genuinely non-obvious. Let the code speak.
- **Immutable** data classes (all fields final, `@immutable` annotation).
- **Const constructors** wherever possible.
- `Severity` ordering: `critical(0) > warning(1) > info(2)`. Filter: `index <= min.index`.
- Rule IDs follow the pattern `A11Y-NNN`.
- `kDebugMode` guards at the top of every entry point (build, checks, event handlers).

### File naming

- Dart files: `snake_case.dart`
- Class names: `PascalCase`
- Private members: `_camelCase`

### Git conventions

- Feature branches: `feat/description`
- Fix branches: `fix/description`
- Commit messages: imperative mood, no period, 72-char subject line

### Rule registration checklist

1. Create rule class file
2. Add toggle field to `A11yConfig`
3. Instantiate rule in `A11yEngine` constructor behind the toggle
4. Add public API export to `lib/flutter_access_monitor.dart` if the rule type needs to be publicly accessible
5. Write tests
6. Update `example/main.dart` to demonstrate the rule
7. Update `CHANGELOG.md`

---

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for version history.

---

## License

MIT — see [LICENSE](LICENSE).
