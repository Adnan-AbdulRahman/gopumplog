import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;

import '../pages/homepage.dart';
import '../authentication/register.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {

  // ─── Theme Colors ────────────────────────────────────────────────────────
  static const _orange      = Color(0xFFFF6600);
  static const _orangeLight = Color(0xFFFF8C00);
  static const _yellow      = Color(0xFFFFD000);
  static const _yellowLight = Color(0xFFFFE566);
  static const _bgDark      = Color(0xFF1A0A00);
  static const _bgMid       = Color(0xFF2E1200);
  static const _bgDeep      = Color(0xFF0D0500);

  // ─── Animation Controllers ───────────────────────────────────────────────
  late AnimationController _backgroundController;  // slow bg pulse
  late AnimationController _contentController;     // entry fade/slide
  late AnimationController _buttonController;      // button press scale
  late AnimationController _floatingController;    // orb float
  late AnimationController _shimmerController;     // logo shimmer
  late AnimationController _particleController;    // spark particles
  late AnimationController _iconRotateController;  // gas station icon spin on load
  late AnimationController _fieldFocusController;  // field highlight wave

  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _floatingAnimation;
  late Animation<double> _buttonPulse;
  late Animation<double> _shimmerAnimation;
  late Animation<double> _iconRotateAnimation;
  late Animation<double> _fieldWaveAnimation;

  // ─── Form State ──────────────────────────────────────────────────────────
  final _emailController    = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading       = false;
  bool _emailFocused    = false;
  bool _passwordFocused = false;

  late FocusNode _emailFocusNode;
  late FocusNode _passwordFocusNode;

  // ─── Particle data ───────────────────────────────────────────────────────
  final List<_Spark> _sparks = List.generate(18, (i) => _Spark(i));

  // ─── Lifecycle ───────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();

    _emailFocusNode    = FocusNode();
    _passwordFocusNode = FocusNode();

    _emailFocusNode.addListener(() =>
        setState(() => _emailFocused = _emailFocusNode.hasFocus));
    _passwordFocusNode.addListener(() =>
        setState(() => _passwordFocused = _passwordFocusNode.hasFocus));

    // Background radial pulse — slow, 10s
    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);

    // Entry animation — 1.4s, runs once
    _contentController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    // Button press — 200ms, triggered on tap
    _buttonController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    // Orb float — 3.5s loop
    _floatingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
    )..repeat(reverse: true);

    // Shimmer across logo text — 2s loop
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    // Spark particles — 4s loop
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    // Icon 360° spin on entry — 1.2s, once
    _iconRotateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    // Field wave pulse — 1.5s loop (used for focused field glow pulse)
    _fieldFocusController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    // ── Animations ──
    _fadeAnimation = CurvedAnimation(
      parent: _contentController,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _contentController,
      curve: Curves.easeOutCubic,
    ));

    _scaleAnimation = Tween<double>(begin: 0.75, end: 1.0).animate(
      CurvedAnimation(parent: _contentController, curve: Curves.easeOutBack),
    );

    _floatingAnimation = Tween<double>(begin: -10.0, end: 10.0).animate(
      CurvedAnimation(parent: _floatingController, curve: Curves.easeInOut),
    );

    _buttonPulse = Tween<double>(begin: 1.0, end: 0.94).animate(
      CurvedAnimation(parent: _buttonController, curve: Curves.easeInOut),
    );

    _shimmerAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _shimmerController, curve: Curves.easeInOut),
    );

    _iconRotateAnimation = Tween<double>(begin: 0, end: 2 * math.pi).animate(
      CurvedAnimation(parent: _iconRotateController, curve: Curves.elasticOut),
    );

    _fieldWaveAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _fieldFocusController, curve: Curves.easeInOut),
    );

    // Start entry sequence with a tiny stagger
    Future.delayed(const Duration(milliseconds: 100), () {
      _contentController.forward();
      _iconRotateController.forward();
    });
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    _contentController.dispose();
    _buttonController.dispose();
    _floatingController.dispose();
    _shimmerController.dispose();
    _particleController.dispose();
    _iconRotateController.dispose();
    _fieldFocusController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  // ─── Firebase Auth Logic ─────────────────────────────────────────────────

  Future<void> _alertDialogBuilder(String error) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A0A00),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: _orange.withOpacity(0.3), width: 1.5),
          ),
          title: const Text(
            'Login Error',
            style: TextStyle(fontWeight: FontWeight.bold, color: _orange),
          ),
          content: Text(error, style: const TextStyle(color: Colors.white70)),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _orange,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Close', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<String?> _loginAccount() async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') return 'The password provided is too weak.';
      if (e.code == 'email-already-in-use') return 'The account already exists for that email.';
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> _submitForm() async {
    await _buttonController.forward();
    await _buttonController.reverse();

    setState(() => _isLoading = true);

    final String email    = _emailController.text.trim();
    final String password = _passwordController.text;

    String? loginFeedback = await _loginAccount();

    if (loginFeedback != null) {
      await _alertDialogBuilder(loginFeedback);
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    if (!mounted) return;

    if (email == "megoil@gmail.com" && password == "goilme") {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => Container()));
    } else if (email == "admingoil@gmail.com" && password == "goiladmin") {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const Homepage()));
    } else if (email == "itgoil@gmail.com" && password == "goilit") {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => Container()));
    } else if (email == "managergoil@gmail.com" && password == "goilmanager") {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => Container()));
    } else {
      await _alertDialogBuilder("Invalid credentials. Please check your email and password.");
    }

    if (mounted) setState(() => _isLoading = false);
  }

  // ─── Build ───────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDeep,
      body: Stack(
        children: [
          _buildAnimatedBackground(),
          _buildSparkParticles(),
          _buildFloatingOrbs(),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: _buildIllustrationSection(),
                    ),
                  ),
                  SlideTransition(
                    position: _slideAnimation,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: _buildFormCard(),
                    ),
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

  // ─── Animated Background ─────────────────────────────────────────────────
  Widget _buildAnimatedBackground() {
    return AnimatedBuilder(
      animation: _backgroundController,
      builder: (context, _) {
        final t = _backgroundController.value;
        return Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(
                math.sin(t * math.pi * 2) * 0.4,
                math.cos(t * math.pi * 2) * 0.4,
              ),
              radius: 1.6,
              colors: const [_bgMid, _bgDark, _bgDeep],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        );
      },
    );
  }

  // ─── Spark Particles ─────────────────────────────────────────────────────
  Widget _buildSparkParticles() {
    return AnimatedBuilder(
      animation: _particleController,
      builder: (context, _) {
        final size = MediaQuery.of(context).size;
        return Stack(
          children: _sparks.map((spark) {
            final progress = (_particleController.value + spark.offset) % 1.0;
            final x = spark.x * size.width;
            final y = size.height - (progress * size.height * 1.2);
            final opacity = progress < 0.1
                ? progress / 0.1
                : progress > 0.8
                ? (1.0 - progress) / 0.2
                : 1.0;
            return Positioned(
              left: x,
              top: y,
              child: Opacity(
                opacity: (opacity * spark.opacity).clamp(0.0, 1.0),
                child: Container(
                  width: spark.size,
                  height: spark.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: spark.isYellow ? _yellow : _orange,
                    boxShadow: [
                      BoxShadow(
                        color: (spark.isYellow ? _yellow : _orange)
                            .withOpacity(0.8),
                        blurRadius: spark.size * 2,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // ─── Floating Orbs ───────────────────────────────────────────────────────
  Widget _buildFloatingOrbs() {
    return AnimatedBuilder(
      animation: _floatingAnimation,
      builder: (context, _) {
        final f = _floatingAnimation.value;
        return Stack(
          children: [
            Positioned(top: 70 + f,      right: 25,  child: _buildOrb(90,  _orange.withOpacity(0.18))),
            Positioned(top: 160 - f,     left: 15,   child: _buildOrb(55,  _yellow.withOpacity(0.14))),
            Positioned(top: 300 + f*0.6, right: 55,  child: _buildOrb(38,  _orangeLight.withOpacity(0.20))),
            Positioned(top: 420 - f*0.8, left: 35,   child: _buildOrb(28,  _yellow.withOpacity(0.22))),
            Positioned(bottom: 240+f*0.5,right: 20,  child: _buildOrb(22,  _orange.withOpacity(0.25))),
            Positioned(bottom: 160-f*0.7,left: 50,   child: _buildOrb(18,  _yellowLight.withOpacity(0.20))),
          ],
        );
      },
    );
  }

  Widget _buildOrb(double size, Color color) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.7),
            blurRadius: size,
            spreadRadius: size * 0.15,
          ),
        ],
      ),
    );
  }

  // ─── Illustration Section ────────────────────────────────────────────────
  Widget _buildIllustrationSection() {
    return SizedBox(
      height: 270,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Glow halo behind icon
          Container(
            width: 210, height: 210,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [_orange.withOpacity(0.30), Colors.transparent],
              ),
            ),
          ),

          // Spinning gas station icon on entry
          AnimatedBuilder(
            animation: _floatingAnimation,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, _floatingAnimation.value * 0.5),
              child: child,
            ),
            child: AnimatedBuilder(
              animation: _iconRotateAnimation,
              builder: (context, child) => Transform.rotate(
                angle: _iconRotateAnimation.value,
                child: child,
              ),
              child: _buildLogoIcon(),
            ),
          ),

          // Title at bottom
          Positioned(
            bottom: 0,
            child: Column(
              children: [
                // Shimmer text
                AnimatedBuilder(
                  animation: _shimmerAnimation,
                  builder: (context, _) {
                    return ShaderMask(
                      shaderCallback: (bounds) => LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: const [
                          _orange, _yellow, Colors.white, _yellow, _orange,
                        ],
                        stops: [
                          0.0,
                          (_shimmerAnimation.value - 0.3).clamp(0.0, 1.0),
                          _shimmerAnimation.value.clamp(0.0, 1.0),
                          (_shimmerAnimation.value + 0.3).clamp(0.0, 1.0),
                          1.0,
                        ],
                      ).createShader(bounds),
                      child: const Text(
                        'GOPumpreport',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  'Sign in to access your account',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.5),
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoIcon() {
    return Container(
      width: 100, height: 100,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [_orange, _yellow],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(color: _orange.withOpacity(0.6), blurRadius: 30, spreadRadius: 4),
          BoxShadow(color: _yellow.withOpacity(0.3), blurRadius: 60, spreadRadius: 8),
        ],
      ),
      child: const Icon(Icons.local_gas_station, color: Colors.white, size: 48),
    );
  }

  // ─── Form Card ───────────────────────────────────────────────────────────
  Widget _buildFormCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 22),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF1C0A00).withOpacity(0.85),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: _orange.withOpacity(0.20), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _orange.withOpacity(0.15),
            blurRadius: 50,
            spreadRadius: -5,
            offset: const Offset(0, 20),
          ),
          BoxShadow(
            color: _yellow.withOpacity(0.08),
            blurRadius: 30,
            spreadRadius: -10,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel('Email Address'),
          const SizedBox(height: 8),
          _buildTextField(
            controller: _emailController,
            hint: 'you@example.com',
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            focusNode: _emailFocusNode,
            isFocused: _emailFocused,
            onSubmitted: (_) =>
                FocusScope.of(context).requestFocus(_passwordFocusNode),
          ),

          const SizedBox(height: 20),

          _buildLabel('Password'),
          const SizedBox(height: 8),
          _buildTextField(
            controller: _passwordController,
            hint: '••••••••••',
            prefixIcon: Icons.vpn_key_outlined,
            isPassword: true,
            textInputAction: TextInputAction.done,
            focusNode: _passwordFocusNode,
            isFocused: _passwordFocused,
            onSubmitted: (_) => _submitForm(),
          ),

          // Forgot password
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {}, // TODO: forgot password
              style: TextButton.styleFrom(
                  padding: const EdgeInsets.only(top: 8, bottom: 4)),
              child: ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [_orange, _yellow],
                ).createShader(bounds),
                child: const Text(
                  'Forgot Password?',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),
          _buildSignInButton(),
          const SizedBox(height: 28),

          // Divider
          _buildDivider('or'),
          const SizedBox(height: 20),

          // Sign up
          Center(
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  PageRouteBuilder(
                    pageBuilder: (_, animation, __) => const RegisterPage(),
                    transitionsBuilder: (_, animation, __, child) {
                      return SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(1, 0),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(
                            parent: animation, curve: Curves.easeOutCubic)),
                        child: child,
                      );
                    },
                  ),
                );
              },
              child: RichText(
                text: TextSpan(
                  text: "Don't have an account? ",
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.5), fontSize: 14),
                  children: const [
                    TextSpan(
                      text: 'Create Account',
                      style: TextStyle(
                        color: _orange,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // ─── Form Helpers ─────────────────────────────────────────────────────────
  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withOpacity(0.75),
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData prefixIcon,
    bool isPassword = false,
    bool isFocused = false,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
    FocusNode? focusNode,
    ValueChanged<String>? onSubmitted,
  }) {
    return AnimatedBuilder(
      animation: _fieldWaveAnimation,
      builder: (context, child) {
        final glowOpacity = isFocused ? _fieldWaveAnimation.value * 0.4 : 0.0;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: _orange.withOpacity(glowOpacity),
                blurRadius: 20,
                spreadRadius: 1,
              ),
              BoxShadow(
                color: _yellow.withOpacity(glowOpacity * 0.5),
                blurRadius: 35,
                spreadRadius: -2,
              ),
            ],
          ),
          child: child,
        );
      },
      child: TextField(
        controller: controller,
        obscureText: isPassword && _obscurePassword,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        focusNode: focusNode,
        onSubmitted: onSubmitted,
        style: const TextStyle(color: Colors.white, fontSize: 15, letterSpacing: 0.3),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 15),
          filled: true,
          fillColor: Colors.white.withOpacity(0.05),
          prefixIcon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Icon(
              prefixIcon,
              key: ValueKey(isFocused),
              color: isFocused ? _orange : Colors.white.withOpacity(0.4),
              size: 20,
            ),
          ),
          suffixIcon: isPassword
              ? GestureDetector(
            onTap: () =>
                setState(() => _obscurePassword = !_obscurePassword),
            child: Icon(
              _obscurePassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: Colors.white.withOpacity(0.4),
              size: 20,
            ),
          )
              : null,
          contentPadding:
          const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide:
            BorderSide(color: _orange.withOpacity(0.15), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _orange, width: 2.0),
          ),
        ),
      ),
    );
  }

  Widget _buildSignInButton() {
    return ScaleTransition(
      scale: _buttonPulse,
      child: GestureDetector(
        onTap: _isLoading ? null : _submitForm,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: double.infinity,
          height: 58,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_orange, _orangeLight, _yellow],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: _isLoading
                ? []
                : [
              BoxShadow(
                color: _orange.withOpacity(0.55),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: _yellow.withOpacity(0.25),
                blurRadius: 45,
                offset: const Offset(0, 15),
              ),
            ],
          ),
          child: Center(
            child: _isLoading
                ? const SizedBox(
              width: 26, height: 26,
              child: CircularProgressIndicator(
                color: Colors.white, strokeWidth: 2.5,
              ),
            )
                : Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.local_gas_station,
                    color: Colors.white, size: 20),
                SizedBox(width: 10),
                Text(
                  'Sign In',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDivider(String text) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.transparent, _orange.withOpacity(0.25)],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white.withOpacity(0.35),
              fontSize: 12,
              letterSpacing: 1,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_orange.withOpacity(0.25), Colors.transparent],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Spark particle data model ────────────────────────────────────────────────
class _Spark {
  final double x;
  final double offset;
  final double size;
  final double opacity;
  final bool isYellow;

  _Spark(int seed)
      : x       = (seed * 0.0593 + 0.05) % 1.0,
        offset  = (seed * 0.137)  % 1.0,
        size    = 2.0 + (seed % 4) * 1.2,
        opacity = 0.3 + (seed % 5) * 0.14,
        isYellow = seed % 3 == 0;
}