import 'package:intl/intl.dart';

/// Helper pemformatan tanggal & waktu berbahasa Indonesia (id_ID).
class DateHelper {
  DateHelper._();

  /// Mengambil 10 karakter pertama (yyyy-MM-dd) dan memperlakukannya sebagai tanggal lokal
  /// tanpa konversi zona waktu agar tidak bergeser hari.
  static DateTime? parseDateOnly(String? iso) {
    if (iso == null || iso.length < 10) return null;
    final datePart = iso.substring(0, 10);
    final parts = datePart.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    return DateTime(year, month, day);
  }

  /// Format tanggal lengkap, contoh: "Rabu, 9 Desember 2026".
  static String formatDateOnly(String? iso) {
    final date = parseDateOnly(iso);
    if (date == null) return '-';
    return DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date);
  }

  /// Format tanggal ringkas, contoh: "9 Des 2026".
  static String formatShortDate(String? iso) {
    final date = parseDateOnly(iso);
    if (date == null) return '-';
    return DateFormat('d MMM yyyy', 'id_ID').format(date);
  }

  /// Mengambil string yyyy-MM-dd dari ISO date untuk dikirim ke API.
  static String toApiDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  /// Menormalkan waktu "08:30" atau "09:00:00" menjadi "09:00" (format HH:mm).
  static String normalizeTimeColon(String? time) {
    if (time == null || time.trim().isEmpty) return '';
    final parts = time.trim().split(':');
    if (parts.length < 2) return time.trim();
    final hh = parts[0].padLeft(2, '0');
    final mm = parts[1].padLeft(2, '0');
    return '$hh:$mm';
  }

  /// Menampilkan waktu dalam format Indonesia, contoh: "09.00".
  static String formatTime(String? time) {
    final normalized = normalizeTimeColon(time);
    if (normalized.isEmpty) return '-';
    return normalized.replaceAll(':', '.');
  }

  /// Mengonversi timestamp UTC dari server ke waktu lokal, contoh: "2 Des 2026, 15.30".
  static String formatUtcToLocal(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '-';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return '-';
    final local = parsed.toLocal();
    return DateFormat('d MMM yyyy, HH.mm', 'id_ID').format(local);
  }

  /// Mengecek apakah tanggal hari ini sudah melewati batas pendaftaran (registration_deadline).
  static bool isDeadlinePassed(String? deadlineIso) {
    final deadline = parseDateOnly(deadlineIso);
    if (deadline == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.isAfter(deadline);
  }
}
