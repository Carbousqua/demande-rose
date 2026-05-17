import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:confetti/confetti.dart';

void main() {
  runApp(const MyApp());
}

// ─────────────────────────────────────────────
// Couleurs
// ─────────────────────────────────────────────
const Color kRose      = Color(0xFFE8647A);
const Color kRoseLight = Color(0xFFF4A0B0);
const Color kRoseDark  = Color(0xFFC0395A);
const Color kGold      = Color(0xFFD4A876);
const Color kDeep      = Color(0xFF1A0A14);
const Color kDeep2     = Color(0xFF2D1325);
const Color kDeep3     = Color(0xFF3D1D36);
const Color kTextLight = Color(0xFFF9EEF3);
const Color kTextMuted = Color(0xFFC9A0B5);

// ─────────────────────────────────────────────
// App
// ─────────────────────────────────────────────
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Pour Rose ❤️',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kDeep,
        useMaterial3: true,
      ),
      home: const LovePage(),
    );
  }
}

// ─────────────────────────────────────────────
// Étoile
// ─────────────────────────────────────────────
class Star {
  double x, y, radius, alpha, deltaAlpha;
  Star(Random rng, Size size)
      : x          = rng.nextDouble() * size.width,
        y          = rng.nextDouble() * size.height,
        radius     = rng.nextDouble() * 1.4 + 0.2,
        alpha      = rng.nextDouble(),
        deltaAlpha = (rng.nextDouble() * 0.008 + 0.002) *
            (rng.nextBool() ? 1 : -1);

  void update() {
    alpha += deltaAlpha;
    if (alpha <= 0.05 || alpha >= 1.0) deltaAlpha = -deltaAlpha;
    alpha = alpha.clamp(0.05, 1.0);
  }
}

// ─────────────────────────────────────────────
// Pétale tombant
// ─────────────────────────────────────────────
class FallingPetal {
  double x;
  double y;
  double rotation;
  double speed;
  double rotSpeed;
  double size;
  bool isRose; // 🌹 vs 🌸

  FallingPetal(Random rng, double screenWidth)
      : x        = rng.nextDouble() * screenWidth,
        y        = -30,
        rotation = 0,
        speed    = rng.nextDouble() * 60 + 60,  // px/s
        rotSpeed = rng.nextDouble() * 360 + 180, // deg/s
        size     = rng.nextDouble() * 12 + 14,
        isRose   = rng.nextBool();

  void update(double dt) {
    y        += speed    * dt;
    rotation += rotSpeed * dt;
  }
}

// ─────────────────────────────────────────────
// Page principale
// ─────────────────────────────────────────────
class LovePage extends StatefulWidget {
  const LovePage({super.key});

  @override
  State<LovePage> createState() => _LovePageState();
}

