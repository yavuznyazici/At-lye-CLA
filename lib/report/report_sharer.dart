import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../core/day.dart';

/// JPG sayfalarını dosyaya yazar ve Android paylaşım menüsünü açar.
class ReportSharer {
  const ReportSharer();

  Future<void> share(String day, List<Uint8List> pages) async {
    final directory = Directory(
      p.join(Directory.systemTemp.path, 'atolye_rapor'),
    );
    if (await directory.exists()) await directory.delete(recursive: true);
    await directory.create(recursive: true);

    final files = <XFile>[];
    for (var i = 0; i < pages.length; i++) {
      final suffix = pages.length > 1 ? '_${i + 1}' : '';
      final file = File(p.join(directory.path, 'AtolyeGunluk_$day$suffix.jpg'));
      await file.writeAsBytes(pages[i], flush: true);
      files.add(XFile(file.path, mimeType: 'image/jpeg'));
    }

    await SharePlus.instance.share(
      ShareParams(
        files: files,
        subject: 'Atölye Günlük Raporu ${Day.format(day)}',
      ),
    );
  }
}
