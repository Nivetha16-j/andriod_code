import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class BrochureService {
  static const List<String> jscBrochures = [
    'assets/JSC-In.pdf',
    'assets/JSC-Out.pdf',
  ];

  static const List<String> gspBrochures = [
    'assets/GSP-In.pdf',
    'assets/GSP-Out.pdf',
  ];

  static const _channel = MethodChannel('junubullion/downloads');

  static Future<void> downloadAll(List<String> assets) async {
    for (final asset in assets) {
      final data = await rootBundle.load(asset);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final name = asset.split('/').last;

      if (Platform.isAndroid) {
        await _channel.invokeMethod('savePdf', {'name': name, 'bytes': bytes});
      } else {
        final dir = await getApplicationDocumentsDirectory();
        await _availableFile(dir, name).writeAsBytes(bytes, flush: true);
      }
    }
  }

  // Avoids overwriting: name.pdf, name (1).pdf, name (2).pdf ...
  static File _availableFile(Directory dir, String fileName) {
    final base = fileName.replaceAll('.pdf', '');
    var file = File('${dir.path}/$fileName');
    var i = 1;

    while (file.existsSync()) {
      file = File('${dir.path}/$base ($i).pdf');
      i++;
    }
    return file;
  }
}
