import 'package:flutter/material.dart';
import 'dart:math' as math;

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage>
    with TickerProviderStateMixin {

  // ── Theme ────────────────────────────────────────────────────────────────
  static const _orange      = Color(0xFFFF6600);
  static const _orangeLight = Color(0xFFFF8C00);
  static const _yellow      = Color(0xFFFFD000);
  static const _bgDeep      = Color(0xFF0D0500);
  static const _bgMid       = Color(0xFF2E1200);
  static const _bgDark      = Color(0xFF1A0A00);

  // ── Controllers ──────────────────────────────────────────────────────────
  late AnimationController _backgroundController; // slow radial bg pulse
  late AnimationController _entryController;      // card + content slide-in
  late AnimationController _iconController;       // lock icon bounce + spin
  late AnimationController _floatingController;   // orbs float
  late AnimationController _shimmerController;    // title shimmer
  late AnimationController _particleController;   // spark particles
  late AnimationController _pulseController;      // phone box glow pulse
  late AnimationController _backBtnController;    // back button press scale

  // ── Animations ───────────────────────────────────────────────────────────
  late Animation<double>  _bgAnim;
  late Animation<double>  _fadeAnim;
  late Animation<Offset>  _slideAnim;
  late Animation<double>  _scaleAnim;
  late Animation<double>  _iconBounce;
  late Animation<double>  _iconSpin;
  late Animation<double>  _floatAnim;
  late Animation<double>  _shimmerAnim;
  late Animation<double>  _pulseAnim;
  late Animation<double>  _backBtnScale;

  // ── Spark data ───────────────────────────────────────────────────────────
  final List<_Spark> _sparks = List.generate(20, (i) => _Spark(i));

  @override
  void initState() {
    super.initState();

    _backgroundController = AnimationController(
      vsync: this, duration: const Duration(seconds: 10),
    )..repeat(reverse: true);

    _entryController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200),
    );

    _iconController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400),
    );

    _floatingController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3500),
    )..repeat(reverse: true);

    _shimmerController = AnimationController(
      vsync: this, duration: const Duration(seconds: 2),
    )..repeat();

    _particleController = AnimationController(
      vsync: this, duration: const Duration(seconds: 4),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _backBtnController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 150),
    );

    // ── Wire animations ──
    _bgAnim = CurvedAnimation(parent: _backgroundController, curve: Curves.easeInOut);

    _fadeAnim = CurvedAnimation(parent: _entryController, curve: Curves.easeOut);

    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic));

    _scaleAnim = Tween<double>(begin: 0.80, end: 1.0)
        .animate(CurvedAnimation(parent: _entryController, curve: Curves.easeOutBack));

    // Lock icon: scale from 0 → overshoot → settle (elastic)
    _iconBounce = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _iconController, curve: Curves.elasticOut));

    // Lock icon: one full rotation on entry
    _iconSpin = Tween<double>(begin: 0.0, end: 2 * math.pi)
        .animate(CurvedAnimation(
        parent: _iconController,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOut)));

    _floatAnim = Tween<double>(begin: -10.0, end: 10.0)
        .animate(CurvedAnimation(parent: _floatingController, curve: Curves.easeInOut));

    _shimmerAnim = Tween<double>(begin: -1.0, end: 2.0)
        .animate(CurvedAnimation(parent: _shimmerController, curve: Curves.easeInOut));

    _pulseAnim = Tween<double>(begin: 0.5, end: 1.0)
        .animate(CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));

    _backBtnScale = Tween<double>(begin: 1.0, end: 0.93)
        .animate(CurvedAnimation(parent: _backBtnController, curve: Curves.easeInOut));

    // Stagger entry
    Future.delayed(const Duration(milliseconds: 80), () {
      if (mounted) {
        _entryController.forward();
        _iconController.forward();
      }
    });
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    _entryController.dispose();
    _iconController.dispose();
    _floatingController.dispose();
    _shimmerController.dispose();
    _particleController.dispose();
    _pulseController.dispose();
    _backBtnController.dispose();
    super.dispose();
  }

  Future<void> _handleBack() async {
    await _backBtnController.forward();
    await _backBtnController.reverse();
    if (mounted) Navigator.pop(context);
  }

  // ── Build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDeep,
      body: Stack(
        children: [
          _buildBackground(),
          _buildParticles(),
          _buildOrbs(),
          SafeArea(
            child: Column(
              children: [
                _buildAppBar(),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 20),
                      child: SlideTransition(
                        position: _slideAnim,
                        child: FadeTransition(
                          opacity: _fadeAnim,
                          child: ScaleTransition(
                            scale: _scaleAnim,
                            child: _buildCard(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Animated background ───────────────────────────────────────────────────
  Widget _buildBackground() {
    return AnimatedBuilder(
      animation: _bgAnim,
      builder: (_, __) => Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(
              math.sin(_bgAnim.value * math.pi * 2) * 0.4,
              math.cos(_bgAnim.value * math.pi * 2) * 0.4,
            ),
            radius: 1.6,
            colors: const [_bgMid, _bgDark, _bgDeep],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
      ),
    );
  }

  // ── Spark particles ───────────────────────────────────────────────────────
  Widget _buildParticles() {
    return AnimatedBuilder(
      animation: _particleController,
      builder: (context, _) {
        final size = MediaQuery.of(context).size;
        return Stack(
          children: _sparks.map((s) {
            final p = (_particleController.value + s.offset) % 1.0;
            final opacity = p < 0.1
                ? p / 0.1
                : p > 0.8
                ? (1.0 - p) / 0.2
                : 1.0;
            return Positioned(
              left: s.x * size.width,
              top: size.height - p * size.height * 1.2,
              child: Opacity(
                opacity: (opacity * s.opacity).clamp(0.0, 1.0),
                child: Container(
                  width: s.size,
                  height: s.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: s.isYellow ? _yellow : _orange,
                    boxShadow: [
                      BoxShadow(
                        color: (s.isYellow ? _yellow : _orange).withOpacity(0.9),
                        blurRadius: s.size * 2,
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

  // ── Floating orbs ─────────────────────────────────────────────────────────
  Widget _buildOrbs() {
    return AnimatedBuilder(
      animation: _floatAnim,
      builder: (_, __) {
        final f = _floatAnim.value;
        return Stack(
          children: [
            Positioned(top: 60 + f,       right: 20,  child: _orb(85, _orange.withOpacity(0.18))),
            Positioned(top: 140 - f,      left: 15,   child: _orb(50, _yellow.withOpacity(0.15))),
            Positioned(top: 300 + f*0.6,  right: 50,  child: _orb(36, _orangeLight.withOpacity(0.20))),
            Positioned(bottom: 200 + f,   left: 30,   child: _orb(28, _yellow.withOpacity(0.22))),
            Positioned(bottom: 120 - f,   right: 40,  child: _orb(20, _orange.withOpacity(0.28))),
          ],
        );
      },
    );
  }

  Widget _orb(double size, Color color) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color,
      boxShadow: [BoxShadow(color: color.withOpacity(0.7), blurRadius: size, spreadRadius: size * 0.15)],
    ),
  );

  // ── Custom AppBar ─────────────────────────────────────────────────────────
  Widget _buildAppBar() {
    return Container(
      height: 62,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_bgDark, _bgMid],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        border: Border(
          bottom: BorderSide(color: _orange.withOpacity(0.25), width: 1),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          // Animated back arrow
          GestureDetector(
            onTap: _handleBack,
            child: ScaleTransition(
              scale: _backBtnScale,
              child: Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _orange.withOpacity(0.15),
                  border: Border.all(color: _orange.withOpacity(0.4), width: 1),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: _orange, size: 18),
              ),
            ),
          ),
          Expanded(
            child: Center(
              // Shimmer on app bar title
              child: AnimatedBuilder(
                animation: _shimmerAnim,
                builder: (_, __) => ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: const [_orange, _yellow, Colors.white, _yellow, _orange],
                    stops: [
                      0.0,
                      (_shimmerAnim.value - 0.3).clamp(0.0, 1.0),
                      _shimmerAnim.value.clamp(0.0, 1.0),
                      (_shimmerAnim.value + 0.3).clamp(0.0, 1.0),
                      1.0,
                    ],
                  ).createShader(bounds),
                  child: const Text(
                    'Registration Info',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 54), // balance the back button
        ],
      ),
    );
  }

  // ── Card ──────────────────────────────────────────────────────────────────
  Widget _buildCard() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1C0A00).withOpacity(0.88),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _orange.withOpacity(0.22), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _orange.withOpacity(0.18),
            blurRadius: 50,
            spreadRadius: -5,
            offset: const Offset(0, 20),
          ),
          BoxShadow(
            color: _yellow.withOpacity(0.09),
            blurRadius: 30,
            spreadRadius: -8,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Animated lock icon ──
          _buildAnimatedIcon(),
          const SizedBox(height: 28),

          // ── Title with shimmer ──
          AnimatedBuilder(
            animation: _shimmerAnim,
            builder: (_, __) => ShaderMask(
              shaderCallback: (bounds) => LinearGradient(
                colors: const [_orange, _yellow, Colors.white, _yellow, _orange],
                stops: [
                  0.0,
                  (_shimmerAnim.value - 0.3).clamp(0.0, 1.0),
                  _shimmerAnim.value.clamp(0.0, 1.0),
                  (_shimmerAnim.value + 0.3).clamp(0.0, 1.0),
                  1.0,
                ],
              ).createShader(bounds),
              child: const Text(
                'Contact Admin for Registration',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // ── Body text ──
          Text(
            'To create your account, please contact the admin to get your email and password.',
            style: TextStyle(
              fontSize: 15,
              color: Colors.white.withOpacity(0.62),
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          // ── Pulsing phone box ──
          _buildPhoneBox(),
          const SizedBox(height: 32),

          // ── Back button ──
          _buildBackButton(),
        ],
      ),
    );
  }

  // ── Animated lock icon ────────────────────────────────────────────────────
  Widget _buildAnimatedIcon() {
    return AnimatedBuilder(
      animation: _iconController,
      builder: (_, __) {
        return Transform.scale(
          scale: _iconBounce.value,
          child: Transform.rotate(
            angle: _iconSpin.value,
            child: Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [_orange, _orangeLight, _yellow],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _orange.withOpacity(0.55),
                    blurRadius: 30,
                    spreadRadius: 4,
                  ),
                  BoxShadow(
                    color: _yellow.withOpacity(0.28),
                    blurRadius: 55,
                    spreadRadius: 6,
                  ),
                ],
              ),
              child: const Icon(Icons.lock_person, size: 50, color: Colors.white),
            ),
          ),
        );
      },
    );
  }

  // ── Pulsing phone box ─────────────────────────────────────────────────────
  Widget _buildPhoneBox() {
    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (_, child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        decoration: BoxDecoration(
          color: _orange.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _orange.withOpacity(_pulseAnim.value * 0.6),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: _orange.withOpacity(_pulseAnim.value * 0.25),
              blurRadius: 20,
              spreadRadius: 1,
            ),
            BoxShadow(
              color: _yellow.withOpacity(_pulseAnim.value * 0.12),
              blurRadius: 35,
              spreadRadius: -2,
            ),
          ],
        ),
        child: child,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Phone icon with subtle rotation wiggle via floatAnim
          AnimatedBuilder(
            animation: _floatAnim,
            builder: (_, child) => Transform.rotate(
              angle: _floatAnim.value * 0.015,
              child: child,
            ),
            child: const Icon(Icons.phone, color: _orange, size: 24),
          ),
          const SizedBox(width: 10),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [_orange, _yellow],
            ).createShader(bounds),
            child: const Text(
              '0551597865',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Back button ───────────────────────────────────────────────────────────
  Widget _buildBackButton() {
    return ScaleTransition(
      scale: _backBtnScale,
      child: GestureDetector(
        onTap: _handleBack,
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 36),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_orange, _orangeLight, _yellow],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: _orange.withOpacity(0.55),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: _yellow.withOpacity(0.22),
                blurRadius: 40,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 18),
              SizedBox(width: 10),
              Text(
                'Back',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Spark model ───────────────────────────────────────────────────────────────
class _Spark {
  final double x;
  final double offset;
  final double size;
  final double opacity;
  final bool isYellow;

  _Spark(int seed)
      : x        = (seed * 0.0593 + 0.05) % 1.0,
        offset   = (seed * 0.137) % 1.0,
        size     = 2.0 + (seed % 4) * 1.2,
        opacity  = 0.3 + (seed % 5) * 0.14,
        isYellow = seed % 3 == 0;
}