/// Rapor satırlarını sayfalara dağıtır. WhatsApp çok uzun görselleri
/// küçülttüğü için uzun raporlar birden fazla JPG sayfasına bölünür.
class PageItem {
  const PageItem(this.height, {this.section = 0, this.isHeading = false});

  final double height;
  final int section;
  final bool isHeading;
}

class PlacedItem {
  const PlacedItem(this.index, {this.continuedHeading = false});

  /// [paginate] fonksiyonuna verilen listedeki sıra.
  final int index;

  /// Önceki sayfada başlayan bölümün başlığı tekrar ediliyor.
  final bool continuedHeading;
}

/// Satırlar bölünmez. Bir bölüm başlığı sayfa sonunda tek başına kalmaz.
/// Tek başına sayfadan uzun olan satır kendi sayfasını uzatır (kesilmez).
List<List<PlacedItem>> paginate(List<PageItem> items, double capacity) {
  final pages = <List<PlacedItem>>[];
  var page = <PlacedItem>[];
  var used = 0.0;
  final headings = <int, int>{};

  void breakPage() {
    pages.add(page);
    page = <PlacedItem>[];
    used = 0;
  }

  for (var i = 0; i < items.length; i++) {
    final item = items[i];
    if (item.isHeading) headings[item.section] = i;

    var needed = item.height;
    if (item.isHeading && i + 1 < items.length) needed += items[i + 1].height;

    final hasRows = page.isNotEmpty;
    if (hasRows && used + needed > capacity) {
      breakPage();
      final heading = headings[item.section];
      if (!item.isHeading && heading != null) {
        page.add(PlacedItem(heading, continuedHeading: true));
        used += items[heading].height;
      }
    }
    page.add(PlacedItem(i));
    used += item.height;
  }
  if (page.isNotEmpty) pages.add(page);
  return pages;
}
