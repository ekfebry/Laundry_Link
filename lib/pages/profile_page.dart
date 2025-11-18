// profile_page.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({Key? key}) : super(key: key);

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // SharedPreferences keys
  static const _keyUsers = 'users';
  static const _keyCurrentEmail = 'current_user_email';
  static const _keyCurrentName = 'current_user_name';
  static const _keyProfileImage = 'profile_image_path';

  String _nama = 'Nama Pengguna';
  String _telp = '';
  String _alamat = '';
  String? _profileImagePath;
  bool _loading = true;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();

    String? nameFromPrefs = prefs.getString(_keyCurrentName);
    final currentEmail = prefs.getString(_keyCurrentEmail);
    _profileImagePath = prefs.getString(_keyProfileImage);

    if (currentEmail != null && currentEmail.trim().isNotEmpty) {
      final list = prefs.getStringList(_keyUsers) ?? <String>[];
      try {
        for (final s in list.reversed) {
          final m = jsonDecode(s) as Map<String, dynamic>;
          final email = (m['email'] ?? '').toString().toLowerCase();
          if (email == currentEmail.toLowerCase()) {
            nameFromPrefs = (m['name'] ?? '').toString();
            _telp = (m['phone'] ?? '').toString();
            _alamat = (m['alamat'] ?? '').toString();
            if ((m['profile_image'] ?? '').toString().isNotEmpty) {
              _profileImagePath = (m['profile_image'] ?? '').toString();
            }
            break;
          }
        }
      } catch (_) {
        // ignore parse errors
      }
    }

    if ((nameFromPrefs == null || nameFromPrefs.trim().isEmpty)) {
      nameFromPrefs = prefs.getString(_keyCurrentName);
    }

    if ((nameFromPrefs == null || nameFromPrefs.trim().isEmpty)) {
      final list = prefs.getStringList(_keyUsers) ?? <String>[];
      if (list.isNotEmpty) {
        try {
          final last = jsonDecode(list.last) as Map<String, dynamic>;
          nameFromPrefs = (last['name'] ?? '').toString();
          _telp = (last['phone'] ?? '').toString();
          _alamat = (last['alamat'] ?? '').toString();
          if ((last['profile_image'] ?? '').toString().isNotEmpty) {
            _profileImagePath = (last['profile_image'] ?? '').toString();
          }
        } catch (_) {
          nameFromPrefs = 'Nama Pengguna';
        }
      } else {
        nameFromPrefs = 'Nama Pengguna';
      }
    }

    setState(() {
      _nama = nameFromPrefs ?? 'Nama Pengguna';
      _loading = false;
    });
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Logout', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        content: Text('Yakin ingin logout?', style: GoogleFonts.poppins()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text('Logout', style: TextStyle(color: Colors.red.shade700))),
        ],
      ),
    );

    if (confirm != true) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyCurrentEmail);
    await prefs.remove(_keyCurrentName);

    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<void> _openEdit() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProfileEditPage(currentName: _nama)),
    );

    if (changed == true) {
      await _loadProfile();
    }
  }

  Widget _buildMenuTile({required IconData icon, required String title, VoidCallback? onTap}) {
    return Column(
      children: [
        ListTile(
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: const Color(0xFF00AEEF)),
          ),
          title: Text(title, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600)),
          trailing: const Icon(Icons.chevron_right, color: Colors.black45),
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        ),
        const Divider(height: 1, indent: 80),
      ],
    );
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (picked == null) return;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyProfileImage, picked.path);

      final currentEmail = prefs.getString(_keyCurrentEmail);
      if (currentEmail != null && currentEmail.trim().isNotEmpty) {
        final list = prefs.getStringList(_keyUsers) ?? <String>[];
        final List<String> updated = [];
        for (final s in list) {
          try {
            final Map<String, dynamic> m = jsonDecode(s);
            if ((m['email'] ?? '').toString().toLowerCase() == currentEmail.toLowerCase()) {
              m['profile_image'] = picked.path;
              updated.add(jsonEncode(m));
            } else {
              updated.add(s);
            }
          } catch (_) {
            updated.add(s);
          }
        }
        await prefs.setStringList(_keyUsers, updated);
      }

      if (mounted) {
        setState(() {
          _profileImagePath = picked.path;
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Foto profil diperbarui', style: GoogleFonts.poppins())));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memilih gambar', style: GoogleFonts.poppins())));
      }
    }
  }

  Widget _buildAvatar(double radius) {
    final outerRadius = radius;
    final innerRadius = radius - 4;
    Widget avatarChild;

    if (_profileImagePath != null && _profileImagePath!.trim().isNotEmpty && File(_profileImagePath!).existsSync()) {
      avatarChild = ClipRRect(
        borderRadius: BorderRadius.circular(innerRadius),
        child: Image.file(
          File(_profileImagePath!),
          width: innerRadius * 2,
          height: innerRadius * 2,
          fit: BoxFit.cover,
        ),
      );
    } else {
      avatarChild = Container(
        width: innerRadius * 2,
        height: innerRadius * 2,
        decoration: BoxDecoration(
          color: const Color(0xFF00AEEF),
          borderRadius: BorderRadius.circular(innerRadius),
        ),
        child: const Icon(Icons.person, color: Colors.white, size: 40),
      );
    }

    return CircleAvatar(
      radius: outerRadius,
      backgroundColor: Colors.white,
      child: CircleAvatar(radius: innerRadius, backgroundColor: Colors.transparent, child: avatarChild),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F9FB),
      appBar: AppBar(
        // Hapus back arrow, title, dan leading agar header yang terlihat hanya flexibleSpace
        automaticallyImplyLeading: false,
        leading: const SizedBox.shrink(),
        title: const SizedBox.shrink(),

        backgroundColor: const Color(0xFF00AEEF),
        elevation: 0,
        toolbarHeight: 200,
        flexibleSpace: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 170,
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    // Avatar lingkaran besar (tidak ada logo atau teks nama usaha)
                    Positioned(
                      top: 8,
                      child: CircleAvatar(
                        radius: 55,
                        backgroundColor: Colors.white,
                        child: CircleAvatar(
                          radius: 51,
                          backgroundColor: const Color(0xFF00AEEF),
                          backgroundImage: (_profileImagePath != null &&
                                  _profileImagePath!.trim().isNotEmpty &&
                                  File(_profileImagePath!).existsSync())
                              ? FileImage(File(_profileImagePath!))
                              : null,
                          child: (_profileImagePath == null ||
                                  _profileImagePath!.trim().isEmpty ||
                                  !File(_profileImagePath!).existsSync())
                              ? const Icon(Icons.person, size: 48, color: Colors.white)
                              : null,
                        ),
                      ),
                    ),

                    // Tombol edit di pojok kanan-bawah avatar
                    Positioned(
                      top: 8 + 55 - 18,
                      right: MediaQuery.of(context).size.width / 2 - 55 - 16,
                      child: GestureDetector(
                        onTap: _pickImageFromGallery,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 5)],
                          ),
                          child: const Icon(Icons.edit, color: Color(0xFF00AEEF), size: 20),
                        ),
                      ),
                    ),

                    // Nama pengguna saja (tidak menampilkan nama usaha)
                    Positioned(
                      top: 130,
                      child: Text(
                        _nama,
                        style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  const SizedBox(height: 8),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 3))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            child: Text('Setting', style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700)),
                          ),

                          _buildMenuTile(icon: Icons.account_circle_outlined, title: 'My Profile', onTap: _openEdit),

                          _buildMenuTile(icon: Icons.language_outlined, title: 'Change Language', onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Change Language tapped', style: GoogleFonts.poppins())));
                          }),

                          _buildMenuTile(icon: Icons.headset_mic_outlined, title: 'Help Center', onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Help Center tapped', style: GoogleFonts.poppins())));
                          }),

                          _buildMenuTile(icon: Icons.settings_outlined, title: 'Setting', onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Setting tapped', style: GoogleFonts.poppins())));
                          }),

                          _buildMenuTile(icon: Icons.feedback_outlined, title: 'Share Feedback', onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Share Feedback tapped', style: GoogleFonts.poppins())));
                          }),

                          const SizedBox(height: 15,),

                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                            child: SizedBox(
                              height: 48,
                              child: ElevatedButton(
                                onPressed: _logout,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  elevation: 2,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.logout, color: const Color(0xFF00AEEF)),
                                    const SizedBox(width: 10),
                                    Text('Logout', style: GoogleFonts.poppins(color: const Color(0xFF00AEEF), fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),
                ],
              ),
      ),
    );
  }
}

