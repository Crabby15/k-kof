import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'core/logging/app_logger.dart';
import 'core/supabase/supabase_config.dart';
import 'features/booking/presentation/booking_page.dart';
import 'features/booking/presentation/booking_list_page.dart';
import 'features/services/data/service_repository.dart';
import 'features/services/application/service_providers.dart';
import 'features/services/domain/service_item.dart';
import 'features/services/presentation/service_search_page.dart';
import 'features/services/presentation/service_visuals.dart';
import 'features/notifications/notification_page.dart';

const _ink = Color(0xFF182B49);
const _blue = Color(0xFF315FEA);
const _pale = Color(0xFFF4F7FC);

class JasaDekatApp extends StatelessWidget {
  const JasaDekatApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'JasaDekat',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: Colors.white,
          colorScheme: ColorScheme.fromSeed(seedColor: _blue),
          fontFamily: 'Roboto',
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: _pale,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          ),
        ),
        home: const AuthPage(),
      );
}

class _Account {
  const _Account(this.name, this.email, this.password);
  final String name;
  final String email;
  final String password;
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  // Data demo lives only in memory and resets when the application restarts.
  static final List<_Account> _accounts = [];
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isLogin = true;
  bool _hidePassword = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (isSupabaseConfigured) {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final name = user.userMetadata?['full_name'] as String? ??
              user.email?.split('@').first ??
              'Pengguna';
          _openHome(name, user.email ?? '');
        });
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final email = _email.text.trim().toLowerCase();
    final password = _password.text;
    if (isSupabaseConfigured) {
      setState(() => _isSubmitting = true);
      try {
        final auth = Supabase.instance.client.auth;
        if (_isLogin) {
          final response = await auth.signInWithPassword(
            email: email,
            password: password,
          );
          final user = response.user;
          if (user == null) throw StateError('Login tidak menghasilkan user.');
          final name = user.userMetadata?['full_name'] as String? ??
              user.email?.split('@').first ??
              'Pengguna';
          _openHome(name, user.email ?? email);
        } else {
          final name = _name.text.trim();
          final response = await auth.signUp(
            email: email,
            password: password,
            data: {'full_name': name},
          );
          if (response.session == null) {
            setState(() => _isLogin = true);
            _message('Akun dibuat. Cek email untuk konfirmasi, lalu masuk.');
          } else {
            _openHome(name, email);
          }
        }
      } catch (error, stackTrace) {
        AppLogger.error('Supabase authentication failed',
            name: 'auth', error: error, stackTrace: stackTrace);
        _message(error is AuthException
            ? error.message
            : 'Autentikasi gagal. Periksa koneksi dan coba lagi.');
      } finally {
        if (mounted) setState(() => _isSubmitting = false);
      }
      return;
    }
    if (_isLogin) {
      for (final account in _accounts) {
        if (account.email == email && account.password == password) {
          _openHome(account.name, account.email);
          return;
        }
      }
      _message('Akun tidak ditemukan. Silakan daftar terlebih dahulu.');
      return;
    }
    if (_accounts.any((account) => account.email == email)) {
      _message('Email sudah terdaftar. Silakan masuk.');
      return;
    }
    final name = _name.text.trim();
    _accounts.add(_Account(name, email, password));
    _openHome(name, email);
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _openHome(String name, String email) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
          builder: (_) => HomePage(name: name, email: email)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: constraints.maxWidth < 480 ? 20 : 32,
                vertical: 24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _Brand(),
                    const SizedBox(height: 42),
                    Text(
                        _isLogin
                            ? 'Temukan bantuan\ndi dekatmu.'
                            : 'Mulai bersama\nJasaDekat.',
                        style: const TextStyle(
                            color: _ink,
                            fontSize: 32,
                            height: 1.15,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    Text(
                      _isLogin
                          ? 'Masuk dan temukan jasa lokal yang kamu butuhkan.'
                          : 'Buat akun untuk mencari atau menawarkan jasa.',
                      style: const TextStyle(
                          color: Color(0xFF718096), fontSize: 15),
                    ),
                    const SizedBox(height: 28),
                    _AuthSwitch(
                        isLogin: _isLogin,
                        onChanged: (value) {
                          setState(() => _isLogin = value);
                        }),
                    const SizedBox(height: 24),
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!_isLogin) ...[
                            const _FieldLabel('Nama lengkap'),
                            TextFormField(
                              controller: _name,
                              textInputAction: TextInputAction.next,
                              scrollPadding: const EdgeInsets.all(32),
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                  labelText: 'Nama lengkap',
                                  hintText: 'Contoh: Nadia Putri'),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                      ? 'Nama wajib diisi'
                                      : null,
                            ),
                            const SizedBox(height: 16),
                          ],
                          const _FieldLabel('Email'),
                          TextFormField(
                            controller: _email,
                            textInputAction: TextInputAction.next,
                            scrollPadding: const EdgeInsets.all(32),
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              hintText: 'nama@email.com',
                              prefixIcon: Icon(Icons.mail_outline_rounded),
                            ),
                            validator: (value) {
                              if (value == null || !value.contains('@')) {
                                return 'Masukkan email yang valid';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          const _FieldLabel('Kata sandi'),
                          TextFormField(
                            controller: _password,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            scrollPadding: const EdgeInsets.all(32),
                            obscureText: _hidePassword,
                            decoration: InputDecoration(
                              labelText: 'Kata sandi',
                              hintText: 'Minimal 6 karakter',
                              prefixIcon:
                                  const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                tooltip: _hidePassword
                                    ? 'Tampilkan kata sandi'
                                    : 'Sembunyikan kata sandi',
                                onPressed: () => setState(
                                    () => _hidePassword = !_hidePassword),
                                icon: Icon(_hidePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined),
                              ),
                            ),
                            validator: (value) =>
                                value == null || value.length < 6
                                    ? 'Gunakan minimal 6 karakter'
                                    : null,
                          ),
                          if (_isLogin)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => _message(
                                    'Hubungkan reset password saat backend tersedia.'),
                                child: const Text('Lupa kata sandi?'),
                              ),
                            )
                          else
                            const Padding(
                              padding: EdgeInsets.only(top: 12),
                              child: Text(
                                  'Dengan mendaftar, kamu menyetujui ketentuan penggunaan JasaDekat.',
                                  style: TextStyle(
                                      color: Color(0xFF718096), fontSize: 12)),
                            ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _isSubmitting ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: _blue,
                              minimumSize: const Size.fromHeight(54),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            child: _isSubmitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white),
                                  )
                                : Text(_isLogin ? 'Masuk' : 'Buat akun',
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Center(
                      child: Text('Jasa lokal, lebih dekat dan terpercaya.',
                          style: TextStyle(
                              color: Color(0xFF718096), fontSize: 13)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
              color: _blue, borderRadius: BorderRadius.circular(15)),
          child: const Icon(Icons.handyman_rounded, color: Colors.white),
        ),
        const SizedBox(width: 12),
        const Text('JasaDekat',
            style: TextStyle(
                fontSize: 21, fontWeight: FontWeight.w800, color: _ink)),
      ]);
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(label,
            style: const TextStyle(fontWeight: FontWeight.w700, color: _ink)),
      );
}

