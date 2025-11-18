// lib/pages/login_page.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kasir_laundry/pages/register_page.dart';
import 'package:kasir_laundry/pages/home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  /// Cari value string pada map dengan beberapa kemungkinan key
  String _readStringFromMap(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      if (m.containsKey(k) && m[k] != null) {
        return m[k].toString();
      }
    }
    return '';
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();

    final emailInput = emailController.text.trim();
    final email = emailInput.toLowerCase();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email dan password tidak boleh kosong!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();

      // debug: lihat apa yang tersimpan (hapus jika tidak perlu)
      // ignore: avoid_print
      print('[Login] prefs keys: ${prefs.getKeys().toList()}');

      // 1) Cek daftar users (multi-user) jika ada
      final usersList = prefs.getStringList('users');
      if (usersList != null && usersList.isNotEmpty) {
        // parse tiap entri menjadi Map jika memungkinkan, jika tidak, skip
        final List<Map<String, dynamic>> users = [];
        for (final raw in usersList) {
          try {
            final dec = jsonDecode(raw);
            if (dec is Map<String, dynamic>) {
              users.add(dec);
            } else {
              // jika array atau bukan map, skip
            }
          } catch (_) {
            // skip non-json entries
          }
        }

        // toleran terhadap nama field yang berbeda
        final emailKeys = ['email', 'emailAddress', 'user', 'username', 'user_email'];
        final passKeys = ['password', 'pass', 'pwd'];

        Map<String, dynamic>? matched;
        for (final u in users) {
          final uEmail = _readStringFromMap(u, emailKeys).toLowerCase().trim();
          final uPass = _readStringFromMap(u, passKeys).trim();
          if (uEmail.isNotEmpty && uEmail == email && uPass == password) {
            matched = u;
            break;
          }
        }

        if (matched != null) {
          // simpan user yang sedang login agar halaman lain bisa pakai
          final savedEmail = _readStringFromMap(matched, emailKeys);
          final savedNamaUsaha = _readStringFromMap(matched, ['nama_usaha', 'business', 'namaUsaha', 'nama_usaha']);
          await prefs.setString('current_user_email', savedEmail);
          await prefs.setString('current_user_nama_usaha', savedNamaUsaha);

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Login berhasil!'), backgroundColor: Colors.green),
          );
          if (!mounted) return;
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomePage()));
          return;
        }
        // jika tidak cocok, lanjut ke fallback
      }

      // 2) Fallback: periksa format lama single user di keys 'email'/'password'
      // support berbagai nama key
      final fallbackEmailKeys = ['email', 'username', 'user', 'user_email'];
      final fallbackPassKeys = ['password', 'pass', 'pwd'];

      // Baca single-user style: coba beberapa kemungkinan string keys
      String savedEmail = '';
      String savedPassword = '';
      for (final k in fallbackEmailKeys) {
        final v = prefs.getString(k);
        if (v != null && v.trim().isNotEmpty) {
          savedEmail = v;
          break;
        }
      }
      for (final k in fallbackPassKeys) {
        final v = prefs.getString(k);
        if (v != null && v.trim().isNotEmpty) {
          savedPassword = v;
          break;
        }
      }

      // Jika ada single-user entry, cocokkan (case-insensitive untuk email)
      if (savedEmail.isNotEmpty && savedPassword.isNotEmpty) {
        if (email == savedEmail.toLowerCase().trim() && password == savedPassword) {
          final namaUsaha = prefs.getString('nama_usaha') ?? prefs.getString('business') ?? '';
          await prefs.setString('current_user_email', savedEmail);
          await prefs.setString('current_user_nama_usaha', namaUsaha);

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Login berhasil!'), backgroundColor: Colors.green),
          );
          if (!mounted) return;
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomePage()));
          return;
        }
      }

      // 3) Tidak ditemukan / login gagal
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email atau password salah!'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e, st) {
      // debug print error (hilangkan di produksi bila perlu)
      // ignore: avoid_print
      print('[Login] error: $e\n$st');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _inputDecoration(String label, {Widget? prefix, Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.poppins(color: Colors.grey),
      prefixIcon: prefix,
      suffixIcon: suffix,
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFF00AEEF)),
        borderRadius: BorderRadius.circular(10),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFF2E3192)),
        borderRadius: BorderRadius.circular(10),
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 🔵 Vektor kanan atas
          Positioned(
            top: 0,
            right: 0,
            child: Image.asset(
              'assets/images/vatas.png',
              width: 180,
              fit: BoxFit.cover,
            ),
          ),

          // 🔵 Vektor kiri bawah
          Positioned(
            bottom: 0,
            left: 0,
            child: Image.asset(
              'assets/images/vbawah.png',
              width: 200,
              fit: BoxFit.cover,
            ),
          ),

          // 🟦 Bar biru di atas
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 40,
              color: const Color(0xFF00AEEF),
            ),
          ),

          // ✨ Konten utama
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 60),

                  // Judul
                  Text(
                    "Login",
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF2E3192),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // 📧 Input Email
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _inputDecoration("Email", prefix: const Icon(Icons.email_outlined)),
                  ),
                  const SizedBox(height: 16),

                  // 🔒 Input Password
                  TextField(
                    controller: passwordController,
                    obscureText: _obscurePassword,
                    decoration: _inputDecoration(
                      "Password",
                      prefix: const Icon(Icons.lock_outline),
                      suffix: IconButton(
                        icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // 🔗 Forgot Password
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {},
                      child: Text(
                        "Forgot Password?",
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF2E3192),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 🔘 Tombol Login (gradient)
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _login,
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Ink(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF00AEEF), Color(0xFF2E3192)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: BorderRadius.all(Radius.circular(10)),
                        ),
                        child: Center(
                          child: _isLoading
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)),
                                    ),
                                    const SizedBox(width: 12),
                                    Text("Memproses...", style: GoogleFonts.poppins(color: Colors.white)),
                                  ],
                                )
                              : Text(
                                  "Login",
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 📝 Register Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Belum punya akun? ",
                        style: GoogleFonts.poppins(fontSize: 13),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => const RegisterPage()));
                        },
                        child: Text(
                          "Register",
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF2E3192),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
