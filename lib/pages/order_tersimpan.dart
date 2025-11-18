// lib/order_tersimpan.dart
// ORDER TERSIMPAN + RECEIPT PAGE + PDF 58mm
// Menggunakan SavedOrdersService.notifier untuk live update

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';
import 'saved_orders_service.dart';
import 'service_data.dart';
import 'order_model.dart' show OrderModel; // optional, jika ada

class OrderTersimpan extends StatefulWidget {
  const OrderTersimpan({Key? key}) : super(key: key);

  @override
  State<OrderTersimpan> createState() => _OrderTersimpanState();
}

class _OrderTersimpanState extends State<OrderTersimpan> {
  List<dynamic> _ordersRaw = <dynamic>[];
  late VoidCallback _notifierListener;

  @override
  void initState() {
    super.initState();
    SavedOrdersService.load();
    _notifierListener = _onSavedOrdersChanged;
    SavedOrdersService.notifier.addListener(_notifierListener);
    _ordersRaw = List<dynamic>.from(SavedOrdersService.notifier.value);
  }

  @override
  void dispose() {
    SavedOrdersService.notifier.removeListener(_notifierListener);
    super.dispose();
  }

  void _onSavedOrdersChanged() {
    if (!mounted) return;
    setState(() {
      _ordersRaw = List<dynamic>.from(SavedOrdersService.notifier.value);
    });
  }

  Map<String, dynamic> _toMap(dynamic entry) {
    return SavedOrdersService.normalize(entry);
  }

