/// WCAG 2.1 conformance level used for contrast ratio thresholds.
enum WcagLevel {
  /// Level AA — required for most commercial and government projects.
  ///
  /// - Normal text: contrast ≥ 4.5:1
  /// - Large text (≥ 18 pt, or bold ≥ 14 pt): contrast ≥ 3:1
  aa,

  /// Level AAA — stricter, mandated by some government procurement rules.
  ///
  /// - Normal text: contrast ≥ 7:1
  /// - Large text: contrast ≥ 4.5:1
  aaa,
}
