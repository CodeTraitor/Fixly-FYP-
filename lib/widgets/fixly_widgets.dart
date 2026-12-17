import 'package:flutter/material.dart';

import '../models/repair_task.dart';
import '../models/report.dart';
import '../core/theme.dart';

/// Lime rounded-square logo with a road glyph, matching the wireframes.
class FixlyLogo extends StatelessWidget {
  const FixlyLogo({super.key, this.size = 44, this.showWordmark = true});

  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: FixlyColors.lime,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(Icons.add_road, size: size * 0.62, color: FixlyColors.dark),
    );
    if (!showWordmark) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 12),
        Text(
          'Fixly',
          style: TextStyle(
            fontSize: size * 0.72,
            fontWeight: FontWeight.w800,
            color: FixlyColors.ink,
          ),
        ),
      ],
    );
  }
}

/// Full-width lime button with dark text, the primary action everywhere.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Shows a spinner in place of [icon] while an action is in flight.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: FixlyColors.dark,
                ),
              )
            : icon == null
            ? const SizedBox.shrink()
            : Icon(icon, size: 22),
        label: Text(
          label,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: FixlyColors.lime,
          foregroundColor: FixlyColors.dark,
          disabledBackgroundColor: FixlyColors.mint,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Shows a spinner before the label while an action is in flight.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: FixlyColors.green,
          side: const BorderSide(color: FixlyColors.green, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: loading
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: FixlyColors.green,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}

/// Small rounded status chip. Colors follow the wireframe states.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.tone});

  final String label;
  final PillTone tone;

  factory StatusPill.forReport(ReportStatus status) {
    return StatusPill(label: status.label, tone: pillToneForStatus(status));
  }

  factory StatusPill.forTask(TaskStatus status) {
    switch (status) {
      case TaskStatus.assigned:
      case TaskStatus.verified:
        return StatusPill(label: status.label, tone: PillTone.green);
      case TaskStatus.inProgress:
      case TaskStatus.awaitingVerification:
        return StatusPill(label: status.label, tone: PillTone.amber);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      PillTone.green => (FixlyColors.mint, FixlyColors.green),
      PillTone.amber => (FixlyColors.amber, FixlyColors.rust),
      PillTone.blocked => (FixlyColors.blockedBg, FixlyColors.rust),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }
}

enum PillTone { green, amber, blocked }

/// Status -> pill tone mapping. Pure and unit tested: settled/good
/// states are green, waiting/working states amber, and states that
/// need attention (reopened, sync blocked) use the blocked tone.
PillTone pillToneForStatus(ReportStatus status) {
  switch (status) {
    case ReportStatus.assigned:
    case ReportStatus.verified:
      return PillTone.green;
    case ReportStatus.queued:
    case ReportStatus.submitted:
    case ReportStatus.inProgress:
    case ReportStatus.awaitingVerification:
    case ReportStatus.inReview:
      return PillTone.amber;
    case ReportStatus.reopened:
    case ReportStatus.syncBlocked:
      return PillTone.blocked;
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineLarge),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle!,
            style: const TextStyle(fontSize: 16, color: FixlyColors.sub),
          ),
        ],
      ],
    );
  }
}

/// Placeholder road photo drawn with CustomPaint: asphalt, centre line and a
/// pothole. Replaced by real camera evidence once capture is wired.
class RoadPlaceholder extends StatelessWidget {
  const RoadPlaceholder({
    super.key,
    this.height = 180,
    this.showPothole = true,
    this.borderRadius = 20,
  });

  final double height;
  final bool showPothole;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _RoadPainter(showPothole: showPothole)),
      ),
    );
  }
}

class _RoadPainter extends CustomPainter {
  _RoadPainter({required this.showPothole});

  final bool showPothole;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFF4A4E4C);
    canvas.drawRect(Offset.zero & size, bg);

    // Road surface in perspective.
    final road = Path()
      ..moveTo(size.width * 0.08, size.height)
      ..lineTo(size.width * 0.38, size.height * 0.32)
      ..lineTo(size.width * 0.62, size.height * 0.32)
      ..lineTo(size.width * 0.92, size.height)
      ..close();
    canvas.drawPath(road, Paint()..color = const Color(0xFF5D625F));

    // Centre line.
    final line = Paint()
      ..color = const Color(0xFFE6E1BE)
      ..strokeWidth = 4;
    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.32),
      Offset(size.width * 0.5, size.height),
      line,
    );

    if (showPothole) {
      final centre = Offset(size.width * 0.5, size.height * 0.72);
      canvas.drawOval(
        Rect.fromCenter(
          center: centre,
          width: size.width * 0.42,
          height: size.height * 0.30,
        ),
        Paint()..color = const Color(0xFF2B2724),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: centre,
          width: size.width * 0.32,
          height: size.height * 0.21,
        ),
        Paint()..color = const Color(0xFF3A342F),
      );
    }
  }

  @override
  bool shouldRepaint(_RoadPainter oldDelegate) =>
      oldDelegate.showPothole != showPothole;
}

/// Report row used on My Reports, matching the wireframe cards.
class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.report, required this.onTap});

  final Report report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: FixlyColors.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(
                width: 84,
                child: RoadPlaceholder(height: 104, borderRadius: 16),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      report.meta,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusPill.forReport(report.status),
                        Text(
                          report.severityLabel,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: report.severity == null
                                ? FixlyColors.sub
                                : FixlyColors.green,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: FixlyColors.sub),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mint information banner (sync waiting, severity note, review state).
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.title,
    required this.body,
    this.icon = Icons.cloud_outlined,
    this.warning = false,
  });

  final String title;
  final String body;
  final IconData icon;

  /// Amber warning style (offline, no detection, camera error).
  final bool warning;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: warning ? FixlyColors.amber : FixlyColors.mint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: warning ? FixlyColors.rust : FixlyColors.green),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: FixlyColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(fontSize: 14, color: FixlyColors.sub),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Segmented tab bar (All / Queued / Synced / Blocked style).
class FixlyTabs extends StatelessWidget {
  const FixlyTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final List<String> labels;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: FixlyColors.line),
      ),
      child: Row(
        children: [
          for (final label in labels)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(label),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: label == selected
                        ? FixlyColors.mint
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: label == selected
                          ? FixlyColors.green
                          : FixlyColors.sub,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Label + value row inside a white card (location, captured, department).
class DetailRow extends StatelessWidget {
  const DetailRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: FixlyColors.line),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: FixlyColors.mint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: FixlyColors.green, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: FixlyColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 13, color: FixlyColors.sub),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