  int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is double) return v.toInt();
    final s = v.toString();
    final numeric = s.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(numeric) ?? 0;
  }

  String _formatRupiah(int angka) {
    final s = angka.toString();
    return s.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]}.');
  }

  Map<String, List<Map<String, dynamic>>> _groupByMonth() {
    final Map<String, List<Map<String, dynamic>>> map = {};
    for (final raw in _ordersRaw) {
      final order = _toMap(raw);
      final key = _extractMonthYear(
        (order['tanggalMasuk'] ?? '').toString(),
      );
      map.putIfAbsent(key, () => <Map<String, dynamic>>[]);
      map[key]!.add(order);
    }
    final entries = map.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return Map.fromEntries(entries);
  }

  String _extractMonthYear(String tgl) {
    try {
      final parts = tgl.split('/');
      if (parts.length == 3) {
        final m = int.tryParse(parts[1]);
        final y = int.tryParse(parts[2]);
        if (m != null && y != null) return "${_monthName(m)} $y";
      }
    } catch (_) {
      // ignore
    }
    return "Unknown";
  }

  String _monthName(int m) {
    const list = <String>[
      "",
      "Januari",
      "Februari",
      "Maret",
      "April",
      "Mei",
      "Juni",
      "Juli",
      "Agustus",
      "September",
      "Oktober",
      "November",
      "Desember"
    ];
    return (m >= 1 && m <= 12) ? list[m] : "Unknown";
  }

  Future<void> _confirmDelete(int index) async {
    if (index < 0) return;
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          "Hapus Pesanan",
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
        content: Text(
          "Yakin ingin menghapus pesanan ini?",
          style: GoogleFonts.poppins(),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(c);
              _deleteOrder(index);
            },
            child: Text("Hapus",
                style: TextStyle(color: Colors.red.shade700)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteOrder(int index) async {
    await SavedOrdersService.removeAt(index);
    // listener akan memicu setState
  }

  void _openReceipt(Map<String, dynamic> order) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReceiptPage(order: order),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _groupByMonth();

    return Scaffold(
      backgroundColor: const Color(0xFFF7FBFF),
      body: _ordersRaw.isEmpty
          ? Center(
              child: Text(
                "Belum ada pesanan tersimpan",
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: () async {
                await SavedOrdersService.load();
                return;
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: _buildGroupedList(grouped),
              ),
            ),
    );
  }

  List<Widget> _buildGroupedList(
      Map<String, List<Map<String, dynamic>>> grouped) {
    final items = <Widget>[];
    grouped.forEach((month, list) {
      items.add(
        Text(
          month,
          style: GoogleFonts.poppins(
            color: Colors.blue.shade700,
            fontSize: 14,
            decoration: TextDecoration.underline,
          ),
        ),
      );
      items.add(const SizedBox(height: 8));

      for (final order in list) {
        final globalIndex = _ordersRaw.indexWhere((r) {
          final m = _toMap(r);
          return jsonEncode(m) == jsonEncode(order);
        });
        items.add(
          InkWell(
            onTap: () => _openReceipt(order),
            child: _buildCard(order, globalIndex),
          ),
        );
        items.add(const SizedBox(height: 14));
      }

      items.add(const Divider());
      items.add(const SizedBox(height: 12));
    });

    return items;
  }

  Widget _buildCard(Map<String, dynamic> order, int index) {
    final layananRaw = (order['layanan'] ?? '').toString();
    final servicePreview = layananRaw
        .split(RegExp(r'[\n;,]'))
        .take(2)
        .join(', ');
    final totalVal = _toInt(order['total']);
    final nama = (order['nama'] ?? '').toString();
    final telp = (order['noTelp'] ?? '').toString();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: <BoxShadow>[
          BoxShadow(
            blurRadius: 4,
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  nama,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  telp,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  servicePreview,
                  style: GoogleFonts.poppins(fontSize: 13),
                ),
                const SizedBox(height: 8),
                Text(
                  "Rp ${_formatRupiah(totalVal)}",
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _confirmDelete(index),
            icon: Icon(
              Icons.delete_forever,
              color: Colors.red.shade700,
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================
// ReceiptPage (lebih rapi, hindari penumpukan kurung)
// =============================================================
class ReceiptPage extends StatefulWidget {
  final Map<String, dynamic> order;

  const ReceiptPage({Key? key, required this.order}) : super(key: key);

  @override
  State<ReceiptPage> createState() => _ReceiptPageState();
}

class _ReceiptPageState extends State<ReceiptPage> {
  String businessName = "Nama Usaha";

  @override
  void initState() {
    super.initState();
    _loadBusinessName();
  }

  Future<void> _loadBusinessName() async {
    final savedName = (widget.order['namaUsaha'] ?? '').toString().trim();
    if (savedName.isNotEmpty) {
      setState(() {
        businessName = savedName;
      });
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString("current_user_nama_usaha") ?? "";
    setState(() {
      businessName = name.trim().isEmpty ? "Nama Usaha" : name;
    });
  }

  String _formatRupiah(int n) {
    final s = n.toString();
    return s.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
  }

  MapEntry<String, int> _parseEntry(String s) {
    final r = RegExp(r'^(.*?)[\s×xX*]+(\d+)$');
    final m = r.firstMatch(s.trim());
    if (m != null) {
      final name = m.group(1)!.trim();
      final qty = int.tryParse(m.group(2)!) ?? 1;
      return MapEntry(name, qty);
    }
    return MapEntry(s.trim(), 1);
  }

  List<MapEntry<String, int>> _services() {
    final raw = (widget.order['layanan'] ?? '').toString().trim();
    if (raw.isEmpty) return <MapEntry<String, int>>[];
    return raw
        .split(RegExp(r'[\n,;]+'))
        .map((e) => _parseEntry(e))
        .toList();
  }

  double _priceFor(String name) {
    final all = ServiceData.layananPerKg + ServiceData.layananPerPcs;
    try {
      final entry = all.firstWhere((e) {
        final nm = (e['nama']?.toString().toLowerCase() ?? '');
        return nm == name.toLowerCase();
      });
      final raw = entry['harga']?.toString() ?? '';
      final numeric = raw.replaceAll(RegExp(r'[^0-9]'), '');
      return double.tryParse(numeric) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _printPDF() async {
    final order = widget.order;
    final list = _services();

    pw.Font? ttfReg;
    pw.Font? ttfBold;

    try {
      final d1 = await rootBundle.load('assets/fonts/Poppins-Regular.ttf');
      final d2 = await rootBundle.load('assets/fonts/Poppins-Bold.ttf');
      ttfReg = pw.Font.ttf(d1);
      ttfBold = pw.Font.ttf(d2);
    } catch (_) {
      ttfReg = null;
      ttfBold = null;
    }

    const double nameSize = 10;
    const double smallSize = 7;
    const double itemSize = 8;
    const double qtySize = 8;
    const double totalSize = 8;

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(58 * PdfPageFormat.mm, double.infinity),
        margin: pw.EdgeInsets.all(6),
        build: (context) {
          final double pageWidth = context.page.pageFormat.width;
          final double contentWidth = pageWidth - 2.0;
          final double widthTotal = (contentWidth * 0.36).clamp(48.0, contentWidth * 0.6);
          final double widthQty = (contentWidth * 0.12).clamp(20.0, 48.0);
          final double widthName = (contentWidth - widthQty - widthTotal)
              .clamp(40.0, contentWidth - widthQty - widthTotal);

          pw.TextStyle tReg(double s, {PdfColor? c}) {
            return pw.TextStyle(font: ttfReg, fontSize: s, color: c);
          }

          pw.TextStyle tBold(double s, {PdfColor? c}) {
            return pw.TextStyle(
              font: ttfBold ?? ttfReg,
              fontSize: s,
              fontWeight: pw.FontWeight.bold,
              color: c,
            );
          }

          final content = pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Center(child: pw.Text(businessName.toUpperCase(), style: tBold(nameSize))),
              pw.SizedBox(height: 4),
              pw.Text((order['nama'] ?? '').toString(), style: tBold(itemSize)),
              pw.SizedBox(height: 2),
              pw.Text((order['noTelp'] ?? '').toString(), style: tReg(smallSize, c: PdfColors.grey)),
              pw.SizedBox(height: 6),
              pw.Row(
                children: <pw.Widget>[
                  pw.Container(
                    width: widthName,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: <pw.Widget>[
                        pw.Text('Masuk', style: tBold(smallSize)),
                        pw.SizedBox(height: 2),
                        pw.Text((order['tanggalMasuk'] ?? '').toString(), style: tReg(smallSize)),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: widthQty + 6),
                  pw.Container(
                    width: widthTotal - 6,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: <pw.Widget>[
                        pw.Text('Ambil', style: tBold(smallSize)),
                        pw.SizedBox(height: 2),
                        pw.Text((order['tanggalPengambilan'] ?? '').toString(), style: tReg(smallSize)),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 6),
              pw.Divider(thickness: 0.5),
              pw.SizedBox(height: 6),
              pw.Row(
                children: <pw.Widget>[
                  pw.Container(width: widthName, child: pw.Text('Item', style: tBold(itemSize))),
                  pw.Container(width: widthQty, alignment: pw.Alignment.center, child: pw.Text('Qty', style: tBold(itemSize))),
                  pw.Container(width: widthTotal, alignment: pw.Alignment.centerRight, child: pw.Text('Total', style: tBold(itemSize))),
                ],
              ),
              pw.SizedBox(height: 4),
              // items
              ...list.map((e) {
                final name = e.key;
                final qty = e.value;
                final price = _priceFor(name).toInt();
                final sub = (price * qty).toInt();
                final displayName = name.length > 36 ? name.substring(0, 33) + '...' : name;

                return pw.Column(children: <pw.Widget>[
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: <pw.Widget>[
                      pw.Container(
                        width: widthName,
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: <pw.Widget>[
                            pw.Text(displayName, style: tReg(itemSize)),
                            pw.SizedBox(height: 2),
                            pw.Text('Rp ${_formatRupiah(price)}', style: tReg(smallSize, c: PdfColors.grey)),
                          ],
                        ),
                      ),
                      pw.Container(width: widthQty, alignment: pw.Alignment.center, child: pw.Text('x$qty', style: tReg(qtySize))),
                      pw.Container(width: widthTotal, alignment: pw.Alignment.centerRight, child: pw.Text('Rp ${_formatRupiah(sub)}', style: tBold(totalSize))),
                    ],
                  ),
                  pw.SizedBox(height: 4),
                ]);
              }).toList(),
              pw.SizedBox(height: 6),
              pw.Divider(thickness: 0.5),
              pw.SizedBox(height: 6),
              pw.Row(
                children: <pw.Widget>[
                  pw.Expanded(child: pw.Text('Subtotal', style: tBold(itemSize))),
                  pw.Container(width: widthTotal, alignment: pw.Alignment.centerRight, child: pw.Text('Rp ${_formatRupiah((order['total'] ?? 0).toInt())}', style: tBold(itemSize))),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Row(
                children: <pw.Widget>[
                  pw.Expanded(child: pw.Text('Pembayaran', style: tBold(itemSize))),
                  pw.Container(
                    width: widthTotal,
                    alignment: pw.Alignment.centerRight,
                    child: pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      decoration: pw.BoxDecoration(
                        color: ((order['statusPembayaran'] ?? '').toString().toLowerCase() == 'lunas') ? PdfColors.green : PdfColors.red,
                        borderRadius: pw.BorderRadius.circular(3),
                      ),
                      child: pw.Text(
                        (order['statusPembayaran'] ?? '-').toString().toUpperCase(),
                        style: pw.TextStyle(font: ttfBold ?? ttfReg, fontSize: smallSize, color: PdfColors.white),
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Divider(thickness: 0.5),
              pw.SizedBox(height: 6),
              pw.Center(child: pw.Text('Terima kasih', style: tReg(smallSize))),
            ],
          );

          return pw.Center(
            child: pw.Container(width: contentWidth, child: content),
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    final list = _services();
    final order = widget.order;

    return Scaffold(
      backgroundColor: const Color(0xFFF7FBFF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00AEEF),
        title: Text('Struk Pembayaran', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF00AEEF), width: 1.6),
            ),
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(child: Text(businessName.toUpperCase(), style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700))),
                const SizedBox(height: 8),
                Text((order['nama'] ?? '').toString(), style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text((order['noTelp'] ?? '').toString(), style: GoogleFonts.poppins(fontSize: 13, color: Colors.black54)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Masuk', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text((order['tanggalMasuk'] ?? '').toString(), style: GoogleFonts.poppins(fontSize: 12)),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text('Ambil', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text((order['tanggalPengambilan'] ?? '').toString(), style: GoogleFonts.poppins(fontSize: 12)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(height: 1, color: Colors.blue.shade100),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(flex: 8, child: Text('Item', style: GoogleFonts.poppins(fontWeight: FontWeight.w700))),
                    Container(width: 40, alignment: Alignment.center, child: Text('Qty', style: GoogleFonts.poppins(fontWeight: FontWeight.w700))),
                    Container(width: 100, alignment: Alignment.centerRight, child: Text('Total', style: GoogleFonts.poppins(fontWeight: FontWeight.w700))),
                  ],
                ),
                const SizedBox(height: 8),
                ...list.map((e) {
                  final price = _priceFor(e.key).toInt();
                  final sub = (price * e.value).toInt();
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(e.key, style: GoogleFonts.poppins()),
                              const SizedBox(height: 2),
                              Text('Rp ${_formatRupiah(price)}', style: GoogleFonts.poppins(fontSize: 12, color: Colors.black54)),
                            ],
                          ),
                        ),
                        Container(width: 40, alignment: Alignment.center, child: Text('x${e.value}', style: GoogleFonts.poppins())),
                        const SizedBox(width: 8),
                        Container(width: 100, alignment: Alignment.centerRight, child: Text('Rp ${_formatRupiah(sub)}', style: GoogleFonts.poppins(fontWeight: FontWeight.w700))),
                      ],
                    ),
                  );
                }).toList(),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text('Subtotal', style: GoogleFonts.poppins(fontSize: 14)),
                    Text('Rp ${_formatRupiah((order['total'] ?? 0).toInt())}', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text('Pembayaran', style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: (order['statusPembayaran'] ?? '').toString().toLowerCase() == 'lunas'
                            ? Colors.green
                            : Colors.red,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text((order['statusPembayaran'] ?? '-').toString(), style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Center(
            child: ElevatedButton.icon(
              onPressed: _printPDF,
              icon: const Icon(Icons.print),
              label: Text('Print PDF', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00AEEF),
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
