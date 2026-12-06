import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../core/day.dart';
import '../theme/app_colors.dart';
import 'jpg_encoder.dart';
import 'paginator.dart';
import 'report_data.dart';

/// Günlük raporu yüksek çözünürlüklü JPG sayfaları olarak çizer.
class ReportRenderer {
  const ReportRenderer();

  /// Mantıksal sayfa genişliği; çıktı genişliği `_width * _scale` pikseldir.
  static const double _width = 720;
  static const double _scale = 2;
  static const double _maxPageHeight = 1280;
  static const double _margin = 32;
  static const double _headerHeight = 132;
  static const double _footerHeight = 60;
  static const double _content = _width - 2 * _margin;

  Future<List<Uint8List>> render(ReportData data) async {
    final blocks = _buildBlocks(data);
    final pages = paginate([
      for (final b in blocks)
        PageItem(b.height, section: b.section, isHeading: b is _Heading),
    ], _maxPageHeight - _headerHeight - _footerHeight);

    final result = <Uint8List>[];
    for (var i = 0; i < pages.length; i++) {
      result.add(
        await _renderPage(data.day, blocks, pages[i], i + 1, pages.length),
      );
    }
    for (final block in blocks) {
      block.dispose();
    }
    return result;
  }

  List<_Block> _buildBlocks(ReportData data) => [
    _Heading(0, 'Açık Arızalar', data.faults.length),
    if (data.faults.isEmpty) _Empty(0, 'Açık arıza yok.'),
    for (final fault in data.faults) _FaultRow(0, fault),
    _Heading(1, 'Tamamlanan İşler', data.done.length),
    if (data.done.isEmpty) _Empty(1, 'Tamamlanan iş yok.'),
    for (var i = 0; i < data.done.length; i++) _JobRow(1, i + 1, data.done[i]),
    _Heading(2, 'Bekleyen İşler', data.pending.length),
    if (data.pending.isEmpty) _Empty(2, 'Bekleyen iş yok.'),
    for (var i = 0; i < data.pending.length; i++)
      _JobRow(2, i + 1, data.pending[i]),
  ];

  Future<Uint8List> _renderPage(
    String day,
    List<_Block> blocks,
    List<PlacedItem> items,
    int number,
    int total,
  ) async {
    final body = items.fold<double>(
      0,
      (sum, item) => sum + blocks[item.index].height,
    );
    final height = max(
      900.0,
      _headerHeight + body + _footerHeight,
    ).ceilToDouble();

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)..scale(_scale);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, _width, height),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    _paintHeader(canvas, day);

    var y = _headerHeight;
    for (final item in items) {
      final block = blocks[item.index];
      if (item.continuedHeading && block is _Heading) {
        block.paintContinued(canvas, y);
      } else {
        block.paint(canvas, y);
      }
      y += block.height;
    }

    final footer = _text(
      total > 1 ? 'Atölye Günlük  ·  Sayfa $number/$total' : 'Atölye Günlük',
      16,
      AppColors.textMuted,
      maxWidth: _content,
    );
    footer.paint(canvas, Offset((_width - footer.width) / 2, height - 40));
    footer.dispose();

    final picture = recorder.endRecording();
    final pixelWidth = (_width * _scale).round();
    final pixelHeight = (height * _scale).round();
    final image = await picture.toImage(pixelWidth, pixelHeight);
    picture.dispose();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    if (bytes == null) throw StateError('Rapor görseli oluşturulamadı');

    return compute(
      encodeJpg,
      RawImageData(bytes.buffer.asUint8List(), pixelWidth, pixelHeight),
    );
  }

  void _paintHeader(ui.Canvas canvas, String day) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, _width, 108),
      Paint()..color = AppColors.primary,
    );
    final title = _text(
      'ATÖLYE GÜNLÜK',
      34,
      const Color(0xFFFFFFFF),
      weight: FontWeight.w800,
      maxWidth: _content,
    );
    title.paint(canvas, const Offset(_margin, 18));
    title.dispose();
    final date = _text(
      'Günlük Rapor  ·  ${Day.formatLong(day)}',
      20,
      const Color(0xFFFFFFFF),
      maxWidth: _content,
    );
    date.paint(canvas, const Offset(_margin, 66));
    date.dispose();
  }
}

TextPainter _text(
  String value,
  double size,
  Color color, {
  FontWeight weight = FontWeight.w400,
  required double maxWidth,
  TextAlign align = TextAlign.left,
}) => TextPainter(
  text: TextSpan(
    text: value,
    style: TextStyle(
      fontSize: size,
      color: color,
      fontWeight: weight,
      height: 1.3,
    ),
  ),
  textAlign: align,
  textDirection: TextDirection.ltr,
)..layout(maxWidth: maxWidth);