class _LovePageState extends State<LovePage>
    with TickerProviderStateMixin {
  final Random _rng = Random();
  final AudioPlayer _audioPlayer = AudioPlayer();

  // — Étoiles
  late AnimationController _starCtrl;
  List<Star> _stars = [];
  Size _screenSize = Size.zero;

  // — Pétales
  late AnimationController _petalCtrl;
  final List<FallingPetal> _petals = [];
  double _petalTimer = 0;
  static const double _petalInterval = 1.2; // secondes

  // — Bouton "Non"
  double? _noTop;
  double? _noLeft;
  int _noCount = 0;
  static const List<String> _noPhrases = [
    'Non 😅',
    'Tu es sûre ?',
    'Vraiment ?',
    'Réfléchis bien...',
    'Mauvais bouton ! 😜',
    'Oups ! encore raté',
    'Allez, dis oui...',
    'Regarde à gauche !',
    'Non ? Sérieusement ?',
    'Même pas en rêve !',
  ];

  // — État accepté
  bool _accepted = false;
  late ConfettiController _confettiCtrl;

  // — Animations de fondu des éléments de la carte
  late List<AnimationController> _fadeCtrlList;
  late List<Animation<double>>   _fadeAnimList;
  static const List<double> _fadeDelays = [0.1, 0.25, 0.45, 0.65, 0.85];

  // — Transition carte (slide-out / slide-in)
  late AnimationController _transCtrl;
  late Animation<double>   _transScale;
  late Animation<double>   _transOpacity;

  // — Anneaux tournants de l'avatar
  late AnimationController _ring1Ctrl;
  late AnimationController _ring2Ctrl;

  // — Battement de cœur
  late AnimationController _heartCtrl;
  late Animation<double>   _heartAnim;

  // — Pulsation du séparateur
  late AnimationController _pulseCtrl;
  late Animation<double>   _pulseAnim;

  @override
  void initState() {
    super.initState();

    _audioPlayer.setReleaseMode(ReleaseMode.loop);
    _startMusic();

    // ── Étoiles
    _starCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 1))
      ..repeat();
    _starCtrl.addListener(_tickStars);

    // ── Pétales
    _petalCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 1))
      ..repeat();
    _petalCtrl.addListener(_tickPetals);

    // ── Fondu en cascade
    _fadeCtrlList = List.generate(
        _fadeDelays.length,
            (i) => AnimationController(
            vsync: this, duration: const Duration(milliseconds: 700)));
    _fadeAnimList = _fadeCtrlList.map((c) {
      return CurvedAnimation(parent: c, curve: Curves.easeOut);
    }).toList();

    for (int i = 0; i < _fadeDelays.length; i++) {
      final delay = (_fadeDelays[i] * 1000).round();
      Future.delayed(Duration(milliseconds: delay),
              () => _fadeCtrlList[i].forward());
    }

    // ── Transition
    _transCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _transScale   = Tween<double>(begin: 1, end: 1).animate(_transCtrl);
    _transOpacity = Tween<double>(begin: 1, end: 1).animate(_transCtrl);

    // ── Anneaux
    _ring1Ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 12))
      ..repeat();
    _ring2Ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 20))
      ..repeat(reverse: false);

    // ── Battement de cœur (multi-keyframe via TweenSequence)
    _heartCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat();
    _heartAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.2), weight: 14),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 0.95), weight: 14),
      TweenSequenceItem(tween: Tween(begin: 0.95, end: 1.15), weight: 14),
      TweenSequenceItem(tween: Tween(begin: 1.15, end: 1.0), weight: 58),
    ]).animate(CurvedAnimation(parent: _heartCtrl, curve: Curves.linear));

    // ── Pulsation séparateur
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.3).animate(
        CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    // ── Confetti
    _confettiCtrl = ConfettiController(duration: const Duration(seconds: 10));
  }

  Future<void> _startMusic() async {
    try {
      await _audioPlayer.setSource(AssetSource('music/love_song.mp3'));
      await _audioPlayer.setVolume(0.1); // Volume très doux (10%)
      await _audioPlayer.resume();
    } catch (e) {
      debugPrint("Autoplay blocked: $e");
    }
  }

  void _resumeIfNecessary() {
    // On ne relance que si ce n'est pas déjà en train de jouer
    if (_audioPlayer.state != PlayerState.playing) {
      _audioPlayer.resume();
    }
  }

  DateTime _lastStarTick = DateTime.now();
  void _tickStars() {
    final now = DateTime.now();
    final dt  = now.difference(_lastStarTick).inMicroseconds / 1e6;
    _lastStarTick = now;

    if (_stars.isEmpty) return;
    setState(() {
      for (final s in _stars) s.update();
    });
  }

  DateTime _lastPetalTick = DateTime.now();
  void _tickPetals() {
    final now = DateTime.now();
    final dt  = now.difference(_lastPetalTick).inMicroseconds / 1e6;
    _lastPetalTick = now;

    _petalTimer += dt;
    if (_petalTimer >= _petalInterval) {
      _petalTimer = 0;
      _petals.add(FallingPetal(_rng, _screenSize.width));
    }

    setState(() {
      for (final p in _petals) p.update(dt);
      _petals.removeWhere((p) => p.y > _screenSize.height + 40);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.of(context).size;
    if (_screenSize == Size.zero) {
      _screenSize = size;
      _stars = List.generate(120, (_) => Star(_rng, size));
      _noTop  = size.height * 0.78;
      _noLeft = size.width  * 0.55;
    }
  }

  void _moveNoButton() {
    _resumeIfNecessary();
    final size = _screenSize;
    const bw = 110.0;
    const bh = 50.0;
    double nx, ny;
    int attempts = 0;
    do {
      nx = _rng.nextDouble() * (size.width  - bw);
      ny = _rng.nextDouble() * (size.height - bh);
      attempts++;
    } while (attempts < 30 &&
        (nx - (_noLeft ?? 0)).abs() < 120 &&
        (ny - (_noTop  ?? 0)).abs() < 80);
    setState(() {
      _noLeft = nx;
      _noTop  = ny;
      _noCount++;
    });
  }

  Future<void> _acceptLove() async {
    _resumeIfNecessary();
    // Slide-out
    _transCtrl.reset();
    _transScale   = Tween<double>(begin: 1.0, end: 0.9)
        .animate(CurvedAnimation(parent: _transCtrl, curve: Curves.easeIn));
    _transOpacity = Tween<double>(begin: 1.0, end: 0.0)
        .animate(CurvedAnimation(parent: _transCtrl, curve: Curves.easeIn));
    await _transCtrl.animateTo(1.0,
        duration: const Duration(milliseconds: 450));

    setState(() => _accepted = true);
    _confettiCtrl.play();

    // Slide-in avec élasticité
    _transCtrl.reset();
    _transScale   = Tween<double>(begin: 0.85, end: 1.0).animate(
        CurvedAnimation(
            parent: _transCtrl,
            curve: const ElasticOutCurve(0.8)));
    _transOpacity = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _transCtrl, curve: Curves.easeOut));
    _transCtrl.animateTo(1.0,
        duration: const Duration(milliseconds: 700));

    // Burst de pétales
    for (int i = 0; i < 12; i++) {
      Future.delayed(Duration(milliseconds: i * 150), () {
        if (mounted) {
          setState(() => _petals.add(
              FallingPetal(_rng, _screenSize.width)
                ..x = _rng.nextDouble() * _screenSize.width));
        }
      });
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _confettiCtrl.dispose();
    _starCtrl.dispose();
    _petalCtrl.dispose();
    for (final c in _fadeCtrlList) c.dispose();
    _transCtrl.dispose();
    _ring1Ctrl.dispose();
    _ring2Ctrl.dispose();
    _heartCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  // ── BUILD ──────────────────────────────────
  @override
  Widget build(BuildContext context) {
    _screenSize = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: kDeep,
      body: Stack(
        children: [
          // Fond dégradé
          _buildBackground(),

          // Étoiles
          CustomPaint(
            size: _screenSize,
            painter: _StarfieldPainter(_stars),
          ),

          // Pétales
          ..._petals.map(_buildPetal),

          // Contenu principal centré
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 24),
                child: AnimatedBuilder(
                  animation: _transCtrl,
                  builder: (_, child) => Opacity(
                    opacity: _transOpacity.value.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: _transScale.value,
                      child: child,
                    ),
                  ),
                  child: _accepted
                      ? _buildSuccessCard()
                      : _buildQuestionCard(),
                ),
              ),
            ),
          ),

          // Bouton "Non" flottant
          if (!_accepted && _noTop != null && _noLeft != null)
            _buildNoButton(),

          // Confetti
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiCtrl,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [kRose, kRoseLight, Colors.white, kGold],
              createParticlePath: _drawHeart, // Forme de cœur
            ),
          ),
        ],
      ),
    );
  }

  // ── Fond dégradé
  Widget _buildBackground() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end:   Alignment.bottomRight,
        colors: [
          Color(0xFF1A0A14),
          Color(0xFF2D1325),
          Color(0xFF3D1D36),
          Color(0xFF1A0A14),
        ],
      ),
    ),
  );

  // ── Pétale individuel
  Widget _buildPetal(FallingPetal p) => Positioned(
    left: p.x,
    top:  p.y,
    child: Transform.rotate(
      angle: p.rotation * pi / 180,
      child: Text(
        p.isRose ? '🌹' : '🌸',
        style: TextStyle(fontSize: p.size),
      ),
    ),
  );

  // ── Bouton "Non"
  Widget _buildNoButton() {
    final text = _noPhrases[_noCount % _noPhrases.length];
    final scale = pow(0.85, _noCount).toDouble().clamp(0.4, 1.0);

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 180),
      curve: Curves.elasticOut,
      top: _noTop!,
      left: _noLeft!,
      child: Transform.scale(
        scale: scale,
        child: GestureDetector(
          onTap: _moveNoButton,
          onPanStart: (_) => _moveNoButton(),
          child: MouseRegion(
            onEnter: (_) => _moveNoButton(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.07),
                border: Border.all(color: Colors.white.withOpacity(0.15), width: 1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                text,
                style: const TextStyle(
                  fontFamily: 'serif',
                  color: kTextMuted,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Carte question
  Widget _buildQuestionCard() {
    return _RoseCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Nom + sous-titre
          _Fade(animation: _fadeAnimList[0],
            child: const Column(children: [
              Text('Rose',
                  style: TextStyle(
                    fontFamily: 'serif',
                    fontSize: 38,
                    fontWeight: FontWeight.w700,
                    color: kRoseLight,
                    height: 1,
                    letterSpacing: 1.2,
                  )),
              SizedBox(height: 4),
              Text('MON CŒUR',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 4,
                    color: kGold,
                  )),
            ]),
          ),
          const SizedBox(height: 20),

          // Séparateur 1
          _Fade(animation: _fadeAnimList[1],
              child: _Divider(pulse: _pulseAnim, emoji: '🌹')),
          const SizedBox(height: 16),

          // Citation
          _Fade(animation: _fadeAnimList[1],
            child: const Text(
              'Depuis que tu es là, tout est plus beau.\n'
                  'Chaque sourire de ta part\n'
                  'illumine mes journées…',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'serif',
                fontStyle: FontStyle.italic,
                fontSize: 17,
                height: 1.75,
                color: kTextMuted,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Avatar avec anneaux
          _Fade(animation: _fadeAnimList[2],
            child: _SpinningAvatar(
              ring1: _ring1Ctrl,
              ring2: _ring2Ctrl,
            ),
          ),
          const SizedBox(height: 24),

          // Séparateur 2
          _Fade(animation: _fadeAnimList[3],
              child: _Divider(pulse: _pulseAnim, emoji: '✨')),
          const SizedBox(height: 20),

          // Question
          _Fade(animation: _fadeAnimList[3],
            child: RichText(
              textAlign: TextAlign.center,
              text: const TextSpan(
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 24,
                  color: kTextLight,
                  height: 1.5,
                ),
                children: [
                  TextSpan(text: 'Veux-tu être\n'),
                  TextSpan(
                    text: 'ma copine ?',
                    style: TextStyle(
                      fontStyle: FontStyle.italic,
                      color: kRoseLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 30),

          // Bouton OUI
          _Fade(
            animation: _fadeAnimList[4],
            child: Transform.scale(
              scale: (1.0 + (_noCount * 0.12)).clamp(1.0, 2.5),
              child: _YesButton(onTap: _acceptLove),
            ),
          ),
        ],
      ),
    );
  }

  // ── Carte succès
  Widget _buildSuccessCard() {
    return _RoseCard(
      glowStrong: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Grand cœur battant
          AnimatedBuilder(
            animation: _heartAnim,
            builder: (_, __) => Transform.scale(
              scale: _heartAnim.value,
              child: const Text('💖',
                  style: TextStyle(fontSize: 80)),
            ),
          ),
          const SizedBox(height: 12),

          const Text('Merci, Rose !',
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 32,
                fontWeight: FontWeight.w600,
                color: kRoseLight,
                height: 1.2,
              )),
          const SizedBox(height: 14),

          RichText(
            textAlign: TextAlign.center,
            text: const TextSpan(
              style: TextStyle(
                fontFamily: 'serif',
                fontStyle: FontStyle.italic,
                fontSize: 18,
                height: 1.8,
                color: kTextMuted,
              ),
              children: [
                TextSpan(text: 'Tu viens de me rendre\n'),
                TextSpan(
                  text: 'le plus heureux du monde',
                  style: TextStyle(
                    fontStyle: FontStyle.normal,
                    color: kRoseLight,
                  ),
                ),
                TextSpan(text: '.\nJe te promets d\'être\nà la hauteur. ❤️'),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // Rangée de cœurs
          _HeartRow(controller: _heartCtrl),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Carte avec ornements aux coins
// ─────────────────────────────────────────────
class _RoseCard extends StatelessWidget {
  final Widget child;
  final bool glowStrong;
  const _RoseCard({required this.child, this.glowStrong = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 390),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: kRose.withOpacity(glowStrong ? 0.35 : 0.12),
            blurRadius: glowStrong ? 100 : 60,
            spreadRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            padding: const EdgeInsets.fromLTRB(28, 36, 28, 32),
            decoration: BoxDecoration(
              color: const Color(0xFF2D1325).withOpacity(0.4),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                  color: Colors.white.withOpacity(0.15), width: 1.2),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Ornement coin haut-gauche
                Positioned(
                  top: 0,
                  left: 0,
                  child: CustomPaint(
                    size: const Size(60, 60),
                    painter: _CornerPainter(topLeft: true),
                  ),
                ),
                // Ornement coin bas-droit
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: CustomPaint(
                    size: const Size(60, 60),
                    painter: _CornerPainter(topLeft: false),
                  ),
                ),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  final bool topLeft;
  const _CornerPainter({required this.topLeft});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color   = kGold.withOpacity(0.35)
      ..style   = PaintingStyle.stroke
      ..strokeWidth = 1;

    if (topLeft) {
      // Ligne haut + ligne gauche
      canvas.drawLine(Offset(12, 0), Offset(size.width, 0), paint);
      canvas.drawLine(Offset(0, 12), Offset(0, size.height), paint);
      // Arc au coin
      canvas.drawArc(
          const Rect.fromLTWH(0, 0, 24, 24), pi, pi / 2, false, paint);
    } else {
      // Ligne bas + ligne droite
      canvas.drawLine(
          Offset(0, size.height), Offset(size.width - 12, size.height), paint);
      canvas.drawLine(
          Offset(size.width, 0), Offset(size.width, size.height - 12), paint);
      canvas.drawArc(
          Rect.fromLTWH(
              size.width - 24, size.height - 24, 24, 24),
          0, pi / 2, false, paint);
    }
  }

  @override
  bool shouldRepaint(_CornerPainter old) => false;
}

// ─────────────────────────────────────────────
// Séparateur avec pulsation
// ─────────────────────────────────────────────
class _Divider extends StatelessWidget {
  final Animation<double> pulse;
  final String emoji;
  const _Divider({required this.pulse, required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _GradientLine()),
        const SizedBox(width: 10),
        AnimatedBuilder(
          animation: pulse,
          builder: (_, __) => Transform.scale(
            scale: pulse.value,
            child: Text(emoji,
                style: const TextStyle(fontSize: 14)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: _GradientLine()),
      ],
    );
  }
}

class _GradientLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 1,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          Colors.transparent,
          kRose.withOpacity(0.4),
          Colors.transparent,
        ],
      ),
    ),
  );
}

// ─────────────────────────────────────────────
// Avatar avec deux anneaux tournants
// ─────────────────────────────────────────────
class _SpinningAvatar extends StatelessWidget {
  final AnimationController ring1;
  final AnimationController ring2;
  const _SpinningAvatar({required this.ring1, required this.ring2});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 152,
      height: 152,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Anneau extérieur (pointillé, sens inverse)
          AnimatedBuilder(
            animation: ring2,
            builder: (_, __) => Transform.rotate(
              angle: -ring2.value * 2 * pi,
              child: CustomPaint(
                size: const Size(152, 152),
                painter: _RingPainter(
                    radius: 74,
                    color: kGold.withOpacity(0.25),
                    dashed: true,
                    strokeWidth: 1),
              ),
            ),
          ),
          // Anneau intérieur (continu)
          AnimatedBuilder(
            animation: ring1,
            builder: (_, __) => Transform.rotate(
              angle: ring1.value * 2 * pi,
              child: CustomPaint(
                size: const Size(136, 136),
                painter: _RingPainter(
                    radius: 66,
                    color: kRose.withOpacity(0.5),
                    strokeWidth: 1.5),
              ),
            ),
          ),
          // Photo / placeholder
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end:   Alignment.bottomRight,
                colors: [kDeep3, kDeep2],
              ),
              border: Border.all(
                  color: kRose.withOpacity(0.5), width: 2.5),
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/rose.jpg',
                width: 120,
                height: 120,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const Center(child: Text('🌹', style: TextStyle(fontSize: 52))),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double radius;
  final Color  color;
  final bool   dashed;
  final double strokeWidth;
  const _RingPainter({
    required this.radius,
    required this.color,
    this.dashed = false,
    this.strokeWidth = 1,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color       = color
      ..style       = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    if (!dashed) {
      canvas.drawCircle(center, radius, paint);
      return;
    }
    // Cercle en tirets
    const dashAngle = 0.06;
    const gapAngle  = 0.06;
    double angle = 0;
    while (angle < 2 * pi) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        angle, dashAngle, false, paint,
      );
      angle += dashAngle + gapAngle;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => false;
}

// ─────────────────────────────────────────────
// Bouton OUI
// ─────────────────────────────────────────────
class _YesButton extends StatefulWidget {
  final VoidCallback onTap;
  const _YesButton({required this.onTap});

  @override
  State<_YesButton> createState() => _YesButtonState();
}

class _YesButtonState extends State<_YesButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double>   _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
    _scale = Tween<double>(begin: 1.0, end: 0.97).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown:   (_) => _ctrl.forward(),
      onTapUp:     (_) { _ctrl.reverse(); widget.onTap(); },
      onTapCancel: ()  => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) =>
            Transform.scale(scale: _scale.value, child: child),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end:   Alignment.bottomRight,
              colors: [kRoseDark, kRose],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: kRoseDark.withOpacity(0.4),
                blurRadius: 30,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Center(
            child: Text(
              'OUI  💖',
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Rangée de cœurs avec délais décalés
// ─────────────────────────────────────────────
class _HeartRow extends StatelessWidget {
  final AnimationController controller;
  const _HeartRow({required this.controller});

  @override
  Widget build(BuildContext context) {
    final emojis = ['🌹', '💗', '💖', '💗', '🌹'];
    const delays = [0.0, 0.15, 0.30, 0.45, 0.60];

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(emojis.length, (i) {
        final anim = TweenSequence<double>([
          TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.2), weight: 14),
          TweenSequenceItem(tween: Tween(begin: 1.2, end: 0.95), weight: 14),
          TweenSequenceItem(tween: Tween(begin: 0.95, end: 1.15), weight: 14),
          TweenSequenceItem(tween: Tween(begin: 1.15, end: 1.0), weight: 58),
        ]).animate(CurvedAnimation(
          parent: controller,
          curve: Interval(delays[i], (delays[i] + 0.4).clamp(0, 1),
              curve: Curves.linear),
        ));
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: AnimatedBuilder(
            animation: anim,
            builder: (_, __) => Transform.scale(
              scale: anim.value,
              child: Text(emojis[i],
                  style: const TextStyle(fontSize: 22)),
            ),
          ),
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────
// Widget d'animation de fondu + montée
// ─────────────────────────────────────────────
class _Fade extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;
  const _Fade({required this.animation, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, c) => Opacity(
        opacity: animation.value,
        child: Transform.translate(
          offset: Offset(0, 20 * (1 - animation.value)),
          child: c,
        ),
      ),
      child: child,
    );
  }
}

// ─────────────────────────────────────────────
// Painter étoilé
// ─────────────────────────────────────────────
class _StarfieldPainter extends CustomPainter {
  final List<Star> stars;
  const _StarfieldPainter(this.stars);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final s in stars) {
      paint.color = Color.fromRGBO(255, 220, 230, s.alpha);
      canvas.drawCircle(Offset(s.x, s.y), s.radius, paint);
    }
  }

  @override
  bool shouldRepaint(_StarfieldPainter old) => true;
}

/// Dessine un chemin en forme de cœur pour les confettis
Path _drawHeart(Size size) {
  double width = size.width;
  double height = size.height;
  Path path = Path();

  path.moveTo(0.5 * width, height * 0.35);
  path.cubicTo(0.2 * width, height * 0.1, -0.25 * width, height * 0.6,
      0.5 * width, height * 0.9);
  path.cubicTo(1.25 * width, height * 0.6, 0.8 * width, height * 0.1,
      0.5 * width, height * 0.35);
  path.close();
  return path;
}
