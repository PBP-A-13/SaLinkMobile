import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../theme/salink_colors.dart';
import 'login_page.dart';
import 'package:salink_mobile/widgets/left_drawer.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final AuthService _authService = AuthService();

  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _usernameError;
  String? _emailError;
  List<String> _passwordErrors = [];
  String? _confirmPasswordError;

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Validasi username sesuai aturan Django
  String? _validateUsername(String username) {
    if (username.isEmpty) {
      return 'This field is required.';
    }

    if (username.length > 150) {
      return 'Ensure this field has no more than 150 characters.';
    }

    final validUsername = RegExp(r'^[\w.@+-]+$');

    if (!validUsername.hasMatch(username)) {
      return 'Enter a valid username. This value may contain only letters, numbers, and @/./+/-/_ characters.';
    }

    return null;
  }

  // Menghapus error ketika pengguna mulai memperbaiki input
  void _clearUsernameError() {
    if (_usernameError != null) {
      setState(() => _usernameError = null);
    }
  }

  void _clearEmailError() {
    if (_emailError != null) {
      setState(() => _emailError = null);
    }
  }

  void _clearPasswordErrors() {
    if (_passwordErrors.isNotEmpty) {
      setState(() => _passwordErrors = []);
    }
  }

  void _clearConfirmPasswordError() {
    if (_confirmPasswordError != null) {
      setState(() => _confirmPasswordError = null);
    }
  }

  // Mengambil error dari response backend Django
  List<String> _getErrorMessages(dynamic errors, String field) {
    if (errors is Map) {
      final messages = errors[field];

      if (messages is List) {
        return messages.map((e) => e.toString()).toList();
      }
    }

    return [];
  }

  Future<void> _register() async {
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    // Reset error sebelumnya
    setState(() {
      _usernameError = null;
      _emailError = null;
      _passwordErrors = [];
      _confirmPasswordError = null;
    });

    // Validasi username
    final usernameError = _validateUsername(username);

    // Validasi email
    String? emailError;
    if (email.isEmpty) {
      emailError = 'This field is required.';
    }

    // Validasi password kosong
    final passwordErrors = <String>[];
    if (password.isEmpty) {
      passwordErrors.add('This field is required.');
    }

    // Validasi konfirmasi password
    String? confirmPasswordError;
    if (confirmPassword.isEmpty) {
      confirmPasswordError = 'This field is required.';
    } else if (password != confirmPassword) {
      confirmPasswordError = 'The two password fields did not match.';
    }

    // Tampilkan seluruh error validasi lokal
    if (usernameError != null ||
        emailError != null ||
        passwordErrors.isNotEmpty ||
        confirmPasswordError != null) {
      setState(() {
        _usernameError = usernameError;
        _emailError = emailError;
        _passwordErrors = passwordErrors;
        _confirmPasswordError = confirmPasswordError;
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _authService.register({
        'username': username,
        'email': email,
        'password': password,
      });

      if (!mounted) return;

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registrasi berhasil! Silakan login.'),
          ),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const LoginPage(),
          ),
        );
      } else {
        // Ambil error dari backend
        final errors = result['errors'];

        final usernameErrors =
            _getErrorMessages(errors, 'username');
        final emailErrors =
            _getErrorMessages(errors, 'email');
        final passwordApiErrors =
            _getErrorMessages(errors, 'password');

        setState(() {
          _usernameError =
              usernameErrors.isNotEmpty ? usernameErrors.join('\n') : null;

          _emailError =
              emailErrors.isNotEmpty ? emailErrors.join('\n') : null;

          _passwordErrors = passwordApiErrors;
        });

        // Jika backend tidak mengembalikan error per field
        if (usernameErrors.isEmpty &&
            emailErrors.isEmpty &&
            passwordApiErrors.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Registrasi gagal: ${result['data']}',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terjadi kesalahan: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Widget _buildInput({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
    String? errorText,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontFamily: 'Anton',
            fontSize: 15,
            color: SaLinkColors.brown,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          onChanged: onChanged,
          style: const TextStyle(
            fontSize: 15,
            color: SaLinkColors.brown,
          ),
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            hintStyle: const TextStyle(
              color: Color(0xFFAD9B85),
              fontSize: 14,
            ),
            prefixIcon: Icon(
              icon,
              color: SaLinkColors.brown,
              size: 20,
            ),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: SaLinkColors.brown,
                width: 1.2,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: SaLinkColors.orange,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHelpText(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          color: SaLinkColors.orange,
          height: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SaLinkColors.cream,
      drawer: const LeftDrawer(),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: SaLinkColors.brown,
        foregroundColor: SaLinkColors.yellow,
        elevation: 0,
        leading: Builder(
          builder: (context) {
            return IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () {
                Scaffold.of(context).openDrawer();
              },
            );
          },
        ),
        title: const Text(
          'SaLink',
          style: TextStyle(
            fontFamily: 'Anton',
            fontSize: 25,
            color: SaLinkColors.yellow,
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 700;

          return Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isWide ? 32 : 20,
                vertical: 36,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 580),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF6DC),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: SaLinkColors.brown,
                      width: 1.5,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: SaLinkColors.brown,
                        offset: Offset(8, 9),
                      ),
                    ],
                  ),
                  padding: EdgeInsets.all(isWide ? 30 : 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'AKUN BARU',
                        style: TextStyle(
                          fontFamily: 'Anton',
                          fontSize: 14,
                          color: SaLinkColors.orange,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Gabung ke SaLink',
                        style: TextStyle(
                          fontFamily: 'Anton',
                          fontSize: 32,
                          color: SaLinkColors.brown,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Bergabung dengan komunitas SaLink!',
                        style: TextStyle(
                          fontSize: 15,
                          color: SaLinkColors.orange,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Username
                      _buildInput(
                        label: 'Username',
                        hint: 'Username',
                        controller: _usernameController,
                        icon: Icons.person_outline,
                        errorText: _usernameError,
                        onChanged: (_) => _clearUsernameError(),
                      ),

                      _buildHelpText(
                        'Required. 150 characters or fewer. '
                        'Letters, digits and @/./+/-/_ only.',
                      ),

                      const SizedBox(height: 20),

                      // Email
                      _buildInput(
                        label: 'Email',
                        hint: 'nama@kampus.ac.id',
                        controller: _emailController,
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        errorText: _emailError,
                        onChanged: (_) => _clearEmailError(),
                      ),

                      const SizedBox(height: 20),

                      // Password
                      _buildInput(
                        label: 'Password',
                        hint: 'Minimal 8 karakter',
                        controller: _passwordController,
                        icon: Icons.lock_outline,
                        obscureText: _obscurePassword,
                        errorText: _passwordErrors.isEmpty
                            ? null
                            : _passwordErrors.join('\n'),
                        onChanged: (_) => _clearPasswordErrors(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: SaLinkColors.brown,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),

                      const SizedBox(height: 20),

                      const Text(
                        '• Your password can’t be too similar to your other personal information.\n'
                        '• Your password must contain at least 8 characters.\n'
                        '• Your password can’t be a commonly used password.\n'
                        '• Your password can’t be entirely numeric.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFFB3261E),
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Konfirmasi Password
                      _buildInput(
                        label: 'Konfirmasi Password',
                        hint: 'Ulangi password',
                        controller: _confirmPasswordController,
                        icon: Icons.lock_outline,
                        obscureText: _obscureConfirmPassword,
                        errorText: _confirmPasswordError,
                        onChanged: (_) =>
                            _clearConfirmPasswordError(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: SaLinkColors.brown,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureConfirmPassword =
                                  !_obscureConfirmPassword;
                            });
                          },
                        ),
                      ),

                      const SizedBox(height: 28),

                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _register,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SaLinkColors.brown,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: const StadiumBorder(),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    SizedBox(width: 12),
                                    Text(
                                      'BUAT AKUN',
                                      style: TextStyle(
                                        fontFamily: 'Anton',
                                        fontSize: 16,
                                      ),
                                    ),
                                    Icon(Icons.arrow_forward),
                                  ],
                                ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      Center(
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          children: [
                            const Text(
                              'Sudah punya akun? ',
                              style: TextStyle(
                                color: SaLinkColors.orange,
                                fontSize: 14,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const LoginPage(),
                                  ),
                                );
                              },
                              child: const Text(
                                'Masuk',
                                style: TextStyle(
                                  color: SaLinkColors.orange,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