sealed class _Block {
  _Block(this.section);

  final int section;

  double get height;

  void paint(ui.Canvas canvas, double y);

  void dispose();
}

class _Heading extends _Block {
  _Heading(super.section, this.title, this.count);

  final String title;
  final int count;

  @override
  double get height => 68;

  @override
  void paint(ui.Canvas canvas, double y) => _draw(canvas, y, '$title ($count)');

  void paintContinued(ui.Canvas canvas, double y) =>
      _draw(canvas, y, '$title (devam)');

  void _draw(ui.Canvas canvas, double y, String label) {
    canvas.drawRRect(
      RRect.fromLTRBR(
        ReportRenderer._margin,
        y + 14,
        ReportRenderer._width - ReportRenderer._margin,
        y + 60,
        const Radius.circular(8),
      ),
      Paint()..color = AppColors.primarySoft,
    );
    canvas.drawRect(
      Rect.fromLTWH(ReportRenderer._margin, y + 14, 6, 46),
      Paint()..color = AppColors.primary,
    );
    final text = _text(
      label,
      25,
      AppColors.primaryDark,
      weight: FontWeight.w700,
      maxWidth: ReportRenderer._content - 32,
    );
    text.paint(
      canvas,
      Offset(ReportRenderer._margin + 20, y + 37 - text.height / 2),
    );
    text.dispose();
  }

  @override
  void dispose() {}
}

class _Empty extends _Block {
  _Empty(super.section, String message)
    : _painter = _text(
        message,
        20,
        AppColors.textMuted,
        maxWidth: ReportRenderer._content,
      );

  final TextPainter _painter;

  @override
  double get height => _painter.height + 28;

  @override
  void paint(ui.Canvas canvas, double y) =>
      _painter.paint(canvas, Offset(ReportRenderer._margin + 8, y + 12));

  @override
  void dispose() => _painter.dispose();
}

void _divider(ui.Canvas canvas, double y) => canvas.drawRect(
  Rect.fromLTWH(ReportRenderer._margin, y, ReportRenderer._content, 1),
  Paint()..color = AppColors.border,
);

/// Ekipman adı büyük; konum ve tarih aynı satırda küçük ve gri.
/// İki metin kendi sütununda kalır, üst üste binmez ve kesilmez.
class _FaultRow extends _Block {
  _FaultRow(super.section, ReportFault fault) {
    _meta = _text(
      fault.meta,
      18,
      AppColors.textMuted,
      maxWidth: ReportRenderer._content * 0.55,
      align: TextAlign.right,
    );
    _title = _text(
      fault.equipment,
      29,
      AppColors.textStrong,
      weight: FontWeight.w800,
      maxWidth: ReportRenderer._content - _meta.width - 20,
    );
    _description = _text(
      fault.description,
      20,
      AppColors.textBody,
      maxWidth: ReportRenderer._content - 16,
    );
    final titleBaseline = _title.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    final metaBaseline = _meta.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    _metaOffset = max(0, titleBaseline - metaBaseline);
    _firstLine = max(_title.height, _metaOffset + _meta.height);
  }

  late final TextPainter _title;
  late final TextPainter _meta;
  late final TextPainter _description;
  late final double _metaOffset;
  late final double _firstLine;

  @override
  double get height => 12 + _firstLine + 4 + _description.height + 13;

  @override
  void paint(ui.Canvas canvas, double y) {
    const left = ReportRenderer._margin + 8;
    const right = ReportRenderer._width - ReportRenderer._margin - 8;
    _title.paint(canvas, Offset(left, y + 12));
    _meta.paint(canvas, Offset(right - _meta.width, y + 12 + _metaOffset));
    _description.paint(canvas, Offset(left, y + 12 + _firstLine + 4));
    _divider(canvas, y + height - 1);
  }

  @override
  void dispose() {
    _title.dispose();
    _meta.dispose();
    _description.dispose();
  }
}

class _JobRow extends _Block {
  _JobRow(super.section, int number, String description)
    : _number = _text(
        '$number.',
        21,
        AppColors.primary,
        weight: FontWeight.w700,
        maxWidth: 56,
      ),
      _description = _text(
        description,
        21,
        AppColors.textBody,
        maxWidth: ReportRenderer._content - 72,
      );

  final TextPainter _number;
  final TextPainter _description;

  @override
  double get height => _description.height + 25;

  @override
  void paint(ui.Canvas canvas, double y) {
    _number.paint(canvas, Offset(ReportRenderer._margin + 8, y + 12));
    _description.paint(canvas, Offset(ReportRenderer._margin + 64, y + 12));
    _divider(canvas, y + height - 1);
  }

  @override
  void dispose() {
    _number.dispose();
    _description.dispose();
  }
}
