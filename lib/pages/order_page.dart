import 'package:flutter/material.dart';
import 'service_data.dart';
import 'confirm_order_page.dart';

class OrderPage extends StatefulWidget {
  final String namaUsaha;
  final bool useScaffoldBars; // jika false -> embedded di HomePage (tanpa AppBar/bottom nav ganda)

  const OrderPage({
    super.key,
    required this.namaUsaha,
    this.useScaffoldBars = true,
  });

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  final Map<String, int> _itemCount = {};
  double _totalHarga = 0;

  @override
  void initState() {
    super.initState();
    for (var item in ServiceData.layananPerKg + ServiceData.layananPerPcs) {
      _itemCount[item['nama']!] = 0;
    }
  }

  /// Return map of selected items (nama -> qty) where qty > 0
  Map<String, int> get _selectedItems =>
      Map.fromEntries(_itemCount.entries.where((e) => e.value > 0));

  void _updateTotal() {
    double total = 0;
    for (var item in ServiceData.layananPerKg + ServiceData.layananPerPcs) {
      final nama = item['nama']!;
      final qty = _itemCount[nama] ?? 0;
      if (qty > 0) {
        final harga = double.tryParse(item['harga']!.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        total += harga * qty;
      }
    }
    setState(() {
      _totalHarga = total;
    });
  }

  void _increment(String nama) {
    setState(() => _itemCount[nama] = (_itemCount[nama] ?? 0) + 1);
    _updateTotal();
  }

  void _decrement(String nama) {
    setState(() {
      if ((_itemCount[nama] ?? 0) > 0) _itemCount[nama] = _itemCount[nama]! - 1;
    });
    _updateTotal();
  }

  String _formatRupiah(int angka) {
    final s = angka.toString();
    return s.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.');
  }

  Widget _buildConfirmPanel(BuildContext context) {
    final selected = _selectedItems;
    final distinctCount = selected.length;
    return Material(
      borderRadius: BorderRadius.circular(12),
      elevation: 8,
      child: Container(
        decoration: BoxDecoration(color: const Color(0xFF00AEEF), borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Left: details of selected services (chips)
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                // If none (should not show panel), show placeholder; otherwise show summary/chips
                if (distinctCount == 0)
                  Text("Item", style: const TextStyle(color: Colors.white, fontSize: 14))
                else
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text("${distinctCount} layanan dipilih", style: const TextStyle(color: Colors.white, fontSize: 14)),
                    const SizedBox(height: 6),
                    // show chips of layanan x qty — scrollable if banyak
                    SizedBox(
                      height: 30,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: selected.entries.map((e) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Center(
                                  child: Text(
                                "${e.key} × ${e.value}",
                                style: const TextStyle(color: Colors.white, fontSize: 12),
                              )),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ]),
                const SizedBox(height: 6),
                Text("Rp ${_formatRupiah(_totalHarga.toInt())}", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ]),
            ),

            // Right: tombol Konfirmasi
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF00AEEF),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                if (_totalHarga <= 0) return;
                // Kirim selected items map dan total ke ConfirmOrderPage
                final confirmed = await Navigator.push<bool?>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ConfirmOrderPage(
                      selectedItems: _selectedItems,
                      totalHarga: _totalHarga,
                    ),
                  ),
                );

                // Jika halaman konfirmasi mengembalikan `true` -> reset semua jumlah
                if (confirmed == true) {
                  setState(() {
                    for (var key in _itemCount.keys.toList()) {
                      _itemCount[key] = 0;
                    }
                  });
                  _updateTotal();
                }
              },
              child: const Text("Konfirmasi", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, {required bool embedded}) {
    final allLayanan = ServiceData.layananPerKg + ServiceData.layananPerPcs;

    // posisi panel saat embedded agar tidak menutupi bottom nav HomePage
    final panelBottomPosition = embedded ? (MediaQuery.of(context).padding.bottom + 80.0) : (MediaQuery.of(context).padding.bottom + 14.0);

    return SafeArea(
      top: false,
      bottom: false,
      child: Stack(
        children: [
          Column(
            children: [
              // header image (always shown under AppBar)
              Stack(
                children: [
                  Image.asset('assets/images/mesin_cuci.png', height: 200, width: double.infinity, fit: BoxFit.cover),
                  // back button only for standalone if you need it — embedded should rely on HomePage nav
                  if (widget.useScaffoldBars)
                    Positioned(
                      left: 10,
                      top: 10,
                      child: CircleAvatar(
                        backgroundColor: Colors.white.withOpacity(0.8),
                        child: IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.black87),
                          onPressed: () {
                            if (Navigator.of(context).canPop()) Navigator.of(context).pop();
                          },
                        ),
                      ),
                    ),
                ],
              ),

              // nama usaha
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Align(alignment: Alignment.centerLeft, child: Text(widget.namaUsaha, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF2E3192)))),
              ),
              // list paket
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.only(bottom: widget.useScaffoldBars ? 20 : 160),
                  itemCount: allLayanan.length,
                  itemBuilder: (context, index) {
                    final item = allLayanan[index];
                    final nama = item['nama']!;
                    final harga = item['harga']!;
                    final gambar = item['gambar']!;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 4, spreadRadius: 1)]),
                      child: Row(
                        children: [
                          ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset(gambar, width: 60, height: 60, fit: BoxFit.cover)),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(nama, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)), const SizedBox(height: 4), Text(harga, style: const TextStyle(color: Color(0xFF2E3192), fontWeight: FontWeight.bold))])),
                          Row(children: [
                            IconButton(onPressed: () => _decrement(nama), icon: const Icon(Icons.remove_circle_outline, color: Color(0xFF00AEEF))),
                            Text((_itemCount[nama] ?? 0).toString(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            IconButton(onPressed: () => _increment(nama), icon: const Icon(Icons.add_circle_outline, color: Color(0xFF00AEEF))),
                          ]),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          // floating confirm panel (posisi berbeda jika embedded agar tidak menutupi bottom nav di HomePage)
          if (_totalHarga > 0)
            Positioned(
              left: 16,
              right: 16,
              bottom: widget.useScaffoldBars ? (MediaQuery.of(context).padding.bottom + 14) : panelBottomPosition,
              child: _buildConfirmPanel(context),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Jika standalone (dipanggil sendiri), tampilkan AppBar (tapi TIDAK ada BottomNavigationBar di sini)
    if (widget.useScaffoldBars) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: const Color(0xFF00AEEF),
          title: Row(
            children: [
              const CircleAvatar(radius: 20, backgroundImage: AssetImage('assets/images/arfala_logo.png'), backgroundColor: Colors.white),
              const SizedBox(width: 10),
              Text(widget.namaUsaha, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        body: _buildContent(context, embedded: true),
      );
    }

    // Jika embedded (dipakai sebagai tab di HomePage), kembalikan hanya konten (TIDAK MENAMPILKAN top bar sendiri)
    return Container(color: Colors.white, child: _buildContent(context, embedded: false));
  }
}
