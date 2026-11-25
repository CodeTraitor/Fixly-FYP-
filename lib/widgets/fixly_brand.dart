import 'package:flutter/material.dart';
import '../core/palette.dart';

class FixlyBrand extends StatelessWidget {
  const FixlyBrand({super.key, this.light = false, this.large = false});
  final bool light;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: large ? 64 : 42, height: large ? 64 : 42,
        decoration: BoxDecoration(
          color: light ? Colors.white : FixlyColors.blue,
          borderRadius: BorderRadius.circular(large ? 22 : 14),
        ),
        child: Icon(Icons.location_on_rounded,
          size: large ? 34 : 24,
          color: light ? FixlyColors.blue : Colors.white),
      ),
      const SizedBox(width: 11),
      RichText(text: TextSpan(
        style: TextStyle(fontSize: large ? 44 : 28, fontWeight: FontWeight.w900,
          letterSpacing: -2, color: light ? Colors.white : FixlyColors.ink),
        children: [
          const TextSpan(text: 'Fix'),
          TextSpan(text: 'ly', style: TextStyle(color: light ? const Color(0xFFAFC7FF) : FixlyColors.blue)),
        ],
      )),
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
