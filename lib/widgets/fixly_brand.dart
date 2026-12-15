import 'package:flutter/material.dart';
import '../core/palette.dart';

class RoadLogoIcon extends StatelessWidget {
  const RoadLogoIcon({super.key, this.size = 42, this.dark = false});
  final double size;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFD3EE48), // Lime green accent
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: CustomPaint(
        painter: _RoadIconPainter(dark: dark),
      ),
    );
  }
}

class _RoadIconPainter extends CustomPainter {
  final bool dark;
  _RoadIconPainter({this.dark = false});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = dark ? Colors.black : const Color(0xFF0D1E16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.055
      ..strokeCap = StrokeCap.round;

    final width = size.width;
    final height = size.height;

    // Center dashed lane
    final centerPath = Path();
    centerPath.moveTo(width * 0.5, height * 0.24);
    centerPath.lineTo(width * 0.5, height * 0.42);
    centerPath.moveTo(width * 0.5, height * 0.54);
    centerPath.lineTo(width * 0.5, height * 0.76);
    canvas.drawPath(centerPath, paint);

    // Left line
    final leftPath = Path();
    leftPath.moveTo(width * 0.38, height * 0.24);
    leftPath.lineTo(width * 0.24, height * 0.76);
    canvas.drawPath(leftPath, paint);

    // Right line
    final rightPath = Path();
    rightPath.moveTo(width * 0.62, height * 0.24);
    rightPath.lineTo(width * 0.76, height * 0.76);
    canvas.drawPath(rightPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class FixlyBrand extends StatelessWidget {
  const FixlyBrand({super.key, this.light = false, this.large = false});
  final bool light;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      RoadLogoIcon(size: large ? 60 : 42),
      const SizedBox(width: 12),
      Text(
        'Fixly',
        style: TextStyle(
          fontSize: large ? 38 : 28,
          fontWeight: FontWeight.w900,
          letterSpacing: -1.0,
          color: light ? Colors.white : const Color(0xFF0F241C),
        ),
      ),
    ]);
  }
}

class InfoCard extends StatelessWidget {
  const InfoCard({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(onTap: onTap, child: Padding(
      padding: const EdgeInsets.all(17),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(
          color: const Color(0xFFEEF3FF), borderRadius: BorderRadius.circular(15),
        ), child: Icon(icon, color: FixlyColors.blue, size: 28)),
        const SizedBox(height: 14),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 5),
        Text(subtitle, style: const TextStyle(color: FixlyColors.muted, fontSize: 12.5)),
      ]),
    )),
  );
}
