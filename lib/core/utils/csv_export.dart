import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Rect;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Builds a CSV string and hands it to the OS share sheet (save to Files,
/// send via WhatsApp/email, etc.) - there's no "download" concept on mobile
/// the way there is on web, so sharing is the equivalent gesture.
class CsvExporter {
  CsvExporter._();

  /// Characters that make a spreadsheet read a cell as a FORMULA. A member
  /// name such as `=HYPERLINK(...)` is data the app doesn't control, and
  /// every stored WhatsApp number starts with `+`, which Excel also treats
  /// as a formula start: it strips the `+` and shows the number as
  /// 2.01E+11. A leading tab keeps the cell as plain text.
  static const _formulaTriggers = ['=', '+', '-', '@', '\t', '\r'];

  static String _escapeField(String field) {
    var value = field;
    if (value.isNotEmpty && _formulaTriggers.contains(value[0])) {
      value = '\t$value';
    }
    if (value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r') ||
        value.contains('\t')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  static String build(List<String> headers, List<List<String>> rows) {
    final buffer = StringBuffer();
    buffer.writeln(headers.map(_escapeField).join(','));
    for (final row in rows) {
      buffer.writeln(row.map(_escapeField).join(','));
    }
    return buffer.toString();
  }

  /// A file name that is safe on every platform: no path separators, no
  /// reserved characters, bounded length. Arabic letters are kept.
  static String _safeFileName(String name) {
    final cleaned = name
        .replaceAll(RegExp(r'[^\w\-\u0600-\u06FF ]'), '_')
        .trim();
    if (cleaned.isEmpty) return 'export';
    return cleaned.length > 60 ? cleaned.substring(0, 60) : cleaned;
  }

  /// [sharePositionOrigin] is required by iPad's share popover (without it
  /// the share sheet throws there). Pass the tapped button's rectangle, e.g.
  /// from `context.findRenderObject()`.
  static Future<void> shareCsv({
    required String fileName,
    required List<String> headers,
    required List<List<String>> rows,
    Rect? sharePositionOrigin,
  }) async {
    final safeName = _safeFileName(fileName);
    final csvContent = build(headers, rows);

    // Exports contain members' phone numbers. Keep them in one dedicated
    // folder and wipe the previous export before writing the next, so old
    // copies don't accumulate in the cache. (Deleting right after sharing
    // would race with the target app still reading the file.)
    final tempDir = await getTemporaryDirectory();
    final exportDir = Directory('${tempDir.path}/exports');
    if (await exportDir.exists()) {
      await exportDir.delete(recursive: true);
    }
    await exportDir.create(recursive: true);

    final file = File('${exportDir.path}/$safeName.csv');
    // UTF-8 BOM so Excel opens Arabic text correctly instead of mojibake.
    await file.writeAsBytes([0xEF, 0xBB, 0xBF, ...utf8.encode(csvContent)], flush: true);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      text: safeName,
      sharePositionOrigin: sharePositionOrigin,
    );
  }
}
