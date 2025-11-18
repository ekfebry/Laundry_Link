// lib/saved_orders_service.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedOrdersService {
  static const String _prefsKey = 'saved_orders';

  // Notifier berisi List<Map<String,dynamic>> yang sudah ternormalisasi
  static final ValueNotifier<List<Map<String, dynamic>>> notifier =
      ValueNotifier<List<Map<String, dynamic>>>([]);

  /// Load semua order dari SharedPreferences dan normalisasi ke Map
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_prefsKey) ?? <String>[];
    final List<Map<String, dynamic>> parsed = [];

    for (final s in saved) {
      if (s.trim().isEmpty) continue;

      // coba decode JSON
      try {
        final dec = jsonDecode(s);
        if (dec is Map<String, dynamic>) {
          parsed.add(dec);
          continue;
        } else if (dec is List) {
          for (final e in dec) {
            if (e is Map<String, dynamic>) parsed.add(e);
          }
          continue;
        }
      } catch (_) {
        // bukan JSON -> fallback
      }

      // fallback: simpan sebagai raw string di map
      parsed.add(<String, dynamic>{'raw': s});
    }

    notifier.value = parsed;
  }

  /// Normalisasi input dynamic menjadi Map<String,dynamic>
  static Map<String, dynamic> normalize(dynamic entry) {
    if (entry == null) return <String, dynamic>{};

    if (entry is Map<String, dynamic>) return entry;

    if (entry is String) {
      try {
        final dec = jsonDecode(entry);
        if (dec is Map<String, dynamic>) return dec;
      } catch (_) {
        // not JSON
      }
      return <String, dynamic>{'raw': entry};
    }

    // jika objek custom (mis. OrderModel), coba akses field lewat dynamic
    try {
      final dynamic o = entry;
      return <String, dynamic>{
        'nama': (o.nama ?? '').toString(),
        'noTelp': (o.noTelp ?? '').toString(),
        'layanan': (o.layanan ?? '').toString(),
        'tanggalMasuk': (o.tanggalMasuk ?? '').toString(),
        'tanggalPengambilan': (o.tanggalPengambilan ?? '').toString(),
        'statusPembayaran': (o.statusPembayaran ?? '').toString(),
        'metodePembayaran': (o.metodePembayaran ?? '').toString(),
        'total': (o.total ?? 0),
        'namaUsaha': (o.namaUsaha ?? '').toString(),
      };
    } catch (_) {
      // last resort: coba decode stringnya, atau return raw
      try {
        final dec = jsonDecode(entry.toString());
        if (dec is Map<String, dynamic>) return dec;
      } catch (_) {
        // ignore
      }
    }

    return <String, dynamic>{'raw': entry.toString()};
  }

  /// Simpan seluruh list ke SharedPreferences
  static Future<void> _saveList(List<Map<String, dynamic>> list) async {
    final prefs = await SharedPreferences.getInstance();
    final enc = list.map((m) => jsonEncode(m)).toList();
    await prefs.setStringList(_prefsKey, enc);
  }

  /// Tambah entry baru (menerima dynamic, akan dinormalisasi)
  static Future<void> add(dynamic entry) async {
    final norm = normalize(entry);
    final current = List<Map<String, dynamic>>.from(notifier.value);
    current.add(norm);
    notifier.value = current;
    await _saveList(current);
  }

  /// Hapus berdasarkan index
  static Future<void> removeAt(int index) async {
    final current = List<Map<String, dynamic>>.from(notifier.value);
    if (index < 0 || index >= current.length) return;
    current.removeAt(index);
    notifier.value = current;
    await _saveList(current);
  }

  /// Ganti seluruh list (opsional)
  static Future<void> replaceAll(List<dynamic> entries) async {
    final normalized = entries.map((e) => normalize(e)).toList();
    notifier.value = normalized;
    await _saveList(normalized);
  }
}
