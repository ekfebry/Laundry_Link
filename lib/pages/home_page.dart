// lib/pages/home_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_state.dart'; // memakai AppState.valueNotifier
import 'profile_page.dart';
import 'service_data.dart';
import 'order_page.dart';
import 'order_tersimpan.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String namaUsaha = "Nama Usaha";

  @override
  void initState() {
    super.initState();
    _loadNamaUsaha();
  }

  Future<void> _loadNamaUsaha() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString('current_user_nama_usaha');

    if (!mounted) return;
    setState(() {
      namaUsaha = (stored != null && stored.trim().isNotEmpty) ? stored : "Nama Usaha";
    });
  }

  @override
  Widget build(BuildContext context) {
    // pages dibuat di build agar selalu memakai nilai namaUsaha terbaru
    final pages = <Widget>[
      _buildHomeTab(),
      OrderPage(namaUsaha: namaUsaha, useScaffoldBars: false),
      const OrderTersimpan(),
      const ProfilePage(),
    ];

    return ValueListenableBuilder<int>(
      valueListenable: AppState.selectedTab,
      builder: (context, selectedIndex, _) {
        // Jika index == 3 (Profile tab) -> sembunyikan appBar di Scaffold
        final bool showAppBar = selectedIndex != 3;

        return Scaffold(
          appBar: showAppBar
              ? AppBar(
                  backgroundColor: const Color(0xFF00AEEF),
                  title: Row(
                    children: [
                      const CircleAvatar(
                        radius: 20,
                        backgroundImage: AssetImage('assets/images/arfala_logo.png'),
                        backgroundColor: Colors.white,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          namaUsaha,
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                )
              : null,
          body: IndexedStack(
            index: selectedIndex,
            children: pages,
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: selectedIndex,
            onTap: (i) {
              AppState.setTab(i);
              // update nama usaha saat pindah ke profile agar header profile dapat data terbaru
              if (i == 3) _loadNamaUsaha();
            },
            selectedItemColor: const Color(0xFF00AEEF),
            unselectedItemColor: Colors.grey,
            type: BottomNavigationBarType.fixed,
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
              BottomNavigationBarItem(icon: Icon(Icons.shopping_bag), label: "Order"),
              BottomNavigationBarItem(icon: Icon(Icons.bookmark), label: "Tersimpan"),
              BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
            ],
          ),
        );
      },
    );
  }

  // ========================= HOME TAB =========================
  Widget _buildHomeTab() {
    final layananPerKg = ServiceData.layananPerKg;
    final layananPerPcs = ServiceData.layananPerPcs;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Informasi Layanan Per Kg",
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF2E3192),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: layananPerKg.length,
              itemBuilder: (context, index) {
                final item = layananPerKg[index];
                return Container(
                  width: 150,
                  margin: const EdgeInsets.only(right: 12),
                  child: Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    elevation: 4,
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                          child: Image.asset(
                            item["gambar"]!,
                            height: 100,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item["nama"]!,
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        Text(
                          item["harga"]!,
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF2E3192),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "Informasi Layanan Per Pcs",
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF2E3192),
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.9,
            ),
            itemCount: layananPerPcs.length,
            itemBuilder: (context, index) {
              final item = layananPerPcs[index];
              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 4,
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                      child: Image.asset(
                        item["gambar"]!,
                        height: 100,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item["nama"]!,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    Text(
                      item["harga"]!,
                      style: GoogleFonts.poppins(
                        color: const Color(0xFF2E3192),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
