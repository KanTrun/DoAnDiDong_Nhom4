import 'package:flutter/material.dart';


class StatusChip extends StatelessWidget {
  final String label; // silence/normal/noisy
  const StatusChip({super.key, required this.label});


  @override
  Widget build(BuildContext context) {
    Color bg; Color fg;
    switch (label) {
      case 'silence': bg = Colors.green.shade50; fg = Colors.green.shade700; break;
      case 'normal': bg = Colors.blue.shade50; fg = Colors.blue.shade700; break;
      case 'noisy': bg = Colors.red.shade50; fg = Colors.red.shade700; break;
      default: bg = Colors.grey.shade100; fg = Colors.grey.shade700; break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(label=='noisy' ? Icons.warning_amber_rounded : Icons.podcasts, color: fg, size: 18),
          const SizedBox(width: 8),
          Text(label.toUpperCase(), style: TextStyle(color: fg, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}