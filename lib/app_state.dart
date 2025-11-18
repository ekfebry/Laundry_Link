// lib/app_state.dart
import 'package:flutter/foundation.dart';

/// Global App State
/// Memastikan selectedTab selalu tersedia sepanjang aplikasi berjalan.
class AppState {
  /// • ValueNotifier digunakan oleh HomePage (IndexedStack + BottomNav)
  /// • Nilai awal tab = 0 (Home)
  static final ValueNotifier<int> selectedTab = ValueNotifier<int>(0);

  /// Opsional – agar lebih rapi saat memanggil perubahan tab
  static void setTab(int index) {
    selectedTab.value = index;
  }

  static void resetTab() {
    selectedTab.value = 0;
  }
}
