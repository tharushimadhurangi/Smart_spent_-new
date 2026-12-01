import 'package:flutter/material.dart';

class CustomSLogoPainter extends CustomPainter {
  CustomSLogoPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final path = Path()
      ..moveTo(140, 10)
      ..cubicTo(105, -2, 42, -4, 15, 25)
      ..cubicTo(-2, 43, 0, 72, 19, 87)
      ..cubicTo(33, 98, 57, 100, 87, 102)
      ..cubicTo(112, 104, 122, 109, 122, 120)
      ..cubicTo(122, 133, 109, 139, 88, 139)
      ..cubicTo(57, 139, 31, 132, 12, 119)
      ..lineTo(4, 151)
      ..cubicTo(27, 169, 60, 174, 96, 170)
      ..cubicTo(137, 166, 158, 146, 158, 119)
      ..cubicTo(158, 93, 137, 80, 101, 76)
      ..cubicTo(70, 73, 46, 71, 43, 59)
      ..cubicTo(40, 47, 53, 39, 75, 39)
      ..cubicTo(102, 39, 124, 45, 137, 55)
      ..lineTo(140, 10)
      ..close();

    canvas
      ..save()
      ..scale(size.width / 165, size.height / 180)
      ..drawPath(path, paint)
      ..restore();
  }

  @override
  bool shouldRepaint(covariant CustomSLogoPainter oldDelegate) =>
      oldDelegate.color != color;
}
