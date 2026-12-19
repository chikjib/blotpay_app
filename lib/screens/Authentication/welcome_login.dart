import '../../widgets/profile_avatar.dart';
import 'package:blotpay/screens/Authentication/login.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:blotpay/screens/AccountPage/live_chat_page.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:provider/provider.dart';
import 'package:blotpay/providers/AuthProvider/auth_provider.dart';
import 'package:blotpay/screens/DashboardPage/dashboard.dart';
import 'package:blotpay/styles/colors.dart';
import 'package:blotpay/utils/routers.dart';
import 'package:blotpay/utils/snack_message.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/User/user_model.dart';
import '../../providers/Database/db_provider.dart';
import '../services/secure_auth_service.dart';

class WelcomeLogin extends StatefulWidget {
  const WelcomeLogin({super.key});

  @override
  State<WelcomeLogin> createState() => _WelcomeLoginState();
}

class _WelcomeLoginState extends State<WelcomeLogin> {
  final TextEditingController _identifier = TextEditingController();
  final TextEditingController _password = TextEditingController();

  late final LocalAuthentication auth;
  bool _supportState = false;
  bool _obscure = true;
  bool _isLoading = false;

  String biometricText = "";

  bool loginEnabled = false;

  UserModel? user;
  String? profileImageUrl;

  @override
  void initState() {
    super.initState();
    auth = LocalAuthentication();
    auth.isDeviceSupported().then((bool isSupported) {
      if (mounted) setState(() => _supportState = isSupported);
    });
    _loadDetails();
    _loadPrefs();
  }

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  String toSentenceCase(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  Future<void> _loadDetails() async {
    final db = DatabaseProvider();

    // 1. Load cached user + transactions
    final cachedUser = await db.getUserDetails();

    if (mounted) {
      setState(() {
        user = cachedUser;
        _identifier.text = user?.data?.username ?? "";
        profileImageUrl = user?.data?.profilePicture.toString() ?? "";
      });
    }
  }

  Future<ImageProvider> loadFixedNetworkImage(String url) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;
        // Decode with orientation fix
        final image = img.decodeImage(bytes);
        if (image != null) {
          final fixedBytes = img.encodeJpg(image);
          return MemoryImage(Uint8List.fromList(fixedBytes));
        }
      }
    } catch (e) {
      debugPrint("Image load error: $e");
    }
    return const AssetImage('assets/images/default_image.png');
  }

  Future<void> _loadPrefs() async {
    await SecureAuthService.enableBiometricsByDefault();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      loginEnabled = prefs.getBool("biometric_login_enabled") ?? false;
    });
  }

  String sentenceCase(String str) {
    if (str.isEmpty) return str;
    return str[0].toUpperCase() + str.substring(1);
  }

  Future<void> _loginUser(
    BuildContext context,
    String identifier,
    String password, {
    bool biometric = false,
  }) async {
    setState(() => _isLoading = true);

    final authProvider = Provider.of<AuthenticationProvider>(
      context,
      listen: false,
    );
    final result = await authProvider.loginUser(
      identifier: identifier.trim(),
      password: password,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      PageNavigator(ctx: context).nextPageOnly(page: const Dashboard());
    } else {
      if (!mounted) return;

      snack_error(message: result['message'], context: context);
    }
  }

  Future<void> _fingerPrintLogin() async {
    if (_isLoading || !loginEnabled) return;
    setState(() => _isLoading = true);
    try {
      // 1. Ask for biometric authentication
      bool didAuthenticate = await auth.authenticate(
        localizedReason: "Please authenticate to login securely",
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );

      if (!mounted) return;
      if (!didAuthenticate) {
        setState(() {
          biometricText = "Biometric authentication failed or cancelled.";
        });
        return;
      }

      // 2. Retrieve saved credentials (no extra biometric inside SecureAuthService)
      final creds = await SecureAuthService.getStoredLoginCredentials();
      if (!mounted) return;
      if (creds != null) {
        await _loginUser(
          context,
          creds['identifier']!,
          creds['password']!,
          biometric: true,
        );
      } else {
        setState(() {
          biometricText =
              "Biometric login not set up yet. Please log in normally first.";
        });
      }
    } on PlatformException catch (e) {
      print("Biometric error: $e");
      if (mounted) {
        setState(() {
          biometricText = "Biometric authentication error: ${e.message}";
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openLiveChat() {
    openLiveChat(context);
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: const Color(0xfff3f7fc),
      body: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: size.height),
          child: Stack(
            children: [
              Container(
                width: double.infinity,
                height: size.height * .43,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [primaryColor, const Color(0xff1e62b3)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  image: const DecorationImage(
                    image: AssetImage('assets/images/pattern2.png'),
                    fit: BoxFit.cover,
                    opacity: .09,
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 86,
                        height: 86,
                        padding: EdgeInsets.zero,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: ProfileAvatar(url: profileImageUrl),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Welcome Back',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        sentenceCase(user?.data?.username ?? ''),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                margin: EdgeInsets.fromLTRB(20, size.height * .38, 20, 24),
                padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
                constraints: BoxConstraints(minHeight: size.height * .62),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.all(Radius.circular(24)),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x100a3a8b),
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: _password,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        hintText: 'Enter your password',
                        isDense: true,
                        constraints: const BoxConstraints(minHeight: 56),
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure ? Icons.visibility_off : Icons.visibility,
                          ),
                        ),
                        filled: true,
                        fillColor: const Color(0xfff6f7f8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 18,
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Consumer<AuthenticationProvider>(
                      builder: (context, auth, _) => SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: (_isLoading || auth.isLoading)
                              ? null
                              : () {
                                  if (_password.text.isEmpty) {
                                    snack_error(
                                      message: 'Password is required',
                                      context: context,
                                    );
                                  } else {
                                    _loginUser(
                                      context,
                                      _identifier.text,
                                      _password.text,
                                    );
                                  }
                                },
                          child: (_isLoading || auth.isLoading)
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Text(
                                  'Verify',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    if (_supportState && loginEnabled) ...[
                      const SizedBox(height: 26),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: primaryColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _fingerPrintLogin,
                          child: Icon(
                            Icons.fingerprint,
                            color: primaryColor,
                            size: 34,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Switch Account? ',
                          style: TextStyle(color: Colors.grey),
                        ),
                        GestureDetector(
                          onTap: () => PageNavigator(
                            ctx: context,
                          ).nextPageOnly(page: const LoginPage()),
                          child: Text(
                            'Logout',
                            style: TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    TextButton.icon(
                      onPressed: _openLiveChat,
                      icon: const Icon(CupertinoIcons.chat_bubble),
                      label: const Text('Need help?'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