class _AuthSwitch extends StatelessWidget {
  const _AuthSwitch({required this.isLogin, required this.onChanged});
  final bool isLogin;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
            color: _pale, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          _AuthTab(
              label: 'Masuk', selected: isLogin, onTap: () => onChanged(true)),
          _AuthTab(
              label: 'Daftar',
              selected: !isLogin,
              onTap: () => onChanged(false)),
        ]),
      );
}

class _AuthTab extends StatelessWidget {
  const _AuthTab(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: label,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: selected ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
                boxShadow: selected
                    ? const [BoxShadow(color: Color(0x11000000), blurRadius: 8)]
                    : null,
              ),
              child: Center(
                  child: Text(label,
                      style: TextStyle(
                          color: selected ? _ink : const Color(0xFF718096),
                          fontWeight: FontWeight.w700))),
            ),
          ),
        ),
      );
}

Future<void> _signOutAndReturn(BuildContext context) async {
  if (isSupabaseConfigured) {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (error, stackTrace) {
      AppLogger.error('Sign out failed',
          name: 'auth', error: error, stackTrace: stackTrace);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal keluar. Coba lagi.')),
        );
      }
      return;
    }
  }
  if (!context.mounted) return;
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const AuthPage()),
    (route) => false,
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.name, required this.email});
  final String name;
  final String email;

  Future<void> _showLocation(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    AppLogger.info('Location lookup requested', name: 'location');
    messenger.showSnackBar(
        const SnackBar(content: Text('Memeriksa izin dan lokasi...')));
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        AppLogger.warning('Location services are disabled', name: 'location');
        messenger.showSnackBar(const SnackBar(
            content: Text(
                'Layanan lokasi mati. Aktifkan lokasi atau lanjutkan tanpa lokasi.')));
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        AppLogger.warning('Location permission denied', name: 'location');
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        messenger.showSnackBar(const SnackBar(
            content:
                Text('Izin lokasi ditolak. Kamu tetap bisa mencari jasa.')));
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        AppLogger.warning('Location permission permanently denied',
            name: 'location');
        messenger.showSnackBar(const SnackBar(
            content: Text(
                'Izin lokasi diblokir. Ubah izin aplikasi di Pengaturan.')));
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 12)),
      );
      AppLogger.info('Location lookup succeeded', name: 'location');
      if (!context.mounted) {
        return;
      }
      messenger.showSnackBar(SnackBar(
          content: Text(
              'Lokasi ditemukan (${position.latitude.toStringAsFixed(3)}, ${position.longitude.toStringAsFixed(3)}). Digunakan untuk mencari jasa sekitar.')));
    } catch (error, stackTrace) {
      AppLogger.warning('Location lookup failed',
          name: 'location', error: error, stackTrace: stackTrace);
      if (context.mounted) {
        messenger.showSnackBar(const SnackBar(
            content: Text(
                'Lokasi tidak tersedia saat ini. Coba lagi atau lanjutkan tanpa lokasi.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
                children: [
                  Row(children: [
                    const _Brand(),
                    const Spacer(),
                    IconButton(
                        tooltip: 'Notifikasi',
                        onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                                builder: (_) => const NotificationPage())),
                        icon: const Icon(Icons.notifications_none_rounded)),
                    PopupMenuButton<String>(
                      tooltip: 'Akun',
                      onSelected: (value) async {
                        if (value == 'logout') {
                          await _signOutAndReturn(context);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'logout', child: Text('Keluar'))
                      ],
                      child: CircleAvatar(
                          backgroundColor: const Color(0xFFE8EEFF),
                          child: Text(
                              name.isEmpty ? 'J' : name[0].toUpperCase(),
                              style: const TextStyle(
                                  color: _blue, fontWeight: FontWeight.bold))),
                    ),
                  ]),
                  const SizedBox(height: 30),
                  Text('Halo, $name 👋',
                      style: const TextStyle(
                          fontSize: 15, color: Color(0xFF718096))),
                  const SizedBox(height: 6),
                  const Text('Butuh bantuan apa\nhari ini?',
                      style: TextStyle(
                          fontSize: 30,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                          color: _ink)),
                  const SizedBox(height: 20),
                  TextField(
                    readOnly: true,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) => const ServiceSearchPage()),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Cari jasa yang kamu butuhkan',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: IconButton(
                          tooltip: 'Filter layanan',
                          onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                    builder: (_) => const ServiceSearchPage()),
                              ),
                          icon: const Icon(Icons.tune_rounded)),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _showLocation(context),
                      icon: const Icon(Icons.my_location_outlined),
                      label: const Text('Gunakan lokasi saya'),
                    ),
                  ),
                  const SizedBox(height: 22),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) => const BookingPage()),
                    ),
                    icon: const Icon(Icons.event_available_outlined),
                    label: const Text('Buat pesanan jasa'),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48)),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                        color: _blue, borderRadius: BorderRadius.circular(20)),
                    child: const Row(children: [
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('Punya keahlian?',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold)),
                            SizedBox(height: 6),
                            Text(
                                'Tawarkan jasamu dan temukan pelanggan di sekitarmu.',
                                style: TextStyle(
                                    color: Color(0xFFE1E8FF), height: 1.4)),
                          ])),
                      SizedBox(width: 10),
                      Icon(Icons.work_outline_rounded,
                          color: Colors.white, size: 40),
                    ]),
                  ),
                  const SizedBox(height: 26),
                  const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Kategori populer',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: _ink)),
                        Text('Lihat semua',
                            style: TextStyle(
                                color: _blue, fontWeight: FontWeight.w600)),
                      ]),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 99,
                    child:
                        ListView(scrollDirection: Axis.horizontal, children: [
                      _Category(
                          icon: Icons.laptop_mac_rounded,
                          label: 'Teknologi',
                          color: const Color(0xFFE8EEFF),
                          onTap: () => _openCategory(context, 'Teknologi')),
                      _Category(
                          icon: Icons.menu_book_rounded,
                          label: 'Pendidikan',
                          color: const Color(0xFFFFF1DF),
                          onTap: () => _openCategory(context, 'Pendidikan')),
                      _Category(
                          icon: Icons.brush_rounded,
                          label: 'Desain',
                          color: const Color(0xFFFFE9ED),
                          onTap: () => _openCategory(context, 'Desain')),
                    ]),
                  ),
                  const SizedBox(height: 22),
                  const Text('Rekomendasi untukmu',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _ink)),
                  const SizedBox(height: 12),
                  for (final service in demoServices)
                    _ServiceCard(service: service),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: 0,
          onDestinationSelected: (index) {
            if (index == 1) {
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const BookingListPage(),
              ));
            } else if (index == 2) {
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const _InfoPage(
                    title: 'Chat',
                    message:
                        'Chat tersedia setelah penyedia menerima pesananmu.'),
              ));
            } else if (index == 3) {
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => ProfilePage(name: name, email: email),
              ));
            }
          },
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Beranda'),
            NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined), label: 'Pesanan'),
            NavigationDestination(
                icon: Icon(Icons.chat_bubble_outline_rounded), label: 'Chat'),
            NavigationDestination(
                icon: Icon(Icons.person_outline_rounded), label: 'Profil'),
          ],
        ),
      );
}

