import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../inti/tema/design_tokens.dart';
import '../../inti/layanan/layanan_autentikasi.dart';
import '../../inti/l10n/app_l10n.dart';
import '../../komponen/pemilih_bahasa_radio.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isLogin = true;
  bool _loading = false;
  bool _isNavigating = false;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _authService = AuthService();
  StreamSubscription<AuthState>? _authSubscription;
  DateTime? _selectedBirthDate;
  int? _calculatedAge;

  @override
  void initState() {
    super.initState();
    // Dengarkan perubahan autentikasi (termasuk redirect Supabase Google OAuth)
    _authSubscription = _authService.authStateChanges.listen((data) {
      if (data.event == AuthChangeEvent.signedIn && mounted) {
        _checkProfileAndNavigate();
      }
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  int _calculateAge(DateTime birthDate) {
    final today = DateTime.now();
    int age = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  String _formatDate(DateTime date) {
    final months = AppL10n.isEnglish
        ? const [
            'January',
            'February',
            'March',
            'April',
            'May',
            'June',
            'July',
            'August',
            'September',
            'October',
            'November',
            'December'
          ]
        : const [
            'Januari',
            'Februari',
            'Maret',
            'April',
            'Mei',
            'Juni',
            'Juli',
            'Agustus',
            'September',
            'Oktober',
            'November',
            'Desember'
          ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _pickBirthDate() async {
    final initial = _selectedBirthDate ??
        DateTime.now().subtract(const Duration(days: 365 * 22));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1910),
      lastDate: DateTime.now(),
      helpText: tr('PILIH TANGGAL LAHIR (ULANG TAHUN)'),
      confirmText: tr('PILIH'),
      cancelText: tr('BATAL'),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.primary,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedBirthDate = picked;
        _calculatedAge = _calculateAge(picked);
      });
    }
  }

  Future<void> _checkProfileAndNavigate() async {
    if (_isNavigating) return;
    _isNavigating = true;
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      try {
        final data = await Supabase.instance.client
            .from('users')
            .select('profile_completed')
            .eq('id', user.id)
            .maybeSingle();
        if (data != null && data['profile_completed'] == true) {
          if (mounted) {
            Navigator.pushNamedAndRemoveUntil(
                context, '/home', (route) => false);
          }
        } else {
          if (mounted) {
            Navigator.pushNamedAndRemoveUntil(
                context, '/setup-profile', (route) => false);
          }
        }
      } catch (e) {
        debugPrint('Profile check fallback: $e');
        if (mounted) {
          Navigator.pushNamedAndRemoveUntil(
              context, '/home', (route) => false);
        }
      }
    } else {
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
            context, '/home', (route) => false);
      }
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _loading = true);
    try {
      final cred = await _authService.signInWithGoogle();
      if (cred != null) {
        await _checkProfileAndNavigate();
      }
    } catch (e) {
      if (mounted) {
        String msg = e.toString().replaceAll('Exception: ', '');
        if (msg.contains('ApiException: 10') || msg.contains('Api10')) {
          msg = trPair(
              'Google Sign-In belum terdaftar: Masukkan SHA-1 Release APK ke Google Cloud Console.',
              'Google Sign-In is not registered: Add the Release APK SHA-1 to Google Cloud Console.');
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColors.accent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleSubmit() async {
    final emailText = _emailCtrl.text.trim();
    if (emailText.isEmpty ||
        _passCtrl.text.isEmpty ||
        (!_isLogin && _nameCtrl.text.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(trPair(
                'Mohon isi semua field.', 'Please fill in all fields.'))),
      );
      return;
    }

    if (!_isLogin && _selectedBirthDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(trPair(
              'Mohon pilih tanggal lahir / ulang tahun Anda.',
              'Please select your birth date / birthday.')),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    if (!_isLogin &&
        _calculatedAge != null &&
        (_calculatedAge! < 10 || _calculatedAge! > 120)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(trPair('Usia harus antara 10–120 tahun.',
              'Age must be between 10–120 years.')),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    final emailRegex = RegExp(r'^[\w\.-]+@([\w-]+\.)+[\w-]{2,}$');
    if (!emailRegex.hasMatch(emailText)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(trPair(
              'Format email tidak valid (contoh: nama@gmail.com)',
              'Invalid email format (example: name@gmail.com)')),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      if (_isLogin) {
        await _authService.signIn(
          email: emailText,
          password: _passCtrl.text.trim(),
        );
        await _checkProfileAndNavigate();
      } else {
        final res = await _authService.signUp(
          name: _nameCtrl.text.trim(),
          email: emailText,
          password: _passCtrl.text.trim(),
          birthDate: _selectedBirthDate,
          age: _calculatedAge,
        );

        // Simpan sementara tanggal lahir dan usia ke SharedPreferences
        try {
          final prefs = await SharedPreferences.getInstance();
          if (_selectedBirthDate != null) {
            await prefs.setString('temp_birth_date',
                _selectedBirthDate!.toIso8601String().split('T')[0]);
          }
          if (_calculatedAge != null) {
            await prefs.setInt('temp_age', _calculatedAge!);
          }
        } catch (_) {}

        if (res.session == null) {
          if (mounted) {
            setState(() => _isLogin = true);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(trPair(
                    '✅ Pendaftaran berhasil! Silakan cek email Anda untuk verifikasi akun, lalu masuk.',
                    '✅ Sign up successful! Please check your email to verify your account, then sign in.')),
                backgroundColor: AppColors.primary,
                duration: const Duration(seconds: 6),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          return;
        }
        await _checkProfileAndNavigate();
      }
    } catch (e) {
      if (mounted) {
        String errMsg = e.toString();
        if (errMsg.contains('user-not-found') ||
            errMsg.contains('no user record')) {
          errMsg = trPair('Email belum terdaftar di database',
              'Email is not registered yet');
        } else if (errMsg.contains('invalid-credential') ||
            errMsg.contains('invalid_credentials') ||
            errMsg.contains('wrong-password') ||
            errMsg.toLowerCase().contains('incorrect')) {
          errMsg = trPair(
              'Email belum terdaftar atau password Anda salah',
              'Email is not registered or password is incorrect');
        } else if (errMsg.contains('email_not_confirmed')) {
          errMsg = trPair(
              'Email belum diverifikasi. Silahkan cek kotak masuk/spam Email Anda.',
              'Email not verified yet. Please check your inbox or spam folder.');
        } else if (errMsg.contains('over_email_send_rate_limit')) {
          errMsg = trPair(
              'Terlalu banyak percobaan daftar. Tunggu hingga 1 menit.',
              'Too many sign up attempts. Please wait up to 1 minute.');
        } else {
          errMsg = errMsg
              .replaceAll('Exception: ', '')
              .replaceAll('AuthException: ', '')
              .replaceAll('[firebase_auth/invalid-credential] ', '');
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errMsg),
            backgroundColor: AppColors.accent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (!_isLogin) {
          // Jika di tab Daftar, kembali ke tab Masuk
          setState(() => _isLogin = true);
        } else {
          // Keluar dari aplikasi dengan aman
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Stack(
          children: [
            // Background
            Container(color: theme.scaffoldBackgroundColor),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    // Tombol kembali saat berada di tab Daftar
                    if (!_isLogin)
                      Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 4),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => setState(() => _isLogin = true),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: theme.dividerColor
                                      .withValues(alpha: 0.1),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.arrow_back_ios_new_rounded,
                                      size: 14,
                                      color: theme.colorScheme.primary),
                                  const SizedBox(width: 6),
                                  Text(
                                    context.trPair(
                                        'Kembali ke Masuk', 'Back to Sign In'),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.primary,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      const SizedBox(height: 20),
                    const SizedBox(height: 20),
                    // Logo — SEHATI-AI (sesuai desain)
                    Column(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                            border: Border.all(color: AppColors.borderColor(context)),
                            boxShadow: AppColors.subtleShadow(context),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: Image.asset(
                              'assets/images/app_icon.png',
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                  Icons.favorite_rounded,
                                  size: 40,
                                  color: Colors.white),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        RichText(
                          text: TextSpan(children: [
                            TextSpan(
                                text: 'SEHATI',
                                style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 30,
                                    fontWeight: FontWeight.w800,
                                    color: theme.colorScheme.onSurface,
                                    letterSpacing: 0.8)),
                            const TextSpan(
                                text: '-AI',
                                style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 30,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                    letterSpacing: 0.8)),
                          ]),
                        ),
                        const SizedBox(height: 4),
                        TrText('Evaluasi Holistik Aktivitas & Nutrisi',
                            enText: 'Holistic Activity & Nutrition Evaluation',
                            style: TextStyle(
                                fontSize: 13,
                                color: theme.textTheme.bodySmall?.color,
                                letterSpacing: 0.2,
                                fontFamily: 'Poppins')),
                      ],
                    ),
                    const SizedBox(height: 36),
                    // Toggle
                    Container(
                      decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        children: [
                          _TabButton(
                              label: context.trPair('Masuk', 'Sign In'),
                              isActive: _isLogin,
                              onTap: () => setState(() => _isLogin = true)),
                          _TabButton(
                              label: context.trPair('Daftar', 'Sign Up'),
                              isActive: !_isLogin,
                              onTap: () => setState(() => _isLogin = false)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    // Form fields
                    if (!_isLogin) ...[
                      _InputField(
                          key: const ValueKey('name_field'),
                          label: context.tr('Nama Lengkap'),
                          hint: context.trPair('Nama Anda', 'Your Name'),
                          controller: _nameCtrl,
                          icon: Icons.person_outline),
                      const SizedBox(height: 14),
                      _buildBirthDateField(theme),
                      const SizedBox(height: 14),
                    ],
                    _InputField(
                        key: const ValueKey('email_field'),
                        label: 'Email',
                        hint: context.trPair('email@contoh.com', 'email@example.com'),
                        controller: _emailCtrl,
                        icon: Icons.email_outlined,
                        isEmail: true),
                    const SizedBox(height: 14),
                    _InputField(
                        key: const ValueKey('pass_field'),
                        label: 'Password',
                        hint: context.trPair(
                            'Minimal 8 karakter', 'Minimum 8 characters'),
                        controller: _passCtrl,
                        icon: Icons.lock_outline,
                        isPassword: true),
                  if (_isLogin) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        child: Text(
                            context.trPair('Lupa Password?', 'Forgot Password?'),
                            style: TextStyle(
                                color: theme.colorScheme.primary,
                                fontSize: 15,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  // Submit
                  GestureDetector(
                    onTap: _loading ? null : _handleSubmit,
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: AppColors.gradientPrimary,
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                              color: theme.colorScheme.primary
                                  .withValues(alpha: 0.3),
                              blurRadius: 14,
                              offset: const Offset(0, 6))
                        ],
                      ),
                      child: Center(
                        child: _loading
                            ? const CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2)
                            : Text(
                                _isLogin
                                    ? context.trPair(
                                        'Masuk ke SEHATI-AI', 'Sign In to SEHATI-AI')
                                    : context.trPair(
                                        'Buat Akun', 'Create Account'),
                                style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    fontFamily: 'Poppins'),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Divider
                  Row(
                    children: [
                      Expanded(
                          child: Divider(
                              color:
                                  theme.dividerColor.withValues(alpha: 0.1))),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(context.trPair('atau', 'or'),
                            style: TextStyle(
                                color: theme.textTheme.labelSmall?.color,
                                fontSize: 15)),
                      ),
                      Expanded(
                          child: Divider(
                              color:
                                  theme.dividerColor.withValues(alpha: 0.1))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Google
                  _SocialButton(
                      label: context.trPair(
                          ' Login dengan Google', ' Sign in with Google'),
                      iconWidget: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: SvgPicture.asset(
                          'assets/images/google_logo.svg',
                          height: 24,
                          width: 24,
                        ),
                      ),
                      onTap: _handleGoogleSignIn),
                  const SizedBox(height: 20),
                  const LanguageRadioCard(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildBirthDateField(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.trPair('Tanggal Lahir (Ulang Tahun)', 'Birth Date (Birthday)'),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: theme.textTheme.bodyMedium?.color,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _pickBirthDate,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _selectedBirthDate != null
                    ? theme.colorScheme.primary.withValues(alpha: 0.5)
                    : theme.dividerColor.withValues(alpha: 0.1),
                width: _selectedBirthDate != null ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.cake_outlined,
                  color: _selectedBirthDate != null
                      ? theme.colorScheme.primary
                      : theme.textTheme.labelSmall?.color,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _selectedBirthDate != null
                        ? _formatDate(_selectedBirthDate!)
                        : context.trPair(
                            'Pilih Tanggal Lahir (Contoh: 15 Mei 1998)',
                            'Select Birth Date (e.g. 15 May 1998)'),
                    style: TextStyle(
                      fontSize: 15,
                      color: _selectedBirthDate != null
                          ? theme.colorScheme.onSurface
                          : theme.textTheme.labelSmall?.color,
                      fontFamily: 'Poppins',
                      fontWeight: _selectedBirthDate != null
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ),
                if (_calculatedAge != null)
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color:
                            theme.colorScheme.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      context.trPair('Usia: $_calculatedAge Thn',
                          'Age: $_calculatedAge Yrs'),
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ),
                Icon(
                  Icons.calendar_today_rounded,
                  color: theme.colorScheme.primary,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  const _TabButton(
      {required this.label, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            color: isActive
                ? Theme.of(context).colorScheme.primary
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: isActive
                    ? Colors.white
                    : Theme.of(context).textTheme.labelSmall?.color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InputField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData icon;
  final bool isPassword;
  final bool isEmail;

  const _InputField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.icon,
    this.isPassword = false,
    this.isEmail = false,
  });

  @override
  State<_InputField> createState() => _InputFieldState();
}

class _InputFieldState extends State<_InputField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).textTheme.bodyMedium?.color,
                letterSpacing: 0.4)),
        const SizedBox(height: 8),
        TextField(
          controller: widget.controller,
          obscureText: _obscureText,
          keyboardType:
              widget.isEmail ? TextInputType.emailAddress : TextInputType.text,
          style: TextStyle(
              color: Theme.of(context).textTheme.titleMedium?.color,
              fontFamily: 'Poppins'),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle:
                TextStyle(color: Theme.of(context).textTheme.labelSmall?.color),
            prefixIcon: Icon(widget.icon,
                color: Theme.of(context).textTheme.labelSmall?.color, size: 20),
            suffixIcon: widget.isPassword
                ? IconButton(
                    icon: Icon(
                      _obscureText ? Icons.visibility_off : Icons.visibility,
                      color: Theme.of(context).textTheme.labelSmall?.color,
                      size: 20,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureText = !_obscureText;
                      });
                    },
                  )
                : null,
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                  color: Theme.of(context).colorScheme.primary, width: 1.5),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Widget? iconWidget;

  const _SocialButton({
    required this.label,
    required this.onTap,
    this.iconWidget,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.1)),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (iconWidget != null) iconWidget!,
              Text(label,
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.titleLarge?.color,
                      fontFamily: 'Poppins')),
            ],
          ),
        ),
      ),
    );
  }
}
