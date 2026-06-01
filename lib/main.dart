import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:otp_verification_app/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const OtpApp());
}

class OtpApp extends StatelessWidget {
  const OtpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OTP Verification',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.accentOrange,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
      ),
      home: const OtpVerificationScreen(),
    );
  }
}

enum OtpScreenState {
  idle,
  merging,
  orbSpinning,
  verifying,
  success,
}

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen>
    with TickerProviderStateMixin {
  // ── State ──────────────────────────────────────────────────────────────
  final List<String> _digits = List.filled(6, '');
  int _focusedIndex = 0;
  OtpScreenState _screenState = OtpScreenState.idle;

  // ── Animation Controllers ──────────────────────────────────────────────
  late final AnimationController _breathingCtrl;
  late final AnimationController _borderGradientCtrl;
  late final AnimationController _mergeCtrl;
  late final AnimationController _orbSpinCtrl;
  late final AnimationController _ringCtrl;
  late final AnimationController _checkCtrl;
  late final AnimationController _successPulseCtrl;
  late final AnimationController _particleCtrl;
  late final AnimationController _successFadeCtrl;
  late final AnimationController _bgGlowCtrl;
  late final AnimationController _continueBtnCtrl;

  // ── Animations ─────────────────────────────────────────────────────────
  late final Animation<double> _breathingAnim;
  late final Animation<double> _mergeSpacingAnim;
  late final Animation<double> _mergeScaleAnim;
  late final Animation<double> _orbRadiusAnim;
  late final Animation<double> _orbOpacityAnim;
  late final Animation<double> _ringProgressAnim;
  late final Animation<double> _checkProgressAnim;
  late final Animation<double> _successPulseAnim;
  late final Animation<double> _successFadeAnim;
  late final Animation<double> _continueBtnAnim;
  late final Animation<double> _bgGlowAnim;

  // ── Box scale animations (one per digit) ───────────────────────────────
  late final List<AnimationController> _boxScaleCtrls;
  late final List<Animation<double>> _boxScaleAnims;

  // ── Particle state ─────────────────────────────────────────────────────
  final List<_Particle> _particles = [];
  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _spawnParticles();
  }

  void _initAnimations() {
    // Breathing loop
    _breathingCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _breathingAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _breathingCtrl, curve: Curves.easeInOut),
    );

    // Rotating border gradient
    _borderGradientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    // Per-box scale bounce
    _boxScaleCtrls = List.generate(
      6,
      (i) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 300),
      ),
    );
    _boxScaleAnims = _boxScaleCtrls.map((ctrl) {
      return TweenSequence<double>([
        TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.18), weight: 40),
        TweenSequenceItem(tween: Tween(begin: 1.18, end: 0.94), weight: 30),
        TweenSequenceItem(tween: Tween(begin: 0.94, end: 1.0), weight: 30),
      ]).animate(CurvedAnimation(parent: ctrl, curve: Curves.easeOut));
    }).toList();

    // Merge sequence
    _mergeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _mergeSpacingAnim = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _mergeCtrl, curve: Curves.easeInCubic),
    );
    _mergeScaleAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.82), weight: 60),
      TweenSequenceItem(tween: Tween(begin: 0.82, end: 1.0), weight: 40),
    ]).animate(CurvedAnimation(parent: _mergeCtrl, curve: Curves.easeInOut));

    // Orb spin
    _orbSpinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    // Orb shape morph radius
    _orbRadiusAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _orbSpinCtrl,
          curve: const Interval(0.0, 0.5, curve: Curves.elasticOut)),
    );
    _orbOpacityAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _orbSpinCtrl,
          curve: const Interval(0.0, 0.3, curve: Curves.easeIn)),
    );

    // Ring scan
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _ringProgressAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ringCtrl, curve: Curves.easeInOut),
    );

    // Checkmark draw
    _checkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _checkProgressAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _checkCtrl, curve: Curves.easeOutCubic),
    );

    // Success pulse
    _successPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _successPulseAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _successPulseCtrl, curve: Curves.easeOut),
    );

    // Particles
    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );

    // Background glow breathe
    _bgGlowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _bgGlowAnim = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _bgGlowCtrl, curve: Curves.easeInOut),
    );

    // Success text fade
    _successFadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _successFadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _successFadeCtrl, curve: Curves.easeOut),
    );

    // Continue button slide
    _continueBtnCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _continueBtnAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _continueBtnCtrl, curve: Curves.easeOutBack),
    );
  }

  void _spawnParticles() {
    _particles.clear();
    for (int i = 0; i < 60; i++) {
      _particles.add(_Particle(
        x: _rng.nextDouble(),
        y: _rng.nextDouble(),
        size: _rng.nextDouble() * 3 + 1,
        speed: _rng.nextDouble() * 0.6 + 0.2,
        angle: _rng.nextDouble() * math.pi * 2,
        opacity: _rng.nextDouble() * 0.7 + 0.3,
        color:
            _rng.nextBool() ? AppColors.accentOrange : AppColors.successGreen,
        delay: _rng.nextDouble(),
      ));
    }
  }

  // ── Input handler ──────────────────────────────────────────────────────
  void _onDigitEntered(String digit) {
    if (_screenState != OtpScreenState.idle) return;
    if (_focusedIndex >= 6) return;

    HapticFeedback.lightImpact();
    setState(() {
      _digits[_focusedIndex] = digit;
    });
    _boxScaleCtrls[_focusedIndex].forward(from: 0);

    if (_focusedIndex < 5) {
      setState(() => _focusedIndex++);
    } else {
      // All 6 digits entered
      Future.delayed(
          const Duration(milliseconds: 200), _startVerificationSequence);
    }
  }

  void _onBackspace() {
    if (_screenState != OtpScreenState.idle) return;
    HapticFeedback.selectionClick();
    if (_digits[_focusedIndex].isNotEmpty) {
      setState(() => _digits[_focusedIndex] = '');
    } else if (_focusedIndex > 0) {
      setState(() {
        _focusedIndex--;
        _digits[_focusedIndex] = '';
      });
    }
  }

  // ── Premium verification sequence ─────────────────────────────────────
  Future<void> _startVerificationSequence() async {
    if (!mounted) return;
    HapticFeedback.mediumImpact();

    // STEP 1-4: Lock and merge
    setState(() => _screenState = OtpScreenState.merging);
    await _mergeCtrl.forward();

    // STEP 5-6: Morph to orb + spin
    if (!mounted) return;
    setState(() => _screenState = OtpScreenState.orbSpinning);
    _orbSpinCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 400));

    // STEP 7-8: Ring verification scan
    if (!mounted) return;
    setState(() => _screenState = OtpScreenState.verifying);
    await _ringCtrl.forward();

    // STEP 9: Checkmark morph
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    await _checkCtrl.forward();

    // STEP 10: Green pulse
    if (!mounted) return;
    _successPulseCtrl.forward();

    // STEP 11: Particles burst
    _spawnParticles();
    _particleCtrl.forward(from: 0);

    // STEP 12: Success text + button
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() => _screenState = OtpScreenState.success);
    _successFadeCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 200));
    _continueBtnCtrl.forward();
  }

  @override
  void dispose() {
    _breathingCtrl.dispose();
    _borderGradientCtrl.dispose();
    _mergeCtrl.dispose();
    _orbSpinCtrl.dispose();
    _ringCtrl.dispose();
    _checkCtrl.dispose();
    _successPulseCtrl.dispose();
    _particleCtrl.dispose();
    _bgGlowCtrl.dispose();
    _successFadeCtrl.dispose();
    _continueBtnCtrl.dispose();
    for (final c in _boxScaleCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  // ── Build ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Ambient background glow
          _AmbientBackground(glowAnim: _bgGlowAnim, screenState: _screenState),

          // Particle layer (success only)
          if (_screenState == OtpScreenState.success)
            _ParticleLayer(
              particles: _particles,
              ctrl: _particleCtrl,
              size: size,
            ),

          // Success pulse rings
          if (_screenState == OtpScreenState.success)
            _SuccessPulseRings(animation: _successPulseAnim, size: size),

          // Main content
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 2),
                _HeaderSection(screenState: _screenState),
                const Spacer(flex: 1),

                // Central animation zone
                SizedBox(
                  height: 220,
                  child: _CentralAnimationZone(
                    digits: _digits,
                    focusedIndex: _focusedIndex,
                    screenState: _screenState,
                    breathingAnim: _breathingAnim,
                    borderGradientCtrl: _borderGradientCtrl,
                    mergeSpacingAnim: _mergeSpacingAnim,
                    mergeScaleAnim: _mergeScaleAnim,
                    orbRadiusAnim: _orbRadiusAnim,
                    orbOpacityAnim: _orbOpacityAnim,
                    orbSpinCtrl: _orbSpinCtrl,
                    ringProgressAnim: _ringProgressAnim,
                    checkProgressAnim: _checkProgressAnim,
                    boxScaleAnims: _boxScaleAnims,
                  ),
                ),

                const Spacer(flex: 1),

                // Success text block
                if (_screenState == OtpScreenState.success)
                  _SuccessTextBlock(fadeAnim: _successFadeAnim)
                else
                  _ResendSection(screenState: _screenState),

                const Spacer(flex: 1),

                // Keyboard (hidden in success)
                if (_screenState == OtpScreenState.idle)
                  _PremiumKeyboard(
                    onDigit: _onDigitEntered,
                    onBackspace: _onBackspace,
                  ),

                // Continue button
                if (_screenState == OtpScreenState.success)
                  _ContinueButton(animation: _continueBtnAnim),

                const Spacer(flex: 2),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  AMBIENT BACKGROUND
// ════════════════════════════════════════════════════════════════════════════

class _AmbientBackground extends StatelessWidget {
  final Animation<double> glowAnim;
  final OtpScreenState screenState;

  const _AmbientBackground({required this.glowAnim, required this.screenState});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return AnimatedBuilder(
      animation: glowAnim,
      builder: (context, _) {
        final isSuccess = screenState == OtpScreenState.success;
        return Stack(
          children: [
            // Top radial glow
            Positioned(
              top: -size.height * 0.1,
              left: -size.width * 0.2,
              child: Container(
                width: size.width * 1.4,
                height: size.height * 0.55,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      (isSuccess
                              ? AppColors.successGreen
                              : AppColors.accentOrange)
                          .withOpacity(0.07 * glowAnim.value),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Bottom accent
            Positioned(
              bottom: -size.height * 0.1,
              right: -size.width * 0.3,
              child: Container(
                width: size.width * 1.2,
                height: size.height * 0.4,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.accentGold.withOpacity(0.04 * glowAnim.value),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Subtle grid lines
            CustomPaint(
              size: size,
              painter: _GridPainter(),
            ),
          ],
        );
      },
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.white.withOpacity(0.025)
      ..strokeWidth = 0.5;

    const step = 40.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => false;
}

// ════════════════════════════════════════════════════════════════════════════
//  HEADER SECTION
// ════════════════════════════════════════════════════════════════════════════

class _HeaderSection extends StatelessWidget {
  final OtpScreenState screenState;
  const _HeaderSection({required this.screenState});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          // Logo chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.white10),
              color: AppColors.white10,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.accentOrange,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'VAULT SECURE',
                  style: TextStyle(
                    color: AppColors.white70,
                    fontSize: 10,
                    letterSpacing: 2.5,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [AppColors.white, AppColors.accentGold],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(bounds),
            child: const Text(
              'Verification\nCode',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 40,
                fontWeight: FontWeight.w800,
                height: 1.1,
                letterSpacing: -1.5,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Enter the 6-digit code sent to your phone',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.white.withOpacity(0.45),
              fontSize: 15,
              height: 1.5,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  CENTRAL ANIMATION ZONE — orchestrates all visual states
// ════════════════════════════════════════════════════════════════════════════

class _CentralAnimationZone extends StatelessWidget {
  final List<String> digits;
  final int focusedIndex;
  final OtpScreenState screenState;
  final Animation<double> breathingAnim;
  final AnimationController borderGradientCtrl;
  final Animation<double> mergeSpacingAnim;
  final Animation<double> mergeScaleAnim;
  final Animation<double> orbRadiusAnim;
  final Animation<double> orbOpacityAnim;
  final AnimationController orbSpinCtrl;
  final Animation<double> ringProgressAnim;
  final Animation<double> checkProgressAnim;
  final List<Animation<double>> boxScaleAnims;

  const _CentralAnimationZone({
    required this.digits,
    required this.focusedIndex,
    required this.screenState,
    required this.breathingAnim,
    required this.borderGradientCtrl,
    required this.mergeSpacingAnim,
    required this.mergeScaleAnim,
    required this.orbRadiusAnim,
    required this.orbOpacityAnim,
    required this.orbSpinCtrl,
    required this.ringProgressAnim,
    required this.checkProgressAnim,
    required this.boxScaleAnims,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        breathingAnim,
        borderGradientCtrl,
        mergeSpacingAnim,
        orbSpinCtrl,
        ringProgressAnim,
        checkProgressAnim,
        ...boxScaleAnims,
      ]),
      builder: (context, _) {
        // ── Success / Check state ────────────────────────────────────────
        if (screenState == OtpScreenState.success ||
            checkProgressAnim.value > 0) {
          return _SuccessOrbWidget(
            checkProgress: checkProgressAnim.value,
            ringProgress: ringProgressAnim.value,
            spinCtrl: orbSpinCtrl,
            orbOpacity: orbOpacityAnim.value,
          );
        }

        // ── Verifying ring state ─────────────────────────────────────────
        if (screenState == OtpScreenState.verifying) {
          return _VerifyingRingWidget(
            ringProgress: ringProgressAnim.value,
            spinCtrl: orbSpinCtrl,
          );
        }

        // ── Orb spinning state ───────────────────────────────────────────
        if (screenState == OtpScreenState.orbSpinning) {
          return _OrbWidget(
            spinCtrl: orbSpinCtrl,
            orbRadius: orbRadiusAnim.value,
            orbOpacity: orbOpacityAnim.value,
          );
        }

        // ── Merging state ────────────────────────────────────────────────
        if (screenState == OtpScreenState.merging) {
          return _MergingBoxes(
            digits: digits,
            mergeSpacing: mergeSpacingAnim.value,
            mergeScale: mergeScaleAnim.value,
          );
        }

        // ── Idle OTP boxes ───────────────────────────────────────────────
        return _OtpBoxRow(
          digits: digits,
          focusedIndex: focusedIndex,
          breathingAnim: breathingAnim,
          borderGradientCtrl: borderGradientCtrl,
          boxScaleAnims: boxScaleAnims,
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  OTP BOX ROW (idle state)
// ════════════════════════════════════════════════════════════════════════════

class _OtpBoxRow extends StatelessWidget {
  final List<String> digits;
  final int focusedIndex;
  final Animation<double> breathingAnim;
  final AnimationController borderGradientCtrl;
  final List<Animation<double>> boxScaleAnims;

  const _OtpBoxRow({
    required this.digits,
    required this.focusedIndex,
    required this.breathingAnim,
    required this.borderGradientCtrl,
    required this.boxScaleAnims,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(6, (i) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Transform.scale(
              scale: boxScaleAnims[i].value,
              child: _OtpBox(
                digit: digits[i],
                isFocused: focusedIndex == i,
                breathingAnim: breathingAnim,
                borderGradientCtrl: borderGradientCtrl,
                index: i,
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _OtpBox extends StatelessWidget {
  final String digit;
  final bool isFocused;
  final Animation<double> breathingAnim;
  final AnimationController borderGradientCtrl;
  final int index;

  const _OtpBox({
    required this.digit,
    required this.isFocused,
    required this.breathingAnim,
    required this.borderGradientCtrl,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final hasDot = digit.isNotEmpty;
    final breathe = breathingAnim.value;
    final glowIntensity =
        isFocused ? (0.4 + breathe * 0.35) : (hasDot ? 0.25 : 0.0);

    return AnimatedBuilder(
      animation: borderGradientCtrl,
      builder: (context, _) {
        final angle =
            borderGradientCtrl.value * math.pi * 2 + (index * math.pi / 3);
        return Container(
          width: 48,
          height: 60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: AppColors.surfaceElevated,
            boxShadow: [
              if (isFocused)
                BoxShadow(
                  color: AppColors.accentOrange.withOpacity(glowIntensity),
                  blurRadius: 20 + breathe * 10,
                  spreadRadius: 0,
                ),
              if (hasDot && !isFocused)
                BoxShadow(
                  color: AppColors.accentOrange.withOpacity(0.2),
                  blurRadius: 12,
                  spreadRadius: 0,
                ),
            ],
          ),
          child: CustomPaint(
            painter: _BoxBorderPainter(
              progress: borderGradientCtrl.value,
              angle: angle,
              isFocused: isFocused,
              hasDot: hasDot,
              breathe: breathe,
            ),
            child: Center(
              child: hasDot
                  ? _GlowingDot(breathe: isFocused ? breathe : 0.5)
                  : isFocused
                      ? _BlinkingCursor(breathe: breathe)
                      : const SizedBox.shrink(),
            ),
          ),
        );
      },
    );
  }
}

class _GlowingDot extends StatelessWidget {
  final double breathe;
  const _GlowingDot({required this.breathe});

  @override
  Widget build(BuildContext context) {
    final size = 12.0 + breathe * 2;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          colors: [AppColors.accentGold, AppColors.accentOrange],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.accentOrange.withOpacity(0.6),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}

class _BlinkingCursor extends StatelessWidget {
  final double breathe;
  const _BlinkingCursor({required this.breathe});

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: breathe > 0.5 ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 100),
      child: Container(
        width: 2,
        height: 24,
        decoration: BoxDecoration(
          color: AppColors.accentOrange,
          borderRadius: BorderRadius.circular(1),
          boxShadow: [
            BoxShadow(
              color: AppColors.accentOrange.withOpacity(0.8),
              blurRadius: 6,
            ),
          ],
        ),
      ),
    );
  }
}

class _BoxBorderPainter extends CustomPainter {
  final double progress;
  final double angle;
  final bool isFocused;
  final bool hasDot;
  final double breathe;

  const _BoxBorderPainter({
    required this.progress,
    required this.angle,
    required this.isFocused,
    required this.hasDot,
    required this.breathe,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(15.5));

    if (isFocused) {
      // Animated gradient border
      final sweep = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = SweepGradient(
          startAngle: angle,
          endAngle: angle + math.pi * 2,
          colors: [
            Colors.transparent,
            AppColors.accentOrange.withOpacity(0.3),
            AppColors.accentGold,
            AppColors.accentOrange,
            AppColors.accentGold.withOpacity(0.5),
            Colors.transparent,
          ],
        ).createShader(rect);
      canvas.drawRRect(rrect, sweep);
    } else if (hasDot) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = AppColors.accentOrange.withOpacity(0.4);
      canvas.drawRRect(rrect, paint);
    } else {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = AppColors.white10;
      canvas.drawRRect(rrect, paint);
    }
  }

  @override
  bool shouldRepaint(_BoxBorderPainter old) =>
      old.progress != progress ||
      old.isFocused != isFocused ||
      old.hasDot != hasDot ||
      old.breathe != breathe;
}

// ════════════════════════════════════════════════════════════════════════════
//  MERGING BOXES
// ════════════════════════════════════════════════════════════════════════════

class _MergingBoxes extends StatelessWidget {
  final List<String> digits;
  final double mergeSpacing;
  final double mergeScale;

  const _MergingBoxes({
    required this.digits,
    required this.mergeSpacing,
    required this.mergeScale,
  });

  @override
  Widget build(BuildContext context) {
    final spacing = 5.0 + (mergeSpacing * -3.0); // goes from 5→-3 (overlap)
    return Center(
      child: Transform.scale(
        scale: mergeScale,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(6, (i) {
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: math.max(0, spacing)),
              child: Container(
                width: 48,
                height: 60,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(
                      16.0 * mergeSpacing + 30 * (1 - mergeSpacing)),
                  color: AppColors.surfaceElevated,
                  border: Border.all(
                    color: AppColors.accentOrange.withOpacity(0.6),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accentOrange
                          .withOpacity(0.3 * (1 - mergeSpacing)),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Center(
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [AppColors.accentGold, AppColors.accentOrange],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  ORB WIDGET
// ════════════════════════════════════════════════════════════════════════════

class _OrbWidget extends StatelessWidget {
  final AnimationController spinCtrl;
  final double orbRadius;
  final double orbOpacity;

  const _OrbWidget({
    required this.spinCtrl,
    required this.orbRadius,
    required this.orbOpacity,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: spinCtrl,
        builder: (context, _) {
          return Opacity(
            opacity: orbOpacity.clamp(0, 1),
            child: CustomPaint(
              painter: _OrbPainter(
                spinProgress: spinCtrl.value,
                radius: orbRadius,
              ),
              size: const Size(160, 160),
            ),
          );
        },
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  final double spinProgress;
  final double radius;

  _OrbPainter({required this.spinProgress, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = 55.0 * radius;

    // Outer glow layers
    for (int i = 3; i >= 1; i--) {
      final glowPaint = Paint()
        ..color = AppColors.accentOrange.withOpacity(0.06 * i)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 20.0 * i);
      canvas.drawCircle(center, r + 10.0 * i, glowPaint);
    }

    // Core orb gradient
    final orbPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.accentGold,
          AppColors.accentOrange,
          AppColors.accentOrange.withOpacity(0.4),
        ],
        stops: const [0.0, 0.6, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, orbPaint);

    // Energy rings spinning
    for (int ring = 0; ring < 3; ring++) {
      final ringAngle = spinProgress * math.pi * 4 + ring * math.pi * 2 / 3;
      final ringRadius = r * (0.7 + ring * 0.15);
      final ringPaint = Paint()
        ..color = AppColors.accentGold.withOpacity(0.5 - ring * 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

      final sweepPaint = Paint()
        ..shader = SweepGradient(
          startAngle: ringAngle,
          endAngle: ringAngle + math.pi,
          colors: [Colors.transparent, AppColors.accentGold],
        ).createShader(Rect.fromCircle(center: center, radius: ringRadius))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      canvas.drawCircle(center, ringRadius, ringPaint);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: ringRadius),
        ringAngle,
        math.pi,
        false,
        sweepPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_OrbPainter old) =>
      old.spinProgress != spinProgress || old.radius != radius;
}

// ════════════════════════════════════════════════════════════════════════════
//  VERIFYING RING
// ════════════════════════════════════════════════════════════════════════════

class _VerifyingRingWidget extends StatelessWidget {
  final double ringProgress;
  final AnimationController spinCtrl;

  const _VerifyingRingWidget({
    required this.ringProgress,
    required this.spinCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CustomPaint(
        painter: _VerifyingRingPainter(
          ringProgress: ringProgress,
          spinProgress: spinCtrl.value,
        ),
        size: const Size(180, 180),
      ),
    );
  }
}

class _VerifyingRingPainter extends CustomPainter {
  final double ringProgress;
  final double spinProgress;

  _VerifyingRingPainter({
    required this.ringProgress,
    required this.spinProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = 55.0;

    // Orb core
    final orbPaint = Paint()
      ..shader = RadialGradient(
        colors: [AppColors.accentGold, AppColors.accentOrange],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, orbPaint);

    // Glow
    final glowPaint = Paint()
      ..color = AppColors.accentOrange.withOpacity(0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
    canvas.drawCircle(center, r + 10, glowPaint);

    // Outer scanning ring
    const ringR = 78.0;
    final trackPaint = Paint()
      ..color = AppColors.white10
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, ringR, trackPaint);

    // Scan arc
    final scanPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: -math.pi / 2 + math.pi * 2 * ringProgress,
        colors: [
          AppColors.accentOrange.withOpacity(0.1),
          AppColors.accentGold,
          AppColors.accentOrange,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: ringR))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: ringR),
      -math.pi / 2,
      math.pi * 2 * ringProgress,
      false,
      scanPaint,
    );

    // Scan dot at tip
    if (ringProgress > 0.01) {
      final tipAngle = -math.pi / 2 + math.pi * 2 * ringProgress;
      final tipPos = Offset(
        center.dx + ringR * math.cos(tipAngle),
        center.dy + ringR * math.sin(tipAngle),
      );
      final dotPaint = Paint()
        ..color = AppColors.accentGold
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(tipPos, 4, dotPaint);
    }

    // Secondary ring dots
    for (int i = 0; i < 12; i++) {
      final dotAngle = (i / 12) * math.pi * 2 + spinProgress * math.pi;
      final dotPos = Offset(
        center.dx + 70 * math.cos(dotAngle),
        center.dy + 70 * math.sin(dotAngle),
      );
      final dotPaint = Paint()
        ..color = AppColors.accentOrange.withOpacity(0.2 + (i % 3) * 0.1);
      canvas.drawCircle(dotPos, 1.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_VerifyingRingPainter old) =>
      old.ringProgress != ringProgress || old.spinProgress != spinProgress;
}

// ════════════════════════════════════════════════════════════════════════════
//  SUCCESS ORB → CHECKMARK MORPH
// ════════════════════════════════════════════════════════════════════════════

class _SuccessOrbWidget extends StatelessWidget {
  final double checkProgress;
  final double ringProgress;
  final AnimationController spinCtrl;
  final double orbOpacity;

  const _SuccessOrbWidget({
    required this.checkProgress,
    required this.ringProgress,
    required this.spinCtrl,
    required this.orbOpacity,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CustomPaint(
        painter: _SuccessOrbPainter(
          checkProgress: checkProgress,
          ringProgress: ringProgress,
        ),
        size: const Size(200, 200),
      ),
    );
  }
}

class _SuccessOrbPainter extends CustomPainter {
  final double checkProgress;
  final double ringProgress;

  _SuccessOrbPainter({required this.checkProgress, required this.ringProgress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Morph color from orange to green
    final orbColor = Color.lerp(
      AppColors.accentOrange,
      AppColors.successGreen,
      checkProgress,
    )!;

    final r = 55.0;

    // Expanding success rings
    if (checkProgress > 0.5) {
      for (int i = 1; i <= 3; i++) {
        final ringR = r + 15.0 * i * checkProgress;
        final ringOpacity = (1 - checkProgress * 0.5) * (0.4 - i * 0.1);
        final ringPaint = Paint()
          ..color = AppColors.successGreen.withOpacity(ringOpacity.clamp(0, 1))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        canvas.drawCircle(center, ringR, ringPaint);
      }
    }

    // Glow halo
    final glowPaint = Paint()
      ..color = orbColor.withOpacity(0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 25);
    canvas.drawCircle(center, r + 12, glowPaint);

    // Orb background
    final bgPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          orbColor.withOpacity(0.9),
          orbColor.withOpacity(0.4),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, bgPaint);

    // Completed ring
    final completedRingPaint = Paint()
      ..color = AppColors.successGreen.withOpacity(checkProgress)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(center, 72, completedRingPaint);

    // Checkmark
    if (checkProgress > 0) {
      _drawCheckmark(canvas, center, checkProgress);
    }
  }

  void _drawCheckmark(Canvas canvas, Offset center, double progress) {
    // Checkmark path: two segments
    // Point A (left bottom): center + (-18, 2)
    // Point B (middle bottom): center + (-5, 15)
    // Point C (right top): center + (18, -14)

    final a = center + const Offset(-18, 2);
    final b = center + const Offset(-5, 15);
    final c = center + const Offset(18, -14);

    final paint = Paint()
      ..color = Colors.white.withOpacity(math.min(1.0, progress * 1.5))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter =
          MaskFilter.blur(BlurStyle.normal, (1 - progress).clamp(0, 1) * 3);

    final totalLen = (b - a).distance + (c - b).distance;
    final drawn = progress * totalLen;
    final seg1Len = (b - a).distance;

    final path = Path();
    if (drawn <= seg1Len) {
      final t = drawn / seg1Len;
      path.moveTo(a.dx, a.dy);
      path.lineTo(
        a.dx + (b.dx - a.dx) * t,
        a.dy + (b.dy - a.dy) * t,
      );
    } else {
      path.moveTo(a.dx, a.dy);
      path.lineTo(b.dx, b.dy);
      final t2 = (drawn - seg1Len) / (c - b).distance;
      path.lineTo(
        b.dx + (c.dx - b.dx) * t2,
        b.dy + (c.dy - b.dy) * t2,
      );
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SuccessOrbPainter old) =>
      old.checkProgress != checkProgress || old.ringProgress != ringProgress;
}

// ════════════════════════════════════════════════════════════════════════════
//  SUCCESS PULSE RINGS
// ════════════════════════════════════════════════════════════════════════════

class _SuccessPulseRings extends StatelessWidget {
  final Animation<double> animation;
  final Size size;

  const _SuccessPulseRings({required this.animation, required this.size});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return CustomPaint(
          painter: _PulseRingPainter(progress: animation.value),
          size: size,
        );
      },
    );
  }
}

class _PulseRingPainter extends CustomPainter {
  final double progress;
  _PulseRingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    for (int i = 0; i < 4; i++) {
      final delay = i * 0.15;
      final t = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final r = math.sqrt(t) * size.longestSide * 0.8;
      final opacity = (1 - t) * 0.12;
      final paint = Paint()
        ..color = AppColors.successGreen.withOpacity(opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(_PulseRingPainter old) => old.progress != progress;
}

// ════════════════════════════════════════════════════════════════════════════
//  PARTICLE LAYER
// ════════════════════════════════════════════════════════════════════════════

class _Particle {
  final double x;
  final double y;
  final double size;
  final double speed;
  final double angle;
  final double opacity;
  final Color color;
  final double delay;

  const _Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.angle,
    required this.opacity,
    required this.color,
    required this.delay,
  });
}

class _ParticleLayer extends StatelessWidget {
  final List<_Particle> particles;
  final AnimationController ctrl;
  final Size size;

  const _ParticleLayer({
    required this.particles,
    required this.ctrl,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        return CustomPaint(
          painter: _ParticlePainter(
            particles: particles,
            progress: ctrl.value,
            size: size,
          ),
          size: size,
        );
      },
    );
  }
}

class _ParticlePainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;
  final Size size;

  _ParticlePainter({
    required this.particles,
    required this.progress,
    required this.size,
  });

  @override
  void paint(Canvas canvas, Size canvasSize) {
    for (final p in particles) {
      final t = ((progress - p.delay * 0.4) * 1.4).clamp(0.0, 1.0);
      if (t <= 0) continue;

      final fade = t < 0.7 ? t / 0.7 : (1 - t) / 0.3;
      final dist = t * p.speed * canvasSize.height * 0.35;

      final px = p.x * canvasSize.width + math.cos(p.angle) * dist;
      final py = p.y * canvasSize.height + math.sin(p.angle) * dist;

      final paint = Paint()
        ..color = p.color.withOpacity((p.opacity * fade).clamp(0, 1))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, p.size * 0.5);

      canvas.drawCircle(Offset(px, py), p.size, paint);
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) => old.progress != progress;
}

// ════════════════════════════════════════════════════════════════════════════
//  SUCCESS TEXT BLOCK
// ════════════════════════════════════════════════════════════════════════════

class _SuccessTextBlock extends StatelessWidget {
  final Animation<double> fadeAnim;
  const _SuccessTextBlock({required this.fadeAnim});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: fadeAnim,
      builder: (context, _) {
        return Opacity(
          opacity: fadeAnim.value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - fadeAnim.value)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [AppColors.successGreen, Color(0xFF4ADE80)],
                    ).createShader(bounds),
                    child: const Text(
                      '✓  Verification Successful',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Your identity has been securely verified',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.white.withOpacity(0.45),
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  RESEND SECTION
// ════════════════════════════════════════════════════════════════════════════

class _ResendSection extends StatelessWidget {
  final OtpScreenState screenState;
  const _ResendSection({required this.screenState});

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: screenState == OtpScreenState.idle ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 300),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "Didn't receive it? ",
            style: TextStyle(
              color: AppColors.white.withOpacity(0.4),
              fontSize: 14,
            ),
          ),
          GestureDetector(
            onTap: () {},
            child: ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [AppColors.accentOrange, AppColors.accentGold],
              ).createShader(bounds),
              child: const Text(
                'Resend Code',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.accentOrange,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  CONTINUE BUTTON
// ════════════════════════════════════════════════════════════════════════════

class _ContinueButton extends StatelessWidget {
  final Animation<double> animation;
  const _ContinueButton({required this.animation});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return Transform.translate(
          offset: Offset(0, 60 * (1 - animation.value)),
          child: Opacity(
            opacity: animation.value.clamp(0, 1),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: GestureDetector(
                onTap: () => HapticFeedback.mediumImpact(),
                child: Container(
                  width: double.infinity,
                  height: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: const LinearGradient(
                      colors: [AppColors.successGreen, Color(0xFF16A34A)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.successGreen.withOpacity(0.35),
                        blurRadius: 24,
                        spreadRadius: 0,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Continue',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                        SizedBox(width: 10),
                        Icon(Icons.arrow_forward_rounded,
                            color: Colors.white, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  PREMIUM KEYBOARD
// ════════════════════════════════════════════════════════════════════════════

class _PremiumKeyboard extends StatelessWidget {
  final void Function(String digit) onDigit;
  final VoidCallback onBackspace;

  const _PremiumKeyboard({required this.onDigit, required this.onBackspace});

  @override
  Widget build(BuildContext context) {
    const keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', '⌫'],
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        children: keys.map((row) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: row.map((key) {
                if (key.isEmpty) return const SizedBox(width: 72, height: 56);
                return _KeyButton(
                  label: key,
                  onTap: () {
                    if (key == '⌫') {
                      onBackspace();
                    } else {
                      onDigit(key);
                    }
                  },
                  isBackspace: key == '⌫',
                );
              }).toList(),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _KeyButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final bool isBackspace;

  const _KeyButton({
    required this.label,
    required this.onTap,
    this.isBackspace = false,
  });

  @override
  State<_KeyButton> createState() => _KeyButtonState();
}

class _KeyButtonState extends State<_KeyButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;
  late final Animation<double> _pressAnim;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _pressAnim = Tween<double>(begin: 1.0, end: 0.88).animate(
      CurvedAnimation(parent: _pressCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _pressCtrl.forward(),
      onTapUp: (_) {
        _pressCtrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _pressCtrl.reverse(),
      child: AnimatedBuilder(
        animation: _pressAnim,
        builder: (context, _) {
          return Transform.scale(
            scale: _pressAnim.value,
            child: Container(
              width: 72,
              height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: AppColors.surfaceElevated,
                border: Border.all(color: AppColors.white10, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: widget.isBackspace
                    ? const Icon(
                        Icons.backspace_outlined,
                        color: AppColors.white70,
                        size: 20,
                      )
                    : Text(
                        widget.label,
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0,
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
