import 'package:flutter/material.dart';

/// Sparkline widget hiển thị biểu đồ đường nhỏ gọn
class Sparkline extends StatelessWidget {
  final List<double> values;
  const Sparkline({super.key, required this.values});

  @override
  Widget build(BuildContext context) {
    final v = values.isEmpty ? [0.0] : values;

    // Tìm min, max để chuẩn hóa giá trị
    final min = v.reduce((a, b) => a < b ? a : b);
    final max = v.reduce((a, b) => a > b ? a : b);

    // range bắt buộc là double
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
    final path = Path();

    for (int i = 0; i < vals.length; i++) {
      final denom =
      (vals.length - 1 == 0 ? 1.0 : (vals.length - 1).toDouble());
      final x = i.toDouble() * (size.width / denom);
      final y =
          size.height - (((vals[i] - min) / range) * size.height).toDouble();

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    // Gradient xanh → tím
    final gradient = LinearGradient(
      colors: [Colors.blueAccent, Colors.purpleAccent],
    );

    final paint = Paint()
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..shader = gradient.createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
