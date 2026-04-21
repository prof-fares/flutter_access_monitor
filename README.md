<!--
This README describes the package. If you publish this package to pub.dev,
this README's contents appear on the landing page for your package.

For information about how to write a good package README, see the guide for
[writing package pages](https://dart.dev/tools/pub/writing-package-pages).

For general information about developing packages, see the Dart guide for
[creating packages](https://dart.dev/guides/libraries/create-packages)
and the Flutter guide for
[developing packages and plugins](https://flutter.dev/to/develop-packages).
-->

# Flutter Access Monitor

**Flutter Access Monitor** is a lightweight, production-safe accessibility (a11y) auditing package for Flutter applications. It provides real-time feedback on common accessibility issues directly within your app, helping you build more inclusive user experiences without runtime overhead.

## Features

- **Real-time A11y Auditing**: Detects issues like insufficient color contrast, missing semantic labels, and small touch targets.
- **Production-Safe**: All auditing logic is conditional and disabled in release builds by default, ensuring no performance impact on end-users.
- **Customizable Configuration**: Configure WCAG levels (AA/AAA), minimum touch target sizes, and which checks to run.
- **Visual Feedback**: A floating action button (in debug mode) shows the number of issues and allows quick access to the audit panel.
- **Smart Suggestions**: Provides actionable hints and suggests appropriate foreground colors to meet contrast requirements.

## Getting Started

### Installation

Add the package to your `pubspec.yaml`:

```yaml
dependencies:
  flutter_access_monitor: ^0.0.1
```

Then run:

```bash
flutter pub get
```

### Usage

Wrap your root widget (e.g., `MaterialApp` or `CupertinoApp`) with `A11yAuditOverlay`.

#### Basic Usage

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
      title: 'A11y Demo',
      home: Scaffold(
        appBar: AppBar(title: const Text('Accessibility Demo')),
        body: const Center(
          child: Text(
            'Hello, World!',
            style: TextStyle(fontSize: 24, color: Colors.grey), // Low contrast
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {},
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}
```

#### Custom Configuration

You can customize the auditing behavior using `A11yConfig`.

```dart
A11yAuditOverlay(
  config: A11yConfig(
    wcagLevel: WcagLevel.aaa, // Stricter AAA compliance
    minimumTouchTargetSize: 48.0, // Larger touch targets
    checkSemanticsLabels: false, // Disable semantic checks
    showFloatingButton: true, // Always show button (even in release)
  ),
  child: const MyApp(),
)
```

## Additional Information

### How It Works

The package uses Flutter's `RenderObject` tree to traverse widgets and inspect their properties. It checks for:
- **Color Contrast**: Uses WCAG 2.1 guidelines to calculate contrast ratios between foreground and background colors.
- **Touch Targets**: Verifies that interactive elements meet minimum size requirements (default 44x44 logical pixels).
- **Semantic Labels**: Checks for the presence of `Semantics` widgets with `label` properties for better screen reader support.

### Debug Mode vs. Release Mode

- **Debug Mode**: The audit overlay is fully active. You will see the floating action button and can open the audit panel to view issues.
- **Release Mode**: The overlay is effectively a no-op. It adds no overhead to your application's performance.

### License

This package is licensed under the MIT License.

Copyright 2026 Fares Mohamed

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

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.
