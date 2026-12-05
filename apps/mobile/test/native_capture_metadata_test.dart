import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import '../test_driver/native_capture_metadata.dart';

void main() {
  late Directory directory;
  late Uint8List png;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('ludo-capture-metadata-');
    png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aA90AAAAASUVORK5CYII=',
    );
  });
  tearDown(() => directory.delete(recursive: true));

  Map<String, dynamic> response(String name, List<int> bytes) => {
        'checkpoint': 'accepted',
        'screenshots': [
          {'screenshotName': name, 'bytes': bytes},
        ],
      };
  File getMetadata() =>
      File('${directory.path}/integration-response-metadata.json');

  test('large image payload stays in PNG and JSON preserves only receipts',
      () async {
    final large = Uint8List(2 * 1024 * 1024)..setAll(0, png);
    final file = File('${directory.path}/native-test.png');
    await file.writeAsBytes(large);
    await writeNativeCaptureMetadata(
      response('native-test', large),
      directory: directory,
    );
    expect(await getMetadata().length(), lessThan(1024));
    final data = jsonDecode(await getMetadata().readAsString());
    expect(data['checkpoint'], 'accepted');
    expect(data['screenshots'], [
      {
        'screenshotName': 'native-test',
        'file': 'native-test.png',
        'byteLength': large.length,
        'width': 1,
        'height': 1,
      },
    ]);
    expect(await file.readAsBytes(), large);
  });

  test('missing screenshot fails instead of producing success metadata',
      () async {
    await expectLater(
      writeNativeCaptureMetadata(
        response('native-missing', png),
        directory: directory,
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(await getMetadata().exists(), isFalse);
  });

  test('changed file length rejects a stale or partial capture', () async {
    await File('${directory.path}/native-test.png').writeAsBytes(png);
    await expectLater(
      writeNativeCaptureMetadata(
        response('native-test', [...png, 0]),
        directory: directory,
      ),
      throwsStateError,
    );
    expect(await getMetadata().exists(), isFalse);
  });

  test('invalid PNG header is rejected even when receipt length matches',
      () async {
    final invalid = Uint8List(png.length);
    await File('${directory.path}/native-test.png').writeAsBytes(invalid);
    await expectLater(
      writeNativeCaptureMetadata(
        response('native-test', invalid),
        directory: directory,
      ),
      throwsStateError,
    );
  });

  test('path traversal and duplicate names cannot certify capture files',
      () async {
    for (final name in ['../native-test', 'native-test']) {
      final data = response(name, png);
      await File('${directory.path}/native-test.png').writeAsBytes(png);
      if (name == 'native-test') {
        (data['screenshots'] as List).add((data['screenshots'] as List).first);
      }
      await expectLater(
        writeNativeCaptureMetadata(
          data,
          directory: directory,
        ),
        throwsFormatException,
      );
    }
  });

  test('large non-image metadata fails rather than silently discarding data',
      () async {
    await expectLater(
      writeNativeCaptureMetadata(
        {'diagnostics': List.filled(1024 * 1024 + 1, 'x').join()},
        directory: directory,
      ),
      throwsStateError,
    );
    expect(await getMetadata().exists(), isFalse);
  });

  test('Android host capture path supports an empty SDK screenshot response',
      () async {
    await writeNativeCaptureMetadata(null, directory: directory);
    final data = jsonDecode(await getMetadata().readAsString());
    expect(data['screenshots'], isEmpty);
  });
}
