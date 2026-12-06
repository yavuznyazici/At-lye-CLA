import 'package:atolye_gunluk/report/paginator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('her satır tam bir kez yer alır ve sayfa sınırı aşılmaz', () {
    final items = [
      const PageItem(50, isHeading: true),
      for (var i = 0; i < 30; i++) const PageItem(40),
    ];
    final pages = paginate(items, 300);
    final placed = [
      for (final page in pages)
        for (final item in page)
          if (!item.continuedHeading) item.index,
    ];
    expect(placed, List.generate(items.length, (i) => i));
    for (final page in pages) {
      final height = page.fold<double>(0, (s, e) => s + items[e.index].height);
      expect(height <= 300, isTrue);
    }
    expect(pages[1].first.continuedHeading, isTrue);
  });

  test('bölüm başlığı sayfa sonunda yalnız kalmaz', () {
    final pages = paginate(const [
      PageItem(50, isHeading: true),
      PageItem(180),
      PageItem(50, section: 1, isHeading: true),
      PageItem(60, section: 1),
    ], 300);
    expect(pages, hasLength(2));
    expect(pages[1].map((e) => e.index), [2, 3]);
    expect(pages[1].first.continuedHeading, isFalse);
  });

  test('sayfadan uzun satır atlanmaz', () {
    final pages = paginate(const [
      PageItem(50, isHeading: true),
      PageItem(900),
    ], 300);
    expect(pages.expand((p) => p).map((e) => e.index).toSet(), {0, 1});
  });
}
