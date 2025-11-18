// lib/pages/register_page.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kasir_laundry/pages/login_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController nameController;
  late final TextEditingController businessNameController; // Nama Usaha
  late final TextEditingController phoneController;
  late final TextEditingController emailController;
  late final TextEditingController passwordController;

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController();
    businessNameController = TextEditingController();
    phoneController = TextEditingController();
    emailController = TextEditingController();
    passwordController = TextEditingController();
  }

  @override
  void dispose() {
    nameController.dispose();
    businessNameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  String? _validateNotEmpty(String? v, String label) {
    if (v == null || v.trim().isEmpty) return '$label wajib diisi';
    return null;
  }

  String? _validateEmail(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
    final pattern = RegExp(r'^[^@]+@[^@]+\.[^@]+');
    if (!pattern.hasMatch(v.trim())) return 'Format email tidak valid';
    return null;
  }

  Future<void> _onRegister() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();

      // Ambil list user yang ada (list of JSON strings)
      final existingList = prefs.getStringList('users') ?? <String>[];

      // decode ke List<Map>
      final users = <Map<String, dynamic>>[];
      for (final raw in existingList) {
        try {
          final dec = jsonDecode(raw);
          if (dec is Map<String, dynamic>) {
            users.add(dec);
          }
        } catch (_) {
          // skip invalid entry
        }
      }

      final emailInput = emailController.text.trim();
      final email = emailInput.toLowerCase();

      // cek duplikat email (case-insensitive)
      final already = users.any((u) {
        final ue = (u['email'] ?? u['user'] ?? u['username'] ?? '').toString().toLowerCase();
        return ue == email;
      });

      if (already) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Email sudah terdaftar. Silakan login atau gunakan email lain.', style: GoogleFonts.poppins()),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
        return;
      }

      // buat objek user sederhana
      final newUser = <String, dynamic>{
        'name': nameController.text.trim(),
        'email': email,
        'password': passwordController.text, // NOTE: plain text; untuk produksi gunakan backend/auth
        'nama_usaha': businessNameController.text.trim(),
        'phone': phoneController.text.trim(),
        'created_at': DateTime.now().toIso8601String(),
      };

      users.add(newUser);

      // encode kembali ke List<String>
      final encoded = users.map((u) => jsonEncode(u)).toList();
      await prefs.setStringList('users', encoded);

      // optional: simpan juga sebagai "single user" current_user_* agar login lebih mulus
      await prefs.setString('current_user_email', email);
      await prefs.setString('current_user_nama_usaha', businessNameController.text.trim());

      // debug print (hapus jika tidak perlu)
      // ignore: avoid_print
      print('[Register] registered user: $email, total users: ${users.length}');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pendaftaran berhasil! Silakan login.', style: GoogleFonts.poppins()),
          backgroundColor: Colors.green,
        ),
      );

      // sedikit delay agar pesan terbaca
      await Future.delayed(const Duration(milliseconds: 600));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    } catch (e, st) {
      // ignore: avoid_print
      print('[Register] error: $e\n$st');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Terjadi kesalahan: $e', style: GoogleFonts.poppins()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _buildDecoration(String label, {Widget? prefix, Widget? suffix}) {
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
          // Vektor kanan atas
          Positioned(
            top: 0,
            right: 0,
            child: Image.asset(
              'assets/images/vatas.png',
              width: 155,
              fit: BoxFit.cover,
            ),
          ),

          // Vektor kiri bawah
          Positioned(
            bottom: 0,
            left: 0,
            child: Image.asset(
              'assets/images/vbawah.png',
              width: 200,
              fit: BoxFit.cover,
            ),
          ),

          // Bar biru atas
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 40,
              color: const Color(0xFF00AEEF),
            ),
          ),

          // Konten utama
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 60),
                    Text(
                      "Register",
                      style: GoogleFonts.poppins(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF2E3192),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Nama Lengkap
                    TextFormField(
                      controller: nameController,
                      validator: (v) => _validateNotEmpty(v, 'Nama Lengkap'),
                      decoration: _buildDecoration("Nama Lengkap", prefix: const Icon(Icons.person_outline)),
                    ),
                    const SizedBox(height: 16),

                    // Nama Usaha
                    TextFormField(
                      controller: businessNameController,
                      validator: (v) => _validateNotEmpty(v, 'Nama Usaha'),
                      decoration: _buildDecoration("Nama Usaha", prefix: const Icon(Icons.storefront_outlined)),
                    ),
                    const SizedBox(height: 16),

                    // Nomor Telepon
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      validator: (v) => _validateNotEmpty(v, 'Nomor Telepon'),
                      decoration: _buildDecoration("Nomor Telepon", prefix: const Icon(Icons.phone)),
                    ),
                    const SizedBox(height: 16),

                    // Email
                    TextFormField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      validator: _validateEmail,
                      decoration: _buildDecoration("Email", prefix: const Icon(Icons.email_outlined)),
                    ),
                    const SizedBox(height: 16),

                    // Password
                    TextFormField(
                      controller: passwordController,
                      obscureText: _obscurePassword,
                      validator: (v) => _validateNotEmpty(v, 'Password'),
                      decoration: _buildDecoration(
                        "Password",
                        prefix: const Icon(Icons.lock_outline),
                        suffix: IconButton(
                          icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Tombol Register
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _onRegister,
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
                                      Text("Mendaftarkan...", style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                                    ],
                                  )
                                : Text(
                                    "Register",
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

                    // Login link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text("Sudah punya akun? ", style: GoogleFonts.poppins(fontSize: 13)),
                        GestureDetector(
                          onTap: () {
                            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
                          },
                          child: Text(
                            "Login",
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
          ),
        ],
      ),
    );
  }
}
