import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// App-owned avatars work offline and never request photo-library access.
Future<File?> chooseAvatar(BuildContext context) async {
  final index = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xfff8f9fb),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose Avatar',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            Flexible(
              child: GridView.builder(
                shrinkWrap: true,
                itemCount: 15,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemBuilder: (context, index) => Semantics(
                  label: 'Avatar ${index + 1}',
                  button: true,
                  child: InkWell(
                    onTap: () => Navigator.pop(context, index),
                    customBorder: const CircleBorder(),
                    child: CustomPaint(painter: AvatarPainter(index)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (index == null) return null;
  final recorder = ui.PictureRecorder();
  AvatarPainter(index).paint(Canvas(recorder), const Size(256, 256));
  final picture = recorder.endRecording();
  final image = await picture.toImage(256, 256);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  if (bytes == null) throw StateError('Unable to create avatar');
  final file = File(
    '${Directory.systemTemp.path}/avatar_${DateTime.now().microsecondsSinceEpoch}.png',
  );
  return file.writeAsBytes(bytes.buffer.asUint8List());
}

class AvatarPainter extends CustomPainter {
  final int index;
  const AvatarPainter(this.index);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    canvas.clipPath(Path()..addOval(const Rect.fromLTWH(0, 0, 100, 100)));
    final paint = Paint()..isAntiAlias = true;
    final background = [
      Colors.lightBlue,
      Colors.teal,
      Colors.orange,
      Colors.blue,
      Colors.lightBlue,
    ][index % 5];
    paint.shader = ui.Gradient.linear(
      const Offset(0, 0),
      const Offset(100, 100),
      [background.shade200, background.shade600],
    );
    canvas.drawCircle(const Offset(50, 50), 50, paint);
    paint.shader = null;
    final skin = [
      const Color(0xff8d5036),
      const Color(0xffd7986e),
      const Color(0xfff2be99),
      const Color(0xff603d30),
      const Color(0xffbf7951),
    ][index % 5];
    final hair = [
      const Color(0xff241b20),
      const Color(0xff633528),
      const Color(0xffb65429),
    ][index % 3];
    paint.color = hair;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(22, 15, 56, index.isEven ? 68 : 52),
        const Radius.circular(27),
      ),
      paint,
    );
    paint.color = [
      Colors.blue.shade800,
      Colors.blue.shade600,
      Colors.teal.shade800,
    ][index % 3];
    canvas.drawOval(const Rect.fromLTWH(13, 76, 74, 65), paint);
    paint.color = skin;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(42, 65, 16, 20),
        const Radius.circular(6),
      ),
      paint,
    );
    canvas.drawOval(const Rect.fromLTWH(28, 24, 44, 52), paint);
    paint.color = hair;
    canvas.drawOval(Rect.fromLTWH(24, 16, 48, index % 3 == 0 ? 25 : 17), paint);
    if (index % 3 == 0) {
      for (var i = 0; i < 5; i++) {
        canvas.drawCircle(
          Offset(28 + i * 11, 24 + (i.isEven ? 0 : -4)),
          10,
          paint,
        );
      }
    }
    paint.color = const Color(0xff281d21);
    canvas.drawOval(const Rect.fromLTWH(37, 46, 5, 7), paint);
    canvas.drawOval(const Rect.fromLTWH(58, 46, 5, 7), paint);
    paint
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(const Rect.fromLTWH(42, 56, 16, 10), 0.2, 2.7, false, paint);
    if (index % 4 == 0) {
      paint
        ..color = hair
        ..strokeWidth = 1.5;
      canvas.drawCircle(const Offset(39, 49), 9, paint);
      canvas.drawCircle(const Offset(61, 49), 9, paint);
      canvas.drawLine(const Offset(48, 49), const Offset(52, 49), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(AvatarPainter oldDelegate) => oldDelegate.index != index;
}
