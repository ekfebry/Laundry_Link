// lib/confirm_order_page.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'service_data.dart';

class ConfirmOrderPage extends StatefulWidget {
  final Map<String, int> selectedItems;
  final double totalHarga;
  final String? namaUsaha; // <-- diteruskan dari OrderPage (opsional)

  const ConfirmOrderPage({
    super.key,
    required this.selectedItems,
    required this.totalHarga,
    this.namaUsaha,
  });

  @override
  State<ConfirmOrderPage> createState() => _ConfirmOrderPageState();
}

class _ConfirmOrderPageState extends State<ConfirmOrderPage> {
  final TextEditingController namaController = TextEditingController();
  final TextEditingController telpController = TextEditingController();

  DateTime? tanggalMasuk;
  DateTime? tanggalPengambilan;

  String statusPembayaran = 'Belum Lunas';
  String metodePembayaran = '-';

  final List<String> _metodeItems = ['Cash', 'Transfer'];

  @override
  void dispose() {
    namaController.dispose();
    telpController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      );

  String _formatRupiah(int angka) {
    final s = angka.toString();
    return s.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.');
  }

  Widget _buildLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w500)),
      );

  Future<DateTime?> _pickDate(DateTime? initial) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    return picked;
  }

  Widget _buildDateButton(String label, DateTime? value, VoidCallback onTap) {
    final display = value != null ? "${value.day}/${value.month}/${value.year}" : label;
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue[400],
        minimumSize: const Size(double.infinity, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: onTap,
      icon: const Icon(Icons.calendar_today, color: Colors.white),
      label: Text(display, style: const TextStyle(color: Colors.white)),
    );
  }

  String _subLabel(String metode) {
    switch (metode) {
      case 'Cash':
        return 'Tunai';
      case 'Transfer':
        return 'Bank Transfer';
      default:
        return '';
    }
  }

  Widget _buildPaymentOptions() {
    final enabled = statusPembayaran == 'Lunas';

    return Row(
      children: [
        Expanded(
          child: _paymentCard(
            label: 'Cash',
            icon: Icons.attach_money,
            value: 'Cash',
            enabled: enabled,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _paymentCard(
            label: 'Transfer',
            icon: Icons.account_balance_wallet,
            value: 'Transfer',
            enabled: enabled,
          ),
        ),
      ],
    );
  }

  Widget _paymentCard({
    required String label,
    required IconData icon,
    required String value,
    required bool enabled,
  }) {
    final isSelected = metodePembayaran == value && enabled;

    return InkWell(
      onTap: enabled ? () => setState(() => metodePembayaran = value) : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56, maxHeight: 100),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF00AEEF) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF00AEEF) : Colors.grey.shade300,
            width: isSelected ? 1.4 : 1.0,
          ),
        ),
        child: Stack(
          children: [
            if (isSelected)
              const Positioned(
                right: 6,
                top: 6,
                child: _SmallCheck(),
              ),
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 26,
                      color: enabled ? (isSelected ? Colors.white : const Color(0xFF00AEEF)) : Colors.grey,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: enabled ? (isSelected ? Colors.white : Colors.black87) : Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 2),
                    SizedBox(
                      width: 84,
                      child: Text(
                        _subLabel(label),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: enabled ? (isSelected ? Colors.white70 : Colors.black54) : Colors.grey,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Get numeric price (double) for a service name using ServiceData.
  double _priceForName(String name) {
    final all = ServiceData.layananPerKg + ServiceData.layananPerPcs;
    try {
      final entry = all.firstWhere((e) => e['nama'] == name);
      final raw = entry['harga'] ?? '';
      final numeric = raw.replaceAll(RegExp(r'[^0-9]'), '');
      return double.tryParse(numeric) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Simpan pesanan ke SharedPreferences sebagai String JSON
  Future<void> _simpanPesanan() async {
    if (namaController.text.isEmpty ||
        telpController.text.isEmpty ||
        tanggalMasuk == null ||
        tanggalPengambilan == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Mohon lengkapi semua data.")),
      );
      return;
    }

    if (statusPembayaran == "Lunas" && metodePembayaran == "-") {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Pilih metode pembayaran.")),
      );
      return;
    }

    // buat string layanan "Nama × qty; Nama2 × qty"
    final layananStr = widget.selectedItems.entries.map((e) => "${e.key} × ${e.value}").join('; ');

    // dapatkan namaUsaha: prioritas dari widget.namaUsaha, jika null ambil dari prefs
    final prefs = await SharedPreferences.getInstance();
    final storedNamaUsaha = widget.namaUsaha?.trim().isNotEmpty == true
        ? widget.namaUsaha!.trim()
        : (prefs.getString('current_user_nama_usaha') ?? '');

    // bentuk objek yang akan disimpan (sesuai fields yang dibaca OrderTersimpan)
    final Map<String, dynamic> payload = {
      'nama': namaController.text.trim(),
      'noTelp': telpController.text.trim(),
      'layanan': layananStr,
      'tanggalMasuk': "${tanggalMasuk!.day}/${tanggalMasuk!.month}/${tanggalMasuk!.year}",
      'tanggalPengambilan': "${tanggalPengambilan!.day}/${tanggalPengambilan!.month}/${tanggalPengambilan!.year}",
      'statusPembayaran': statusPembayaran,
      'metodePembayaran': metodePembayaran,
      'total': widget.totalHarga,
      'namaUsaha': storedNamaUsaha,
    };

    final List<String> existing = prefs.getStringList('saved_orders') ?? <String>[];

    // simpan sebagai string JSON — memastikan kompatibilitas dengan OrderTersimpan
    existing.add(jsonEncode(payload));
    await prefs.setStringList('saved_orders', existing);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Pesanan tersimpan.")));

    // pop true agar pemanggil (OrderPage) tahu untuk mereset counts
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: const Color(0xFFE5EEF9),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.only(bottom: bottomInset + 16),
          child: Column(
            children: [
              // Header image
              Stack(
                children: [
                  Image.asset(
                    'assets/images/mesin_cuci.png',
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: CircleAvatar(
                      backgroundColor: Colors.white.withOpacity(0.8),
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.black87),
                        onPressed: () => Navigator.pop(context, false),
                      ),
                    ),
                  ),
                ],
              ),

              // Form
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Konfirmasi Pesanan",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E3192),
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Selected services list
                    const Text("Rincian Layanan", style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          children: widget.selectedItems.entries.map((e) {
                            final price = _priceForName(e.key);
                            final subtotal = price * e.value;
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6.0),
                              child: Row(
                                children: [
                                  Expanded(child: Text(e.key, style: const TextStyle(fontSize: 14))),
                                  Text("× ${e.value}", style: const TextStyle(fontSize: 14)),
                                  const SizedBox(width: 12),
                                  Text("Rp ${_formatRupiah(subtotal.toInt())}", style: const TextStyle(fontWeight: FontWeight.w700)),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),
                    _buildLabel("Nama Pelanggan"),
                    TextField(
                      controller: namaController,
                      decoration: _inputDecoration("Masukkan nama pelanggan"),
                    ),
                    const SizedBox(height: 12),
                    _buildLabel("Nomor Telepon"),
                    TextField(
                      controller: telpController,
                      keyboardType: TextInputType.phone,
                      decoration: _inputDecoration("Masukkan nomor telepon"),
                    ),
                    const SizedBox(height: 16),
                    _buildLabel("Tanggal Masuk"),
                    _buildDateButton(
                      "Pilih Tanggal",
                      tanggalMasuk,
                      () async {
                        final d = await _pickDate(tanggalMasuk);
                        if (d != null && mounted) setState(() => tanggalMasuk = d);
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildLabel("Tanggal Pengambilan"),
                    _buildDateButton(
                      "Pilih Tanggal",
                      tanggalPengambilan,
                      () async {
                        final d = await _pickDate(tanggalPengambilan);
                        if (d != null && mounted) setState(() => tanggalPengambilan = d);
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildLabel("Status Pembayaran"),
                    DropdownButtonFormField<String>(
                      value: statusPembayaran,
                      decoration: _inputDecoration("Pilih status pembayaran"),
                      items: const [
                        DropdownMenuItem(value: "Lunas", child: Text("Lunas")),
                        DropdownMenuItem(value: "Belum Lunas", child: Text("Belum Lunas")),
                      ],
                      onChanged: (String? v) {
                        if (v == null) return;
                        setState(() {
                          statusPembayaran = v;
                          metodePembayaran = v == "Lunas" ? _metodeItems.first : "-";
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildLabel("Metode Pembayaran"),
                    _buildPaymentOptions(),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Total Layanan:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text("Rp ${_formatRupiah(widget.totalHarga.toInt())}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF2E3192))),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[400], padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        onPressed: _simpanPesanan,
                        child: const Text("Simpan", style: TextStyle(fontSize: 18, color: Colors.white)),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// small white check icon widget used in payment card
class _SmallCheck extends StatelessWidget {
  const _SmallCheck({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
      child: const Icon(Icons.check, color: Color(0xFF00AEEF), size: 14),
    );
  }
}
