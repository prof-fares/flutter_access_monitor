import 'package:flutter/material.dart';
import '../core/a11y_issue.dart';
import '../core/severity.dart';

/// Bottom sheet that lists all detected [A11yIssue]s with expandable details.
class AuditPanel extends StatelessWidget {
  const AuditPanel({
    super.key,
    required this.issues,
    required this.onIssueSelected,
    required this.onClose,
    this.selectedIssue,
  });

  final List<A11yIssue> issues;
  final A11yIssue? selectedIssue;
  final ValueChanged<A11yIssue?> onIssueSelected;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final int nCritical = issues
        .where((i) => i.severity == Severity.critical)
        .length;
    final int nWarning = issues
        .where((i) => i.severity == Severity.warning)
        .length;

    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
            width: 0.5,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.outlineVariant.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            // Header row
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.accessibility_new,
                    size: 16,
                    color: Color(0xFF534AB7),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Accessibility audit',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (nCritical > 0)
                    _Chip('$nCritical critical', const Color(0xFFE24B4A)),
                  if (nWarning > 0) ...[
                    const SizedBox(width: 4),
                    _Chip('$nWarning warning', const Color(0xFFEF9F27)),
                  ],
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, size: 16),
                    onPressed: onClose,
                    // tooltip: 'Close audit panel',
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
            const Divider(height: 0.5, thickness: 0.5),
            // Issue list
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: issues.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            color: Color(0xFF1D9E75),
                            size: 16,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'No accessibility issues detected',
                            style: TextStyle(
                              color: Color(0xFF1D9E75),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const ClampingScrollPhysics(),
                      itemCount: issues.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 0.5,
                        thickness: 0.5,
                        indent: 16,
                      ),
                      itemBuilder: (context, i) => _IssueRow(
                        issue: issues[i],
                        isSelected: issues[i] == selectedIssue,
                        onTap: () => onIssueSelected(
                          issues[i] == selectedIssue ? null : issues[i],
                        ),
                      ),
                    ),
            ),
            // Safe-area padding
            SizedBox(height: MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
    );
  }
}

// ── Internal widgets ─────────────────────────────────────────────────────────

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _IssueRow extends StatelessWidget {
  const _IssueRow({
    required this.issue,
    required this.isSelected,
    required this.onTap,
  });

  final A11yIssue issue;
  final bool isSelected;
  final VoidCallback onTap;

  static Color _color(Severity s) {
    switch (s) {
      case Severity.critical:
        return const Color(0xFFE24B4A);
      case Severity.warning:
        return const Color(0xFFEF9F27);
      case Severity.info:
        return const Color(0xFF378ADD);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color c = _color(issue.severity);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      color: isSelected ? c.withOpacity(0.07) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title row
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.only(right: 8, top: 1),
                    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                  ),
                  Expanded(
                    child: Text(
                      issue.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    issue.ruleId,
                    style: TextStyle(
                      fontSize: 10,
                      fontFamily: 'monospace',
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.35),
                    ),
                  ),
                  if (issue.wcagCriterion != null) ...[
                    const SizedBox(width: 4),
                    Text(
                      'WCAG ${issue.wcagCriterion}',
                      style: TextStyle(
                        fontSize: 10,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.35),
                      ),
                    ),
                  ],
                ],
              ),
              // Expanded details
              if (isSelected) ...[
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(left: 15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        issue.description,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withOpacity(0.65),
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          issue.fixHint,
                          style: const TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // In _IssueRow expanded section (audit_panel.dart)
                if (issue.creatorChain != null) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 15),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceVariant,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Widget: ${issue.widgetType ?? "unknown"}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            issue.creatorChain!,
                            style: const TextStyle(
                              fontSize: 10,
                              fontFamily: 'monospace',
                              height: 1.5,
                              color: Color(0xFF8E8E93),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
