import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'order_model.dart';

class OrderPrefs {
  static const String _prefsKey = 'saved_orders';

  /// Read orders, support multiple legacy formats:
  /// - canonical: JSON array string of maps
  /// - single JSON object string
  /// - StringList where each item is JSON string
  static Future<List<OrderModel>> readOrders() async {
    final prefs = await SharedPreferences.getInstance();

    // 1) try canonical JSON array string
    final raw = prefs.getString(_prefsKey);
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          final out = <OrderModel>[];
          for (final e in decoded) {
            if (e is Map<String, dynamic>) {
              out.add(OrderModel.fromMap(e));
            } else if (e is String) {
              // maybe double-encoded
              try {
                final d2 = jsonDecode(e);
                if (d2 is Map<String, dynamic>) out.add(OrderModel.fromMap(d2));
                else out.add(OrderModel.fromJson(e));
              } catch (_) {
                out.add(OrderModel.fromJson(e));
              }
            } else {
              // skip unknown
            }
          }
          return out;
        }
        if (decoded is Map<String, dynamic>) {
          return [OrderModel.fromMap(decoded)];
        }
      } catch (_) {
        // not JSON array/object — fallthrough to try StringList
      }
    }

    // 2) try StringList (older versions)
    final list = prefs.getStringList(_prefsKey);
    if (list != null && list.isNotEmpty) {
      final out = <OrderModel>[];
      for (final s in list) {
        if (s.trim().isEmpty) continue;
        try {
          // try decode to map
          final d = jsonDecode(s);
          if (d is Map<String, dynamic>) {
            out.add(OrderModel.fromMap(d));
            continue;
          }
        } catch (_) {}
        try {
          out.add(OrderModel.fromJson(s));
        } catch (_) {
          // skip silently
        }
      }
      return out;
    }

    // nothing found -> empty
    return [];
  }

  /// Write orders as canonical JSON array string AND as StringList for compatibility.
  static Future<void> writeOrders(List<OrderModel> orders) async {
    final prefs = await SharedPreferences.getInstance();
    final listOfMaps = orders.map((o) => o.toMap()).toList();
    final jsonArray = jsonEncode(listOfMaps);
    final stringList = listOfMaps.map((m) => jsonEncode(m)).toList();

    await prefs.setString(_prefsKey, jsonArray);
    await prefs.setStringList(_prefsKey, stringList);
  }

  /// Optional helper to clear saved orders (useful for debugging)
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
  }
}