void _openCategory(BuildContext context, String category) {
  ProviderScope.containerOf(context)
      .read(serviceCategoryProvider.notifier)
      .state = category;
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => const ServiceSearchPage(),
  ));
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.name, required this.email});
  final String name;
  final String email;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _picker = ImagePicker();
  String _name = '';
  String _email = '';
  String _phone = '';
  String _location = '';
  Uint8List? _photo;
  String get _key => 'profile.${widget.email.toLowerCase()}';

  @override
  void initState() {
    super.initState();
    _name = widget.name;
    _email = widget.email;
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _name = prefs.getString('$_key.name') ?? widget.name;
      _email = prefs.getString('$_key.email') ?? widget.email;
      _phone = prefs.getString('$_key.phone') ?? '';
      _location = prefs.getString('$_key.location') ?? '';
      final encoded = prefs.getString('$_key.photo');
      if (encoded != null) _photo = base64Decode(encoded);
    });
  }

  Future<void> _choosePhoto() async {
    final image = await _picker.pickImage(
        source: ImageSource.gallery, maxWidth: 800, imageQuality: 85);
    if (image == null) return;
    final bytes = await image.readAsBytes();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_key.photo', base64Encode(bytes));
    if (mounted) setState(() => _photo = bytes);
  }

  Future<void> _editProfile() async {
    final name = TextEditingController(text: _name);
    final email = TextEditingController(text: _email);
    final phone = TextEditingController(text: _phone);
    final location = TextEditingController(text: _location);
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah profil'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Nama'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama wajib diisi'
                      : null),
              const SizedBox(height: 12),
              TextFormField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (value) => value == null || !value.contains('@')
                      ? 'Email tidak valid'
                      : null),
              const SizedBox(height: 12),
              TextFormField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration:
                      const InputDecoration(labelText: 'Nomor telepon')),
              const SizedBox(height: 12),
              TextFormField(
                  controller: location,
                  decoration: const InputDecoration(labelText: 'Lokasi')),
            ]),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Simpan')),
        ],
      ),
    );
    if (saved == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_key.name', name.text.trim());
      await prefs.setString('$_key.email', email.text.trim());
      await prefs.setString('$_key.phone', phone.text.trim());
      await prefs.setString('$_key.location', location.text.trim());
      if (mounted) {
        setState(() {
          _name = name.text.trim();
          _email = email.text.trim();
          _phone = phone.text.trim();
          _location = location.text.trim();
        });
      }
    }
    name.dispose();
    email.dispose();
    phone.dispose();
    location.dispose();
  }

  Future<void> _logout() => _signOutAndReturn(context);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Profil')),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          Center(
              child: Column(children: [
            Stack(alignment: Alignment.bottomRight, children: [
              CircleAvatar(
                  radius: 54,
                  backgroundColor: const Color(0xFFE8EEFF),
                  backgroundImage: _photo == null ? null : MemoryImage(_photo!),
                  child: _photo == null
                      ? Text(_name.isEmpty ? '?' : _name[0].toUpperCase(),
                          style: const TextStyle(
                              fontSize: 36,
                              color: _blue,
                              fontWeight: FontWeight.bold))
                      : null),
              IconButton.filled(
                  onPressed: _choosePhoto,
                  tooltip: 'Pilih foto profil',
                  icon: const Icon(Icons.camera_alt_outlined, size: 18)),
            ]),
            const SizedBox(height: 14),
            Text(_name,
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold, color: _ink)),
          ])),
          const SizedBox(height: 28),
          _profileItem(Icons.email_outlined, 'Email', _email),
          _profileItem(Icons.phone_outlined, 'Nomor telepon',
              _phone.isEmpty ? 'Belum ditambahkan' : _phone),
          _profileItem(Icons.location_on_outlined, 'Lokasi',
              _location.isEmpty ? 'Belum ditambahkan' : _location),
          const SizedBox(height: 20),
          FilledButton.icon(
              onPressed: _editProfile,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Ubah profil')),
          const SizedBox(height: 10),
          OutlinedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout),
              label: const Text('Keluar akun'),
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red)),
          const SizedBox(height: 12),
          const Text('Profil disimpan di perangkat ini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF718096), fontSize: 12)),
        ]),
      );

  Widget _profileItem(IconData icon, String label, String value) => ListTile(
        leading: Icon(icon, color: _blue),
        title: Text(label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF718096))),
        subtitle:
            Text(value, style: const TextStyle(fontSize: 15, color: _ink)),
      );
}

