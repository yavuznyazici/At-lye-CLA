/// Form doğrulama kuralları. Hem arayüz hem veritabanı katmanı aynı
/// kuralları kullanır.
class Validators {
  const Validators._();

  static const int minEquipmentLength = 3;

  static String? equipment(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'EKİPMAN ADI BOŞ BIRAKILAMAZ!';
    if (text.runes.length < minEquipmentLength) {
      return 'EKİPMAN ADI EN AZ $minEquipmentLength KARAKTER OLMALI!';
    }
    return null;
  }

  static String? faultDescription(String? value) =>
      _required(value, 'ARIZA AÇIKLAMASI BOŞ BIRAKILAMAZ!');

  static String? jobDescription(String? value) =>
      _required(value, 'İŞ AÇIKLAMASI BOŞ BIRAKILAMAZ!');

  static String? noteTitle(String? value) =>
      _required(value, 'NOT BAŞLIĞI BOŞ BIRAKILAMAZ!');

  static String? _required(String? value, String message) =>
      (value ?? '').trim().isEmpty ? message : null;
}

class ValidationException implements Exception {
  ValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}
