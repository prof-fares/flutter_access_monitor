/// The severity level of an accessibility issue.
///
/// Ordered from most severe (index 0) to least severe (index 2), so that
/// filtering by a minimum severity works as: issue.severity.index <= min.index.
enum Severity {
  /// Must be fixed — directly violates a WCAG success criterion.
  critical,

  /// Should be fixed — degrades the experience for assistive technology users.
  warning,

  /// Best-practice recommendation — not a hard violation.
  info,
}
