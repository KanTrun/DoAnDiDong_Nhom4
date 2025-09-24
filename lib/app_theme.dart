import 'package:flutter/material.dart';

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true, // nếu bạn dùng Flutter 3.7+
    colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueAccent),
    textTheme: const TextTheme(
      bodyMedium: TextStyle(fontSize: 14.0),
      titleLarge: TextStyle(fontSize: 20.0, fontWeight: FontWeight.bold),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.blueAccent,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
  );
}

class Sparkline extends StatelessWidget {
  final List<double> values;
  const Sparkline({super.key, required this.values});

  @override
  Widget build(BuildContext context) {
    final v = values.isEmpty ? [0.0] : values;
    final min = v.reduce((a, b) => a < b ? a : b);
    final max = v.reduce((a, b) => a > b ? a : b);
    // ép kiểu về double
    final range = (max - min) == 0 ? 1.0 : (max - min);

    return SizedBox(
      height: 48,
      child: CustomPaint(
        painter: _SparkPainter(v, min, range),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  final List<double> vals;
  final double min;
  final double range;
  _SparkPainter(this.vals, this.min, this.range);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..color = Colors.blueGrey;

    final path = Path();
    for (int i = 0; i < vals.length; i++) {
      final denom =
      (vals.length - 1 == 0 ? 1.0 : (vals.length - 1).toDouble());
      final x = (i.toDouble() * (size.width / denom)).toDouble();
      final y =
      (size.height - (((vals[i] - min) / range) * size.height)).toDouble();

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
