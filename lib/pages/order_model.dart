// lib/models/order_model.dart
import 'dart:convert';

class OrderModel {
  final String nama;
  final String noTelp;
  final String layanan;
  final String tanggalMasuk;
  final String tanggalPengambilan;
  final String statusPembayaran;
  final String metodePembayaran;
  final double total;
  final String? namaUsaha; // baru: disimpan per-order (boleh null)

  OrderModel({
    required this.nama,
    required this.noTelp,
    required this.layanan,
    required this.tanggalMasuk,
    required this.tanggalPengambilan,
    required this.statusPembayaran,
    required this.metodePembayaran,
    required this.total,
    this.namaUsaha,
  });

  /// Buat dari Map
  factory OrderModel.fromMap(Map<String, dynamic> map) {
    return OrderModel(
      nama: map['nama']?.toString() ?? '',
      noTelp: map['noTelp']?.toString() ?? '',
      layanan: map['layanan']?.toString() ?? '',
      tanggalMasuk: map['tanggalMasuk']?.toString() ?? '',
      tanggalPengambilan: map['tanggalPengambilan']?.toString() ?? '',
      statusPembayaran: map['statusPembayaran']?.toString() ?? '',
      metodePembayaran: map['metodePembayaran']?.toString() ?? '',
      total: (map['total'] is num) ? (map['total'] as num).toDouble() : double.tryParse(map['total']?.toString() ?? '0') ?? 0.0,
      namaUsaha: map['namaUsaha']?.toString(),
    );
  }

  /// Buat dari JSON string (yang Anda simpan di SharedPreferences)
  factory OrderModel.fromJson(String source) {
    try {
      final map = jsonDecode(source) as Map<String, dynamic>;
      return OrderModel.fromMap(map);
    } catch (_) {
      // jika parsing gagal, kembalikan object kosong minimal agar app tidak crash
      return OrderModel(
        nama: '',
        noTelp: '',
        layanan: '',
        tanggalMasuk: '',
        tanggalPengambilan: '',
        statusPembayaran: '',
        metodePembayaran: '',
        total: 0.0,
        namaUsaha: null,
      );
    }
  }

  /// Convert ke Map
  Map<String, dynamic> toMap() {
    return {
      'nama': nama,
      'noTelp': noTelp,
      'layanan': layanan,
      'tanggalMasuk': tanggalMasuk,
      'tanggalPengambilan': tanggalPengambilan,
      'statusPembayaran': statusPembayaran,
      'metodePembayaran': metodePembayaran,
      'total': total,
      'namaUsaha': namaUsaha,
    };
  }

  /// Convert ke JSON string (untuk disimpan di SharedPreferences)
  String toJson() => jsonEncode(toMap());
}
