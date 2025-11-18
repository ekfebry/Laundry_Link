import 'package:flutter/foundation.dart';

/// Notifier sederhana untuk memberi tahu bahwa daftar pesanan tersimpan berubah.
/// Halaman yang mendengarkan akan otomatis update tanpa perlu refresh manual.
class SavedOrderNotifier {
  SavedOrderNotifier._internal();

  /// Singleton → hanya 1 instance se-aplikasi
  static final SavedOrderNotifier instance = SavedOrderNotifier._internal();

  /// ValueNotifier yang berubah setiap kali daftar pesanan di-update.
  /// Pages cukup listen ke nilai ini untuk auto refresh.
  final ValueNotifier<int> version = ValueNotifier<int>(0);

  /// Panggil method ini setiap selesai menambah / menghapus / edit pesanan.
  void notify() {
    version.value++; // memicu listener
  }
}
