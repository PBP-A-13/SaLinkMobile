import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/auth_service.dart';
import '../../widgets/left_drawer.dart';
import '../../theme/salink_colors.dart';

import 'package:salink_mobile/screens/auth/login_page.dart';
import 'package:salink_mobile/screens/saling_beli/saling_beli_page.dart';
import 'package:salink_mobile/screens/saling_tebeng/saling_tebeng_page.dart';
import 'package:salink_mobile/screens/saling_bagi/saling_bagi_page.dart';
import 'package:salink_mobile/screens/saling_pinjam/saling_pinjam_page.dart';
import 'package:salink_mobile/screens/saling_pinjam/saling_pinjam_form_page.dart';
import 'package:salink_mobile/screens/saling_beli/saling_beli_form_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final AuthService _authService = AuthService();
  final ImagePicker _picker = ImagePicker();

  final _formKey = GlobalKey<FormState>();

  final _usernameController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();

  late Future<Map<String, dynamic>> _profileFuture;

  XFile? _selectedAvatar;
  Uint8List? _avatarBytes;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
  }

  Future<Map<String, dynamic>> _loadProfile() async {
    final profile = await _authService.getProfile();

    _usernameController.text = profile['username'] ?? '';
    _firstNameController.text = profile['first_name'] ?? '';
    _lastNameController.text = profile['last_name'] ?? '';
    _emailController.text = profile['email'] ?? '';

    return profile;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _refreshProfile() async {
    final future = _loadProfile();

    setState(() {
      _profileFuture = future;
    });

    await future;
  }

  Future<void> _pickAvatar() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1000,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();

      setState(() {
        _selectedAvatar = image;
        _avatarBytes = bytes;
      });
    } catch (e) {
      _showMessage('Gagal memilih foto: $e');
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final result = await _authService.updateProfile(
        username: _usernameController.text.trim(),
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        email: _emailController.text.trim(),
        avatar: _selectedAvatar,
      );

      if (result['success'] != true) {
        final data = result['data'];

        throw Exception(
          data is Map
              ? data.entries.map((e) => '${e.key}: ${e.value}').join('\n')
              : 'Gagal memperbarui profil.',
        );
      }

      final updatedProfile = await _authService.getProfile();

      if (!mounted) return;

      setState(() {
        _profileFuture = Future.value(updatedProfile);
        _selectedAvatar = null;
        _avatarBytes = null;
      });

      _showMessage('Profil berhasil diperbarui.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menyimpan profil: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: SaLinkColors.brown),
    );
  }

  String _avatarUrl(Map<String, dynamic> profile) {
    final avatar = profile['avatar'];

    if (avatar == null || avatar.toString().isEmpty) {
      return '';
    }

    final uri = Uri.tryParse(avatar.toString());

    if (uri != null && uri.hasScheme) {
      return avatar.toString();
    }

    return Uri.parse(AuthService.baseUrl).resolve(avatar.toString()).toString();
  }

  Widget _avatar(Map<String, dynamic> profile) {
    if (_avatarBytes != null) {
      return CircleAvatar(
        radius: 43,
        backgroundColor: SaLinkColors.yellow,
        backgroundImage: MemoryImage(_avatarBytes!),
      );
    }

    final url = _avatarUrl(profile);

    if (url.isNotEmpty) {
      return CircleAvatar(
        radius: 43,
        backgroundColor: SaLinkColors.yellow,
        backgroundImage: NetworkImage(url),
        onBackgroundImageError: (_, _) {},
        child: null,
      );
    }

    final username = profile['username'] ?? '';
    final initial = username.isNotEmpty ? username[0].toUpperCase() : '?';

    return CircleAvatar(
      radius: 43,
      backgroundColor: SaLinkColors.yellow,
      child: Text(
        initial,
        style: const TextStyle(
          fontFamily: 'Anton',
          fontSize: 36,
          color: SaLinkColors.brown,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SaLinkColors.creamLight,
      appBar: AppBar(
        title: const Text(
          'Profil Saya',
          style: TextStyle(
            fontFamily: 'Anton',
            color: SaLinkColors.yellow,
            fontSize: 24,
          ),
        ),
        backgroundColor: SaLinkColors.brown,
        foregroundColor: SaLinkColors.yellow,
        elevation: 0,
      ),
      drawer: const LeftDrawer(),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: SaLinkColors.orange),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: SaLinkColors.orange,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Gagal mengambil profil:\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _refreshProfile,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: Text('Data profil tidak tersedia.'));
          }

          final profile = snapshot.data!;

          return RefreshIndicator(
            color: SaLinkColors.orange,
            onRefresh: _refreshProfile,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              children: [
                _buildHeader(profile),
                const SizedBox(height: 30),
                _buildActivitySection(),
                const SizedBox(height: 24),
                _buildProfileForm(),
                const SizedBox(height: 20),
                _buildServicesSection(),
              ],
            ),
          );
        },
      ),
    );
  }

  // HEADER PROFIL
  Widget _buildHeader(Map<String, dynamic> profile) {
    final username = profile['username'] ?? '';
    final email = profile['email'] ?? '';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: SaLinkColors.brown,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          // Avatar pengguna
          _avatar(profile),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Username sebagai judul utama
                Text(
                  username,
                  style: const TextStyle(
                    fontFamily: 'Anton',
                    fontSize: 28,
                    color: SaLinkColors.creamLight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),

                const SizedBox(height: 5),

                // Username dan email dalam satu baris
                Text(
                  '@$username · $email',
                  style: const TextStyle(
                    color: SaLinkColors.creamLight,
                    fontSize: 13,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // JEJAK AKTIVITAS
  Widget _buildActivitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'JEJAK AKTIVITAS',
          style: TextStyle(
            fontFamily: 'Anton',
            color: SaLinkColors.orange,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Ruang gerakmu',
          style: TextStyle(
            fontFamily: 'Anton',
            color: SaLinkColors.brown,
            fontSize: 27,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Terhubung lintas modul',
          style: TextStyle(color: SaLinkColors.orange, fontSize: 13),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 20,
          mainAxisSpacing: 20,
          childAspectRatio: 1.65,
          children: [
            _activityCard(
              title: 'SALING BELI',
              color: SaLinkColors.yellow,
              description: 'Data transaksi belum tersedia',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SalingBeliPage(),
                  ),
                );
              },
            ),
            _activityCard(
              title: 'SALING PINJAM',
              color: SaLinkColors.green,
              description: 'Data barang belum tersedia',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SalingPinjamPage(),
                  ),
                );
              },
            ),
            _activityCard(
              title: 'SALING BAGI',
              color: SaLinkColors.peach,
              description: 'Data makanan belum tersedia',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SalingBagiPage(),
                  ),
                );
              },
            ),
            _activityCard(
              title: 'SALING NEBENG',
              color: SaLinkColors.creamLight,
              description: 'Data perjalanan belum tersedia',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SalingTebengPage(),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _activityCard({
    required String title,
    required Color color,
    required String description,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: SaLinkColors.brown, width: 1.5),
            borderRadius: BorderRadius.circular(17),
            boxShadow: const [
              BoxShadow(color: SaLinkColors.brown, offset: Offset(2, 3)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Anton',
                        color: SaLinkColors.brown,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.north_east,
                    color: SaLinkColors.brown,
                    size: 17,
                  ),
                ],
              ),
              const Text(
                '—',
                style: TextStyle(
                  fontFamily: 'Anton',
                  fontSize: 35,
                  color: SaLinkColors.brown,
                ),
              ),
              Text(
                description,
                style: const TextStyle(color: SaLinkColors.brown, fontSize: 10),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // DETAIL PROFIL
  Widget _buildProfileForm() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: SaLinkColors.creamLight,
        border: Border.all(color: SaLinkColors.brown, width: 1.5),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: SaLinkColors.brown, offset: Offset(3, 4)),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'AKUN',
              style: TextStyle(
                fontFamily: 'Anton',
                color: SaLinkColors.orange,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Detail profil',
              style: TextStyle(
                fontFamily: 'Anton',
                color: SaLinkColors.brown,
                fontSize: 26,
              ),
            ),
            const SizedBox(height: 20),

            _formField(label: 'USERNAME', controller: _usernameController),
            _formField(label: 'FIRST NAME', controller: _firstNameController),
            _formField(label: 'LAST NAME', controller: _lastNameController),
            _formField(
              label: 'EMAIL ADDRESS',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              isEmail: true,
            ),

            const SizedBox(height: 8),
            const Text(
              'AVATAR',
              style: TextStyle(
                fontFamily: 'Anton',
                color: SaLinkColors.brown,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),

            OutlinedButton.icon(
              onPressed: _isSaving ? null : _pickAvatar,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(
                _selectedAvatar == null ? 'Pilih Foto' : 'Foto dipilih',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: SaLinkColors.brown,
                side: const BorderSide(color: SaLinkColors.brown),
              ),
            ),

            if (_avatarBytes != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  _avatarBytes!,
                  height: 110,
                  width: 110,
                  fit: BoxFit.cover,
                ),
              ),
            ],

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: SaLinkColors.brown,
                  foregroundColor: SaLinkColors.creamLight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: SaLinkColors.creamLight,
                          strokeWidth: 2,
                        ),
                      )
                    : const Align(
                        alignment: Alignment.center,
                        child: Text(
                          'Simpan Profil',
                          style: TextStyle(fontFamily: 'Anton', fontSize: 16),
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 28),
            const Divider(color: Color(0xFFD8CBA9)),
            const SizedBox(height: 16),

            const Text(
              'ZONA BAHAYA',
              style: TextStyle(
                fontFamily: 'Anton',
                color: SaLinkColors.red,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'HAPUS AKUN SALINK',
              style: TextStyle(
                fontFamily: 'Anton',
                color: SaLinkColors.brown,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Menghapus akun Anda akan menghapus data profil '
              'secara permanen. Tindakan ini tidak dapat dibatalkan.',
              style: TextStyle(
                color: SaLinkColors.orange,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: _isSaving ? null : _deleteAccount,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Hapus Akun Saya'),
              style: ElevatedButton.styleFrom(
                backgroundColor: SaLinkColors.red,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: SaLinkColors.creamLight,
          title: const Text(
            'Hapus Akun?',
            style: TextStyle(fontFamily: 'Anton', color: SaLinkColors.brown),
          ),
          content: const Text(
            'Apakah kamu yakin ingin menghapus akun SaLink? '
            'Tindakan ini permanen dan tidak dapat dibatalkan.',
            style: TextStyle(color: SaLinkColors.brown),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text(
                'Batal',
                style: TextStyle(color: SaLinkColors.brown),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: SaLinkColors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Ya, Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      final result = await _authService.deleteAccount();

      if (result['success'] != true) {
        throw Exception(result['data']);
      }

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => LoginPage()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage('Gagal menghapus akun: $e');
    }
  }

  Widget _formField({
    required String label,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool isEmail = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Anton',
              color: SaLinkColors.brown,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 7),
          TextFormField(
            controller: controller,
            enabled: !_isSaving,
            keyboardType: keyboardType,
            style: const TextStyle(color: SaLinkColors.brown, fontSize: 14),
            decoration: InputDecoration(
              filled: true,
              fillColor: SaLinkColors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: SaLinkColors.brown),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: SaLinkColors.brown),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: SaLinkColors.orange,
                  width: 2,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return '$label tidak boleh kosong.';
              }

              if (isEmail &&
                  !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                      .hasMatch(value.trim())) {
                return 'Format email tidak valid.';
              }

              return null;
            },
          ),
        ],
      ),
    );
  }

  // SEMUA LAYANAN
  Widget _buildServicesSection() {
    final services = [
      'Jual atau hibahkan barang',
      'Tawarkan barang pinjaman',
      'Jelajahi barang preloved',
      'Tawar atau gabung tebengan',
    ];

    void navigateToService(int index) {
      Widget page;

      switch (index) {
        case 0:
          page = const SalingBeliFormPage();
          break;
        case 1:
          page = const SalingPinjamFormPage();
          break;
        case 2:
          page = const SalingBeliPage();
          break;
        case 3:
          page = const SalingTebengPage();
          break;
        default:
          return;
      }

      Navigator.push(context, MaterialPageRoute(builder: (context) => page));
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: SaLinkColors.cream,
        border: Border.all(color: SaLinkColors.brown, width: 1.5),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: SaLinkColors.brown, offset: Offset(3, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'LANJUTAN',
            style: TextStyle(
              fontFamily: 'Anton',
              color: SaLinkColors.orange,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Semua layanan',
            style: TextStyle(
              fontFamily: 'Anton',
              color: SaLinkColors.brown,
              fontSize: 25,
            ),
          ),
          const SizedBox(height: 12),

          ...List.generate(services.length, (index) {
            return Column(
              children: [
                InkWell(
                  onTap: () => navigateToService(index),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '0${index + 1}',
                          style: const TextStyle(
                            fontFamily: 'Anton',
                            color: SaLinkColors.orange,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            services[index],
                            style: const TextStyle(
                              color: SaLinkColors.brown,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (index != services.length - 1)
                  const Divider(color: Color(0xFFD8CBA9), height: 1),
              ],
            );
          }),
        ],
      ),
    );
  }
}