class _InfoPage extends StatelessWidget {
  const _InfoPage({required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(
                  title == 'Chat'
                      ? Icons.chat_bubble_outline
                      : Icons.person_outline,
                  size: 48),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
            ]),
          ),
        ),
      );
}

class _Category extends StatelessWidget {
  const _Category(
      {required this.icon,
      required this.label,
      required this.color,
      this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 82,
        child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Column(children: [
              Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                      color: color, borderRadius: BorderRadius.circular(18)),
                  child: Icon(icon, color: _ink)),
              const SizedBox(height: 7),
              Text(label,
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w600)),
            ])),
      );
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service});
  final ServiceItem service;
  @override
  Widget build(BuildContext context) {
    final visuals = serviceVisuals(service);
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0xFFEDF0F5))),
      child: Row(children: [
        Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
                color: visuals.color, borderRadius: BorderRadius.circular(15)),
            child: Icon(visuals.icon, color: _ink)),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(service.category,
              style: const TextStyle(color: Color(0xFF718096), fontSize: 12)),
          const SizedBox(height: 3),
          Text(service.title,
              style: const TextStyle(fontWeight: FontWeight.w700, color: _ink)),
          const SizedBox(height: 4),
          const Row(children: [
            Icon(Icons.star_rounded, color: Color(0xFFFFB547), size: 15),
            Text(' 4.9  ·  2.1 km',
                style: TextStyle(fontSize: 11, color: Color(0xFF718096)))
          ]),
        ])),
        const SizedBox(width: 4),
        TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
                builder: (_) => BookingPage(initialService: service)),
          ),
          child: const Text('Pesan'),
        ),
      ]),
    );
  }
}
