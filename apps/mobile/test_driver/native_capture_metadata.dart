import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Export response diagnostics without serializing duplicate PNG byte arrays.
/// Screenshots must already have been validated and written by onScreenshot.
Future<void> writeNativeCaptureMetadata(
  Map<String, dynamic>? response, {
  Directory? directory,
}) async {
  final output = directory ?? Directory('test-artifacts/native');
  final data = Map<String, dynamic>.from(response ?? {});
  final screenshots = data.remove('screenshots');
  if (screenshots != null && screenshots is! List) {
    throw const FormatException('Invalid screenshot response');
  }
  final manifest = <Map<String, Object>>[];
  final names = <String>{};
  for (final item in (screenshots as List?) ?? const []) {
    if (item is! Map ||
        item['screenshotName'] is! String ||
        item['bytes'] is! List) {
      throw const FormatException('Invalid screenshot receipt');
    }
    final name = item['screenshotName'] as String;
    if (!RegExp(r'^native-[a-z0-9-]+$').hasMatch(name) || !names.add(name)) {
      throw const FormatException('Invalid or duplicate screenshot name');
    }
    final file = File('${output.path}/$name.png');
    final length = await file.length().timeout(const Duration(seconds: 10));
    if (length < 24 || length != (item['bytes'] as List).length) {
      throw StateError('Screenshot receipt does not match saved PNG: $name');
    }
    final stream = await file.open().timeout(const Duration(seconds: 10));
    late final Uint8List header;
    try {
      header = await stream.read(24).timeout(const Duration(seconds: 10));
    } finally {
      await stream.close().timeout(const Duration(seconds: 10));
    }
    const signature = [137, 80, 78, 71, 13, 10, 26, 10];
    if (header.length != 24 ||
        !List.generate(8, (i) => header[i] == signature[i]).every((x) => x) ||
        ascii.decode(header.sublist(12, 16), allowInvalid: true) != 'IHDR') {
      throw StateError('Invalid saved screenshot header: $name');
    }
    final dimensions = ByteData.sublistView(header);
    final width = dimensions.getUint32(16);
    final height = dimensions.getUint32(20);
    if (width == 0 || height == 0) {
      throw StateError('Empty saved screenshot dimensions: $name');
    }
    manifest.add({
      'screenshotName': name,
      'file': '$name.png',
      'byteLength': length,
      'width': width,
      'height': height,
    });
  }
  data['screenshots'] = manifest;
  data['screenshotPayloadPolicy'] =
      'SDK PNG files retained; metadata only in JSON';
  final encoded = utf8.encode(jsonEncode(data));
  if (encoded.length > 1024 * 1024) {
    throw StateError('Non-image integration metadata exceeds 1 MiB');
  }
  await output.create(recursive: true).timeout(const Duration(seconds: 10));
  await File('${output.path}/integration-response-metadata.json')
      .writeAsBytes(encoded, flush: true)
      .timeout(const Duration(seconds: 10));
}
