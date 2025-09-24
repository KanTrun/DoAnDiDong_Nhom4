import 'package:flutter/material.dart';


class GaugeCard extends StatelessWidget {
  final double value; // current dB
  final double min;
  final double max;
  const GaugeCard({super.key, required this.value, this.min=-50, this.max=100});


  @override
  Widget build(BuildContext context) {
    final pct = ((value - min) / (max - min)).clamp(0.0, 1.0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Realtime loudness', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Stack(
              children: [
                Container(
                  height: 18,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: pct,
                  child: Container(
                    height: 18,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors:[
                        Colors.green.shade400,
                        Colors.yellow.shade600,
                        Colors.red.shade600,
                      ]),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${min.toStringAsFixed(0)} dB'),
                Text('${value.toStringAsFixed(1)} dB', style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('${max.toStringAsFixed(0)} dB'),
              ],
            )
          ],
        ),
      ),
    );
  }
}