class ProfileEditPage extends StatefulWidget {
  final String currentName;
  const ProfileEditPage({Key? key, required this.currentName}) : super(key: key);

  @override
  State<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends State<ProfileEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtl;

  @override
  void initState() {
    super.initState();
    _nameCtl = TextEditingController(text: widget.currentName == 'Nama Pengguna' ? '' : widget.currentName);
  }

  @override
  void dispose() {
    _nameCtl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ProfilePageState._keyCurrentName, _nameCtl.text.trim());

    final currentEmail = prefs.getString(_ProfilePageState._keyCurrentEmail);
    if (currentEmail != null && currentEmail.trim().isNotEmpty) {
      final list = prefs.getStringList(_ProfilePageState._keyUsers) ?? <String>[];
      final List<String> updated = [];
      for (final s in list) {
        try {
          final Map<String, dynamic> m = jsonDecode(s);
          if ((m['email'] ?? '').toString().toLowerCase() == currentEmail.toLowerCase()) {
            m['name'] = _nameCtl.text.trim();
            updated.add(jsonEncode(m));
          } else {
            updated.add(s);
          }
        } catch (_) {
          updated.add(s);
        }
      }
      await prefs.setStringList(_ProfilePageState._keyUsers, updated);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Profil tersimpan', style: GoogleFonts.poppins())));
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Edit Profile', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        backgroundColor: const Color(0xFF00AEEF),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextFormField(
                controller: _nameCtl,
                decoration: InputDecoration(labelText: 'Nama', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama tidak boleh kosong' : null,
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00AEEF), padding: const EdgeInsets.symmetric(vertical: 14)),
                child: Text('Simpan', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
