import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_lovers/src/game/presentation/luxury_dice.dart';

void main() {
  for (final value in [1, 2, 3, 4, 5, 6]) {
    for (final size in [48.0, 72.0, 96.0]) {
      testWidgets(
          'face $value at $size shares opaque material across rounded joins',
          (tester) async {
        final boundary = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: RepaintBoundary(
                key: boundary,
                child: ColoredBox(
                  color: const Color(0xFF0000FF),
                  child: SizedBox.square(
                    dimension: 160,
                    child: Center(
                      child: LuxuryDiceButton(
                        targetValue: value,
                        size: size,
                        rollId: 0,
                        canRoll: false,
                        isWaitingForRoll: false,
                        onRollRequested: _noop,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final cube = find.byKey(const Key('six_face_dice_cube'));
        final front = tester
            .widgetList<Transform>(
              find.descendant(of: cube, matching: find.byType(Transform)),
            )
            .singleWhere(
              (entry) => entry.child?.key == Key('dice_face_$value'),
            );
        // A shared edge just above the three-face junction: inside the cube,
        // beyond the circular backing and inside both rounded-corner cutouts.
        final half = size / 2;
        final corners = [
          for (final x in [-half, half])
            for (final y in [-half, half]) Offset(x, y),
        ]..sort((a, b) {
            double depth(Offset p) =>
                front.transform.storage[2] * p.dx +
                front.transform.storage[6] * p.dy;
            return depth(b).compareTo(depth(a));
          });
        final nearest = corners.first;
        final edge =
            Offset(nearest.dx, nearest.dy - nearest.dy.sign * size / 18);
        final point = tester.getRect(cube).center +
            MatrixUtils.transformPoint(front.transform, edge);
        final origin = tester.getTopLeft(find.byKey(boundary));
        final renderer = boundary.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final picture = await renderer.toImage(pixelRatio: 2);
          try {
            final data =
                (await picture.toByteData(format: ui.ImageByteFormat.rawRgba))!;
            final pixel = ((point.dy - origin.dy) * 2).round() * picture.width +
                ((point.dx - origin.dx) * 2).round();
            final red = data.getUint8(pixel * 4);
            final blue = data.getUint8(pixel * 4 + 2);
            final png =
                (await picture.toByteData(format: ui.ImageByteFormat.png))!;
            final folder = Directory('test-artifacts/dice-bevel')
              ..createSync(recursive: true);
            File('${folder.path}/face-$value-size-${size.toInt()}.png')
                .writeAsBytesSync(png.buffer.asUint8List());
            expect(
              red,
              greaterThan(blue),
              reason:
                  'The shared bevel must contain gold, not the blue backdrop',
            );
          } finally {
            picture.dispose();
          }
        });
      });
    }
  }
}

void _noop() {}
