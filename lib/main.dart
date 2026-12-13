import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mesh_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _loadSavedTheme();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const MeshTalkieApp());
}

class MeshTalkieApp extends StatelessWidget {
  const MeshTalkieApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<_MeshTheme>(
      valueListenable: _theme,
      builder: (context, theme, _) => MaterialApp(
        title: 'MeshTalkie',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: _bg,
          colorScheme: ColorScheme.dark(primary: _accent),
          splashColor: _accent.withValues(alpha: .08),
          highlightColor: _accent.withValues(alpha: .04),
        ),
        home: const SetupScreen(),
      ),
    );
  }
}

// ─── Palette · Crystal Glass ────────────────────────────────────────────────
const _surface2 = Color(0x1FFFFFFF);
const _border = Color(0x38FFFFFF);
const _green = Color(0xFF3DFFC0);
const _greenBg = Color(0x263DFFC0);
const _red = Color(0xFFFF5C8A);
const _redBg = Color(0x26FF5C8A);
const _amber = Color(0xFFFFB84D);
const _amberBg = Color(0x26FFB84D);
const _text = Color(0xFFF6F3FF);

/// One customizable colour theme: background depths + the two gradient
/// colours every glass surface, bubble and button is tinted from.
class _MeshTheme {
  final String name;
  final Color bg, bgTop, bgBottom, accent, primary, secondary, textDim, dim;
  const _MeshTheme(
    this.name,
    this.bg,
    this.bgTop,
    this.bgBottom,
    this.accent,
    this.primary,
    this.secondary,
    this.textDim,
    this.dim,
  );
}

const _themePresets = <_MeshTheme>[
  _MeshTheme(
    'Aurora Violet',
    Color(0xFF030208),
    Color(0xFF0B0524),
    Color(0xFF07030A),
    Color(0xFF9D8CFF),
    Color(0xFF7C5CFF),
    Color(0xFFFF7A59),
    Color(0xFFB9B2D9),
    Color(0xFF7A7396),
  ),
  _MeshTheme(
    'Ocean Blue',
    Color(0xFF020610),
    Color(0xFF041A33),
    Color(0xFF02040C),
    Color(0xFF5CC8FF),
    Color(0xFF1E7CFF),
    Color(0xFF2EE6C8),
    Color(0xFFA9C6E8),
    Color(0xFF5F7A99),
  ),
  _MeshTheme(
    'Emerald Mint',
    Color(0xFF020A06),
    Color(0xFF04301C),
    Color(0xFF020806),
    Color(0xFF4DFFB8),
    Color(0xFF00C853),
    Color(0xFFB2FF59),
    Color(0xFFA9E8C6),
    Color(0xFF5F997A),
  ),
  _MeshTheme(
    'Sunset Coral',
    Color(0xFF0D0308),
    Color(0xFF33091F),
    Color(0xFF0A0206),
    Color(0xFFFF8A7A),
    Color(0xFFFF4D6D),
    Color(0xFFFFB84D),
    Color(0xFFE8B2B9),
    Color(0xFF99737A),
  ),
  _MeshTheme(
    'Rose Pink',
    Color(0xFF0D0210),
    Color(0xFF2E0533),
    Color(0xFF08020C),
    Color(0xFFFF8AD8),
    Color(0xFFD81BFF),
    Color(0xFFFF5C8A),
    Color(0xFFE8A9DC),
    Color(0xFF995F8A),
  ),
  _MeshTheme(
    'Mono Silver',
    Color(0xFF050506),
    Color(0xFF17181C),
    Color(0xFF030304),
    Color(0xFFD7DAE0),
    Color(0xFF8E939E),
    Color(0xFFF2F3F5),
    Color(0xFFB9BCC4),
    Color(0xFF767B85),
  ),
];

final _theme = ValueNotifier<_MeshTheme>(_themePresets[0]);
int _themeIndex = 0; // -1 = custom hue
double _customHue = 262;

_MeshTheme _customTheme(double hue) {
  Color c(double h, double s, double v) =>
      HSVColor.fromAHSV(1, h % 360, s, v).toColor();
  return _MeshTheme(
    'Custom',
    c(hue, .72, .045),
    c(hue, .82, .15),
    c(hue, .7, .05),
    c(hue, .42, 1),
    c(hue, .64, 1),
    c(hue + 55, .65, 1),
    c(hue, .22, .9),
    c(hue, .24, .58),
  );
}

Future<void> _loadSavedTheme() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    _themeIndex = prefs.getInt('theme_index') ?? 0;
    _customHue = prefs.getDouble('theme_hue') ?? 262;
    _theme.value = _themeIndex < 0
        ? _customTheme(_customHue)
        : _themePresets[_themeIndex.clamp(0, _themePresets.length - 1)];
  } catch (_) {}
}

Future<void> _applyTheme(int index, [double? hue]) async {
  _themeIndex = index;
  if (hue != null) _customHue = hue;
  _theme.value = index < 0 ? _customTheme(_customHue) : _themePresets[index];
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('theme_index', _themeIndex);
    await prefs.setDouble('theme_hue', _customHue);
  } catch (_) {}
}

Color get _bg => _theme.value.bg;
Color get _accent => _theme.value.accent;
Color get _accentBg => _theme.value.accent.withValues(alpha: .15);
Color get _dim => _theme.value.dim;
Color get _textDim => _theme.value.textDim;
Color get _violet => _theme.value.primary;
Color get _orange => _theme.value.secondary;

/// Crystal-glass decoration: translucent gradient fill, bright top edge,
/// soft shadow. No per-card BackdropFilter (that re-blurs every scroll
/// frame and lags); real blur is used only on fixed bars via [_GlassBar].
BoxDecoration _glass({Color? tint, double radius = 20, Color? borderColor}) {
  final base = tint ?? Colors.white;
  return BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Colors.white.withValues(alpha: .16),
        base.withValues(alpha: .05),
        Colors.white.withValues(alpha: .015),
        base.withValues(alpha: .09),
      ],
      stops: const [0, .35, .72, 1],
    ),
    border: Border.all(
      color: borderColor ?? Colors.white.withValues(alpha: .20),
    ),
    borderRadius: BorderRadius.circular(radius),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: .22),
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
      BoxShadow(
        color: base.withValues(alpha: .10),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ],
  );
}

/// CRYSTAL-style optical sheen: a bright dome specular band along the top
/// edge plus a soft diagonal streak — the liquid-glass look without any
/// real-time blur, so it stays smooth on every phone.
class _GlassSheen extends StatelessWidget {
  final BorderRadius borderRadius;
  const _GlassSheen({required this.borderRadius});
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 22,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: .20),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: .07),
                      Colors.transparent,
                      _orange.withValues(alpha: .05),
                    ],
                    stops: const [0, .45, 1],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Slow light sweep across the main CTA, like light moving over glass.
class _ShineSweep extends StatefulWidget {
  final BorderRadius borderRadius;
  const _ShineSweep({required this.borderRadius});
  @override
  State<_ShineSweep> createState() => _ShineSweepState();
}

class _ShineSweepState extends State<_ShineSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3400),
  )..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ClipRRect(
        borderRadius: widget.borderRadius,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(
              ((_c.value * 1.6) - .3).clamp(0.0, 1.0),
            );
            return FractionalTranslation(
              translation: Offset(-1.2 + 2.4 * t, 0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.transparent,
                      Colors.white.withValues(alpha: .28),
                      Colors.transparent,
                    ],
                    stops: const [.35, .5, .65],
                  ),
                ),
                child: const SizedBox.expand(),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Aurora crystal background every screen sits on, so the translucent
/// glass surfaces have colour and light to refract.
class _CrystalBackground extends StatelessWidget {
  final Widget child;
  const _CrystalBackground({required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Smooth aurora background, painted once and cached in its own
        // layer so scrolling/animations never repaint it.
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(painter: _AuroraPainter(_theme.value)),
          ),
        ),
        child,
      ],
    );
  }
}

/// Soft flowing aurora: violet light top-left, coral glow bottom-right,
/// a faint indigo wash through the middle, tiny distant node dots and a
/// gentle vignette. No grid lines.
class _AuroraPainter extends CustomPainter {
  final _MeshTheme theme;
  const _AuroraPainter(this.theme);

  void _blob(Canvas canvas, Offset center, double radius, Color color) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
        stops: const [0, 1],
      ).createShader(rect);
    canvas.drawCircle(center, radius, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Base deep-space gradient
    final base = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [theme.bgTop, theme.bg, theme.bgBottom],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, base);

    // Aurora light blobs
    _blob(
      canvas,
      Offset(w * .08, h * .02),
      w * .95,
      _violet.withValues(alpha: .30),
    );
    _blob(
      canvas,
      Offset(w * 1.02, h * .30),
      w * .80,
      _orange.withValues(alpha: .18),
    );
    _blob(
      canvas,
      Offset(w * .55, h * .58),
      w * .90,
      theme.primary.withValues(alpha: .12),
    );
    _blob(
      canvas,
      Offset(w * .95, h * 1.02),
      w * .95,
      _orange.withValues(alpha: .22),
    );
    _blob(
      canvas,
      Offset(w * -.05, h * .88),
      w * .70,
      _green.withValues(alpha: .08),
    );

    // Tiny distant mesh-node dots (sparse, no lines)
    final dot = Paint()..color = Colors.white.withValues(alpha: .16);
    const dots = [
      (.14, .16),
      (.82, .12),
      (.64, .24),
      (.28, .38),
      (.90, .46),
      (.10, .56),
      (.74, .66),
      (.38, .78),
      (.86, .84),
      (.20, .92),
      (.52, .10),
      (.44, .50),
    ];
    for (final (x, y) in dots) {
      canvas.drawCircle(Offset(w * x, h * y), 1.6, dot);
    }

    // Vignette to settle the edges
    final vignette = Paint()
      ..shader = RadialGradient(
        colors: [Colors.transparent, Colors.black.withValues(alpha: .38)],
        stops: const [.62, 1],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, vignette);
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) =>
      oldDelegate.theme != theme;
}

/// Real frosted blur for fixed bars only (header, tab bar, input bar).
class _GlassBar extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry margin;
  const _GlassBar({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.borderRadius = BorderRadius.zero,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    // No BackdropFilter here: real-time blur re-renders every animation
    // frame and was the main lag source. Translucent gradient + bright
    // edge keeps the crystal look at a fraction of the cost.
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: .10),
            const Color(0xFF0D0820).withValues(alpha: .85),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: .18)),
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .30),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(child: _GlassSheen(borderRadius: borderRadius)),
          child,
        ],
      ),
    );
  }
}

/// Smooth press interaction: gentle squash + light haptic on every tap.
class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const _Pressable({required this.child, required this.onTap});

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              widget.onTap!();
            },
      child: AnimatedContainer(
        duration: Duration(milliseconds: _down ? 110 : 620),
        curve: _down ? Curves.easeOutCubic : Curves.elasticOut,
        transform: Matrix4.diagonal3Values(
          _down ? 1.05 : 1,
          _down ? .90 : 1,
          1,
        ),
        transformAlignment: Alignment.center,
        child: widget.child,
      ),
    );
  }
}

/// Soft fade + rise entrance used for screens and chat bubbles.
class _FadeSlideIn extends StatelessWidget {
  final Widget child;
  final Duration delay;
  const _FadeSlideIn({required this.child, this.delay = Duration.zero});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420) + delay,
      curve: Curves.easeOutBack,
      builder: (_, t, child) {
        final v = t.clamp(0.0, 1.0);
        return Opacity(
          opacity: Curves.easeOut.transform(v),
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - v)),
            child: Transform.scale(
              scale: .94 + .06 * v,
              alignment: Alignment.bottomCenter,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

// ─── SetupScreen ──────────────────────────────────────────────────────────────
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _nameCtrl = TextEditingController();
  final _meshIdCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  NodeRole _role = NodeRole.public;
  String? _error;

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _theme.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    _theme.removeListener(_onThemeChanged);
    _nameCtrl.dispose();
    _meshIdCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _enter() {
    final name = _nameCtrl.text.trim();
    String meshId = _meshIdCtrl.text.trim();
    String pass = _passCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter your name first');
      return;
    }
    if (_role == NodeRole.public) {
      meshId = 'public_mesh';
      pass = 'public_pass';
    } else if (meshId.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Mesh ID & password needed for private mode');
      return;
    }
    setState(() => _error = null);
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a, _) => HomeScreen(
          nodeName: name,
          role: _role,
          meshId: meshId,
          password: pass,
        ),
        transitionDuration: const Duration(milliseconds: 430),
        transitionsBuilder: (_, a, _, child) {
          final curve = CurvedAnimation(parent: a, curve: Curves.easeOutQuint);
          return FadeTransition(
            opacity: curve,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(.22, 0),
                end: Offset.zero,
              ).animate(curve),
              child: ScaleTransition(
                scale: Tween(begin: .96, end: 1.0).animate(curve),
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }

  String get _ctaLabel => switch (_role) {
    NodeRole.public => 'Enter Public Mesh',
    NodeRole.host => 'Create Private Mesh',
    NodeRole.guest => 'Join Private Mesh',
  };

  String get _modeHint => switch (_role) {
    NodeRole.public =>
      'Anyone nearby joins automatically. Fastest way to start talking.',
    NodeRole.host =>
      'You host the mesh. Every join request needs your approval.',
    NodeRole.guest =>
      'Join a private mesh with its ID and password. Host approves you.',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: _CrystalBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top bar
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 58,
                      decoration: _glass(tint: _violet, radius: 14),
                      padding: const EdgeInsets.all(3),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: Image.asset(
                          'assets/icon.webp',
                          fit: BoxFit.cover,
                          cacheWidth: 192,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'MeshTalkie',
                      style: GoogleFonts.oxanium(
                        color: _text,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .5,
                      ),
                    ),
                    const Spacer(),
                    const _ThemeButton(),
                    SizedBox(width: 8),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: _glass(tint: _orange, radius: 999),
                      child: Text(
                        'v3.10.0',
                        style: GoogleFonts.shareTechMono(
                          color: _orange,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 44),

                // Hero
                _FadeSlideIn(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShaderMask(
                        shaderCallback: (r) => LinearGradient(
                          colors: [_accent, _orange],
                        ).createShader(r),
                        child: Text(
                          'Talk beyond',
                          style: GoogleFonts.oxanium(
                            color: Colors.white,
                            fontSize: 42,
                            height: 1.05,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        'the internet.',
                        style: GoogleFonts.oxanium(
                          color: _text,
                          fontSize: 42,
                          height: 1.05,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Offline mesh chat over Bluetooth & Wi-Fi. '
                        'No SIM, no server, no internet — just phones '
                        'relaying for each other.',
                        style: GoogleFonts.shareTechMono(
                          color: _textDim,
                          fontSize: 12.5,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 34),

                // Mode selector
                _FadeSlideIn(
                  delay: const Duration(milliseconds: 60),
                  child: _GlassBar(
                    padding: const EdgeInsets.all(5),
                    borderRadius: BorderRadius.circular(999),
                    child: Row(
                      children: [
                        _modeTab(
                          NodeRole.public,
                          Icons.public_rounded,
                          'Public',
                        ),
                        _modeTab(NodeRole.host, Icons.star_rounded, 'Host'),
                        _modeTab(NodeRole.guest, Icons.lock_rounded, 'Join'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                AnimatedSwitcher(
                  duration: Duration(milliseconds: 260),
                  child: Text(
                    _modeHint,
                    key: ValueKey(_role),
                    style: GoogleFonts.shareTechMono(
                      color: _textDim,
                      fontSize: 11.5,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Form card
                _FadeSlideIn(
                  delay: Duration(milliseconds: 120),
                  child: Container(
                    padding: EdgeInsets.all(18),
                    decoration: _glass(tint: _violet, radius: 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildField(
                          'YOUR NAME',
                          _nameCtrl,
                          Icons.person_rounded,
                          'e.g. Abin',
                        ),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 320),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: _role == NodeRole.public
                              ? const SizedBox.shrink()
                              : Column(
                                  children: [
                                    const SizedBox(height: 14),
                                    _buildField(
                                      'PRIVATE MESH ID',
                                      _meshIdCtrl,
                                      Icons.grid_view_rounded,
                                      'e.g. my_team',
                                    ),
                                    const SizedBox(height: 14),
                                    _buildField(
                                      'PASSWORD',
                                      _passCtrl,
                                      Icons.key_rounded,
                                      '••••••',
                                      isPass: true,
                                    ),
                                  ],
                                ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.shareTechMono(
                              color: _red,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        _Pressable(
                          onTap: _enter,
                          child: Container(
                            height: 56,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [_violet, _orange],
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: .4),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _violet.withValues(alpha: .45),
                                  blurRadius: 11,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Positioned.fill(
                                  child: _ShineSweep(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      child: Text(
                                        _ctaLabel,
                                        key: ValueKey(_ctaLabel),
                                        style: GoogleFonts.oxanium(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: .4,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Colors.white,
                                      size: 19,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _footerLink(
                      'Who am I',
                      () => _showInfo(
                        'WHO AM I',
                        'MeshTalkie v3.10.0\n\nDecentralised offline P2P '
                            'communication over Nearby Connections. '
                            'No internet required.',
                      ),
                    ),
                    Text(
                      '  ·  ',
                      style: GoogleFonts.shareTechMono(color: _dim),
                    ),
                    _footerLink(
                      'Contact',
                      () => _showInfo(
                        'CONTACT',
                        'Developer: ABIN\nGitHub: '
                            'https://github.com/abin41\nEmail: '
                            'abinabraham176@gmail.com',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeTab(NodeRole role, IconData icon, String label) {
    final sel = _role == role;
    return Expanded(
      child: _Pressable(
        onTap: () => setState(() {
          _role = role;
          _error = null;
        }),
        child: AnimatedContainer(
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            gradient: sel ? LinearGradient(colors: [_violet, _orange]) : null,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: sel
                  ? Colors.white.withValues(alpha: .4)
                  : Colors.transparent,
            ),
            boxShadow: sel
                ? [
                    BoxShadow(
                      color: _violet.withValues(alpha: .4),
                      blurRadius: 8,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: sel ? Colors.white : _textDim),
              SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.oxanium(
                  color: sel ? Colors.white : _textDim,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _footerLink(String label, VoidCallback onTap) => _Pressable(
    onTap: onTap,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Text(
        label,
        style: GoogleFonts.shareTechMono(color: _textDim, fontSize: 12),
      ),
    ),
  );

  void _showInfo(String title, String body) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xE60D0820),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.white.withValues(alpha: .25)),
        ),
        title: Text(
          title,
          style: GoogleFonts.oxanium(
            color: _accent,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          body,
          style: GoogleFonts.shareTechMono(
            color: _text,
            fontSize: 13,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('CLOSE', style: TextStyle(color: _accent)),
          ),
        ],
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController ctrl,
    IconData icon,
    String hint, {
    bool isPass = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.oxanium(
            color: _textDim,
            fontSize: 9.5,
            letterSpacing: 1.6,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 7),
        Container(
          decoration: _glass(radius: 18),
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Icon(icon, size: 16, color: _accent),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: ctrl,
                  obscureText: isPass,
                  style: GoogleFonts.shareTechMono(color: _text, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: GoogleFonts.shareTechMono(
                      color: _dim,
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── HomeScreen ───────────────────────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  final String nodeName;
  final NodeRole role;
  final String meshId;
  final String password;

  const HomeScreen({
    super.key,
    required this.nodeName,
    required this.role,
    required this.meshId,
    required this.password,
  });
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final MeshService _mesh;
  late TabController _tabCtrl;

  final List<MeshMessage> _broadcast = [];
  final Map<String, List<MeshMessage>> _privateChats = {};
  String? _chatTarget;
  final Map<String, int> _unread = {};
  int _broadcastUnread = 0;

  final TextEditingController _broadcastCtrl = TextEditingController();
  final TextEditingController _privateCtrl = TextEditingController();
  final ScrollController _broadcastScroll = ScrollController();
  final Map<String, ScrollController> _chatScrolls = {};

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _tabCtrl.addListener(_onTabChanged);

    _mesh = MeshService(
      nodeName: widget.nodeName,
      role: widget.role,
      meshId: widget.meshId,
      password: widget.password,
    );

    _mesh.onSystemEvent = (e) => _addSys(e);
    _mesh.onMessage = _handleMessage;
    _mesh.onJoinRequest = _handleJoinRequest;
    _mesh.onJoinResponse = _handleJoinResponse;
    _mesh.onNodeKicked = (_) => _goKicked();
    _mesh.onPermissionError = _showPermissionError;
    _mesh.addListener(() {
      if (mounted) setState(() {});
    });
    _theme.addListener(_onThemeChanged);

    _addSys('FABRIC: ${widget.meshId}');
    _addSys('ROLE: ${widget.role.name.toUpperCase()}');
    _addSys('Tap START to connect');
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  void _onTabChanged() {
    if (_tabCtrl.indexIsChanging) return;
    if (_tabCtrl.index == 0) setState(() => _broadcastUnread = 0);
    if (_tabCtrl.index == 1 && _chatTarget != null) {
      setState(() => _unread.remove(_chatTarget));
    }
    setState(() {});
  }

  @override
  void dispose() {
    _theme.removeListener(_onThemeChanged);
    _mesh.stop();
    _tabCtrl.removeListener(_onTabChanged);
    _tabCtrl.dispose();
    _broadcastCtrl.dispose();
    _privateCtrl.dispose();
    _broadcastScroll.dispose();
    for (final sc in _chatScrolls.values) {
      sc.dispose();
    }
    super.dispose();
  }

  void _addSys(String msg) {
    if (!mounted) return;
    setState(() {
      _broadcast.add(
        MeshMessage(
          id: '${DateTime.now().microsecondsSinceEpoch}',
          from: 'SYS',
          type: MessageType.sys,
          content: msg,
          timestamp: DateTime.now(),
        ),
      );
    });
    _scrollBottom(_broadcastScroll);
  }

  void _handleMessage(MeshMessage msg) {
    if (!mounted) return;
    if (msg.type == MessageType.ack) {
      setState(() {
        for (final list in _privateChats.values) {
          for (final m in list) {
            if (m.id == msg.content) m.delivered = true;
          }
        }
      });
      return;
    }
    setState(() {
      if (msg.isBroadcast) {
        _broadcast.add(msg);
        if (_tabCtrl.index != 0) _broadcastUnread++;
        _scrollBottom(_broadcastScroll);
      } else {
        final key = msg.from == _mesh.nodeName ? msg.to! : msg.from;
        _chatScrolls.putIfAbsent(key, () => ScrollController());
        _privateChats.putIfAbsent(key, () => []).add(msg);
        if (_tabCtrl.index != 1 || _chatTarget != key) {
          _unread[key] = (_unread[key] ?? 0) + 1;
        } else {
          _scrollBottom(_chatScrolls[key]);
        }
      }
    });
  }

  void _handleJoinRequest(MeshPeer peer) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _JoinRequestDialog(
        peer: peer,
        onApprove: () {
          Navigator.pop(context);
          _mesh.approveJoin(peer);
        },
        onReject: () {
          Navigator.pop(context);
          _mesh.rejectJoin(peer);
        },
      ),
    );
  }

  void _handleJoinResponse(bool approved) {
    if (!mounted) return;
    setState(() {});
    if (!approved) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xCC10182E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: _red.withValues(alpha: .3)),
          ),
          title: Text(
            'Access Denied',
            style: GoogleFonts.oxanium(
              color: _red,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            'Host rejected your join request or credentials mismatch.',
            style: GoogleFonts.shareTechMono(color: _text, fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const SetupScreen()),
                );
              },
              child: Text(
                'GO BACK',
                style: GoogleFonts.oxanium(
                  color: _accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }
  }

  void _showPermissionError(PermissionError err) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xCC10182E),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: _amber.withValues(alpha: .4)),
        ),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: _amber, size: 20),
            const SizedBox(width: 8),
            Text(
              'Permissions Required',
              style: GoogleFonts.oxanium(
                color: _amber,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              err.message,
              style: GoogleFonts.shareTechMono(
                color: _text,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            if (err.needsSettings) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _amberBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _amber.withValues(alpha: .3)),
                ),
                child: Text(
                  'Go to:\nSettings → Apps → MeshTalkie → Permissions',
                  style: GoogleFonts.shareTechMono(
                    color: _amber,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'DISMISS',
              style: GoogleFonts.oxanium(
                color: _textDim,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (err.needsSettings)
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await openAppSettings();
              },
              child: Text(
                'OPEN SETTINGS',
                style: GoogleFonts.oxanium(
                  color: _amber,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await _mesh.start();
              },
              child: Text(
                'RETRY',
                style: GoogleFonts.oxanium(
                  color: _green,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _goKicked() {
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const _KickedScreen()));
  }

  void _scrollBottom(ScrollController? sc) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (sc != null &&
          sc.hasClients &&
          sc.position.hasContentDimensions &&
          sc.position.maxScrollExtent > 0) {
        sc.animateTo(
          sc.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendBroadcast() {
    final text = _broadcastCtrl.text.trim();
    if (text.isEmpty || !_mesh.isRunning || !_mesh.joinApproved) return;
    _mesh.broadcastText(text);
    _handleMessage(
      MeshMessage(
        id: '${DateTime.now().microsecondsSinceEpoch}_me',
        from: _mesh.nodeName,
        type: MessageType.text,
        content: text,
        timestamp: DateTime.now(),
        delivered: true,
      ),
    );
    _broadcastCtrl.clear();
  }

  Future<void> _sendPrivate() async {
    final node = _chatTarget;
    if (node == null) return;
    final text = _privateCtrl.text.trim();
    if (text.isEmpty || !_mesh.isRunning || !_mesh.joinApproved) return;

    final msg = MeshMessage(
      id: '${DateTime.now().microsecondsSinceEpoch}_me',
      from: _mesh.nodeName,
      to: node,
      type: MessageType.text,
      content: text,
      timestamp: DateTime.now(),
    );
    final sent = await _mesh.sendPrivateText(node, text);
    msg.delivered = sent;
    _handleMessage(msg);
    _privateCtrl.clear();
  }

  void _confirmClear(String title, String msg, VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (_) => _ConfirmDialog(
        title: title,
        message: msg,
        confirmLabel: 'CLEAR',
        confirmColor: _red,
        onConfirm: onConfirm,
      ),
    );
  }

  // ── Build ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: _CrystalBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: Stack(
                  children: [
                    Column(
                      children: [
                        Expanded(
                          child: TabBarView(
                            controller: _tabCtrl,
                            physics: const BouncingScrollPhysics(),
                            children: [
                              _buildBroadcastTab(),
                              _buildPrivateTab(),
                              _buildNodesTab(),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (!_mesh.joinApproved &&
                        _mesh.isRunning &&
                        widget.role == NodeRole.guest)
                      _WaitingOverlay(
                        status: _mesh.currentStatus,
                        onCancel: () => _mesh.stop(),
                      ),
                  ],
                ),
              ),
              _buildTabBar(),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return _GlassBar(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      borderRadius: BorderRadius.circular(22),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => showDialog(
              context: context,
              builder: (_) => _ConfirmDialog(
                title: 'Exit Mesh?',
                message: 'Disconnect and return to setup?',
                confirmLabel: 'EXIT',
                confirmColor: _red,
                onConfirm: () {
                  _mesh.stop();
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const SetupScreen()),
                  );
                },
              ),
            ),
            child: Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _surface2,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _border),
              ),
              child: Icon(Icons.home_rounded, color: _textDim, size: 18),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      widget.nodeName,
                      style: GoogleFonts.shareTechMono(
                        color: widget.role == NodeRole.public
                            ? _green
                            : _accent,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 6),
                    _RoleBadge(role: widget.role),
                  ],
                ),
                Text(
                  _mesh.isRunning
                      ? (_mesh.joinApproved
                            ? _mesh.meshSummary
                            : _mesh.currentStatus)
                      : 'offline',
                  style: GoogleFonts.shareTechMono(
                    color: _textDim,
                    fontSize: 10,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Pending badge (host only)
          if (widget.role == NodeRole.host && _mesh.pendingRequests.isNotEmpty)
            GestureDetector(
              onTap: () => _handleJoinRequest(_mesh.pendingRequests.first),
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: _amberBg,
                  border: Border.all(color: _amber.withValues(alpha: .4)),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.person_add_rounded,
                      size: 13,
                      color: _amber,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${_mesh.pendingRequests.length}',
                      style: GoogleFonts.oxanium(
                        color: _amber,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          _AnimatedDot(active: _mesh.isRunning && _mesh.joinApproved),
          const SizedBox(width: 8),

          _StartStopButton(
            isRunning: _mesh.isRunning,
            isStarting:
                _mesh.isRunning &&
                !_mesh.joinApproved &&
                widget.role != NodeRole.host &&
                widget.role != NodeRole.public,
            role: widget.role,
            onTap: () async {
              if (_mesh.isRunning) {
                await _mesh.stop();
              } else {
                await _mesh.start();
              }
            },
          ),
        ],
      ),
    );
  }

  // ── Tab bar ─────────────────────────────────────────────────────────────────
  Widget _buildTabBar() {
    final privateUnread = _unread.values.fold(0, (a, b) => a + b);
    return _GlassBar(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      padding: const EdgeInsets.all(5),
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 58,
        child: Row(
          children: [
            _TabItem(
              index: 0,
              ctrl: _tabCtrl,
              icon: Icons.campaign_rounded,
              label: 'BROADCAST',
              badge: _broadcastUnread,
            ),
            _TabItem(
              index: 1,
              ctrl: _tabCtrl,
              icon: Icons.lock_rounded,
              label: 'PRIVATE',
              badge: privateUnread,
            ),
            _TabItem(
              index: 2,
              ctrl: _tabCtrl,
              icon: Icons.device_hub_rounded,
              label: 'NODES',
              badge: _mesh.pendingRequests.length,
              badgeColor: _amber,
            ),
          ],
        ),
      ),
    );
  }

  // ── Broadcast tab ───────────────────────────────────────────────────────────
  Widget _buildBroadcastTab() {
    final canSend = _mesh.isRunning && _mesh.joinApproved;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          color: _surface2,
          child: Row(
            children: [
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  color: _green,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${_mesh.approvedNodes.length} nodes · '
                  '${_broadcast.where((m) => m.type == MessageType.text).length} messages',
                  style: GoogleFonts.shareTechMono(
                    color: _textDim,
                    fontSize: 10,
                  ),
                ),
              ),
              if (_broadcast.isNotEmpty)
                GestureDetector(
                  onTap: () => _confirmClear(
                    'Clear Broadcast',
                    'Delete all broadcast messages?',
                    () => setState(() => _broadcast.clear()),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.delete_sweep_rounded,
                        size: 15,
                        color: _textDim,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'CLEAR',
                        style: GoogleFonts.oxanium(
                          color: _textDim,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: _broadcast.isEmpty
              ? _emptyState('No messages yet')
              : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  controller: _broadcastScroll,
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 10,
                  ),
                  itemCount: _broadcast.length,
                  itemBuilder: (_, i) =>
                      _Bubble(msg: _broadcast[i], myName: widget.nodeName),
                ),
        ),
        _buildInput(
          ctrl: _broadcastCtrl,
          hint: canSend
              ? 'Message everyone...'
              : _mesh.isRunning
              ? _mesh.currentStatus
              : 'Tap START',
          enabled: canSend,
          onSend: _sendBroadcast,
        ),
      ],
    );
  }

  // ── Private tab ─────────────────────────────────────────────────────────────
  Widget _buildPrivateTab() {
    if (_chatTarget == null) return _buildDMPicker();
    return _buildDMView(_chatTarget!);
  }

  Widget _buildDMPicker() {
    final nodes = _mesh.approvedNodes
        .where((n) => n != widget.nodeName)
        .toList();
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: const BoxDecoration(
            color: _surface2,
            border: Border(bottom: BorderSide(color: _border)),
          ),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  color: _accent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(width: 10),
              Text(
                'PRIVATE CHATS',
                style: GoogleFonts.oxanium(
                  color: _accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
              SizedBox(width: 6),
              Text(
                'select a node',
                style: GoogleFonts.shareTechMono(color: _textDim, fontSize: 10),
              ),
            ],
          ),
        ),
        Expanded(
          child: nodes.isEmpty
              ? _emptyState(
                  'No nodes available',
                  icon: Icons.lock_person_rounded,
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  itemCount: nodes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final node = nodes[i];
                    final unread = _unread[node] ?? 0;
                    final lastMsg = _privateChats[node]?.isNotEmpty == true
                        ? _privateChats[node]!.last.content
                        : null;
                    return _NodeChatTile(
                      name: node,
                      lastMsg: lastMsg,
                      unread: unread,
                      onTap: () => setState(() {
                        _chatTarget = node;
                        _unread.remove(node);
                        _chatScrolls.putIfAbsent(
                          node,
                          () => ScrollController(),
                        );
                      }),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDMView(String node) {
    final msgs = _privateChats[node] ?? [];
    final canSend = _mesh.isRunning && _mesh.joinApproved;
    final sc = _chatScrolls.putIfAbsent(node, () => ScrollController());
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: const BoxDecoration(
            color: _surface2,
            border: Border(bottom: BorderSide(color: _border)),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => _chatTarget = null),
                child: Container(
                  padding: EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _accentBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.arrow_back_ios_rounded,
                    size: 13,
                    color: _accent,
                  ),
                ),
              ),
              SizedBox(width: 12),
              _NodeAvatar(name: node, size: 32, color: _accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      node,
                      style: GoogleFonts.shareTechMono(
                        color: _text,
                        fontSize: 13,
                      ),
                    ),
                    Row(
                      children: [
                        Icon(Icons.lock_rounded, size: 9, color: _textDim),
                        SizedBox(width: 3),
                        Text(
                          'end-to-end encrypted',
                          style: GoogleFonts.shareTechMono(
                            color: _textDim,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => _confirmClear(
                  'Clear Chat',
                  'Delete all messages with $node?',
                  () => setState(() {
                    _privateChats[node]?.clear();
                    _unread.remove(node);
                  }),
                ),
                child: Icon(
                  Icons.delete_sweep_rounded,
                  size: 18,
                  color: _textDim,
                ),
              ),
              if (widget.role == NodeRole.host) ...[
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => showDialog(
                    context: context,
                    builder: (_) => _ConfirmDialog(
                      title: 'Remove Node',
                      message: 'Kick "$node" from the mesh?',
                      confirmLabel: 'KICK',
                      confirmColor: _red,
                      onConfirm: () => _mesh.kickNode(node),
                    ),
                  ),
                  child: const Icon(
                    Icons.person_remove_rounded,
                    size: 18,
                    color: _red,
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: msgs.isEmpty
              ? _emptyState('Send a private message...')
              : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  controller: sc,
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 10,
                  ),
                  itemCount: msgs.length,
                  itemBuilder: (_, i) =>
                      _Bubble(msg: msgs[i], myName: widget.nodeName),
                ),
        ),
        _buildInput(
          ctrl: _privateCtrl,
          hint: canSend ? 'Message $node...' : 'Locked',
          enabled: canSend,
          onSend: _sendPrivate,
          isPrivate: true,
        ),
      ],
    );
  }

  // ── Nodes tab ────────────────────────────────────────────────────────────────
  Widget _buildNodesTab() {
    final pending = _mesh.pendingRequests;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(14),
      children: [
        // Status card
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: _mesh.isRunning && _mesh.joinApproved
                ? _greenBg.withValues(alpha: .4)
                : _surface2,
            border: Border.all(
              color: _mesh.isRunning && _mesh.joinApproved
                  ? _green.withValues(alpha: .3)
                  : _border,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              _AnimatedDot(active: _mesh.isRunning && _mesh.joinApproved),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _mesh.isRunning
                          ? (_mesh.joinApproved
                                ? (widget.role == NodeRole.host
                                      ? 'You are HOST'
                                      : 'Connected · ${widget.role.name.toUpperCase()}')
                                : _mesh.currentStatus)
                          : 'Mesh offline',
                      style: GoogleFonts.oxanium(
                        color: _mesh.isRunning && _mesh.joinApproved
                            ? _green
                            : _textDim,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _mesh.isRunning ? _mesh.meshSummary : '─',
                      style: GoogleFonts.shareTechMono(
                        color: _textDim,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── Speed stats bar ──────────────────────────────────────────────────
        if (_mesh.isRunning) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _surface2,
              border: Border.all(color: _border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                _MeshStat(
                  label: 'DIRECT',
                  value: '${_mesh.peerMap.length}',
                  color: _green,
                ),
                SizedBox(width: 2),
                Container(width: 1, height: 28, color: _border),
                SizedBox(width: 2),
                _MeshStat(
                  label: 'TOTAL',
                  value: '${_mesh.approvedNodes.length}',
                  color: _accent,
                ),
                const SizedBox(width: 2),
                Container(width: 1, height: 28, color: _border),
                const SizedBox(width: 2),
                _MeshStat(
                  label: 'PENDING',
                  value: '${pending.length}',
                  color: _amber,
                ),
                SizedBox(width: 2),
                Container(width: 1, height: 28, color: _border),
                SizedBox(width: 2),
                _MeshStat(label: 'TTL', value: '${15}', color: _textDim),
              ],
            ),
          ),
        ],

        if (widget.role == NodeRole.host && pending.isNotEmpty) ...[
          _SectionHeader('JOIN REQUESTS', color: _amber),
          const SizedBox(height: 8),
          ...pending.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _PendingRequestCard(
                peer: p,
                onApprove: () => _mesh.approveJoin(p),
                onReject: () => _mesh.rejectJoin(p),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],

        _SectionHeader('NETWORK MAP'),
        const SizedBox(height: 8),
        _NodeInfoCard(
          name: widget.nodeName,
          badge: widget.role == NodeRole.host
              ? 'HOST'
              : widget.role == NodeRole.public
              ? 'PUBLIC'
              : 'YOU',
          badgeColor: widget.role == NodeRole.host
              ? _amber
              : widget.role == NodeRole.public
              ? _green
              : _accent,
          status: 'self · 0 hops',
          isSelf: true,
        ),
        const SizedBox(height: 8),
        ..._mesh.approvedNodes.where((n) => n != widget.nodeName).map((node) {
          final route = _mesh.routingTable[node];
          final hops = route?.distance ?? 0;
          final isDirect = _mesh.peerMap.values.any((p) => p.nodeName == node);
          final altCount = route?.alternates.length ?? 0;
          final statusStr = isDirect
              ? 'direct · ${altCount > 0 ? "$altCount alt path${altCount > 1 ? "s" : ""}" : "no alt"}'
              : '$hops hop${hops != 1 ? "s" : ""} · ${altCount > 0 ? "$altCount alt" : "single path"}';
          return Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: _NodeInfoCard(
              name: node,
              badge: isDirect ? 'DIRECT' : '${hops}HOP',
              badgeColor: isDirect ? _green : (hops <= 2 ? _accent : _amber),
              status: statusStr,
              onMessage: () => setState(() {
                _chatTarget = node;
                _chatScrolls.putIfAbsent(node, () => ScrollController());
                _tabCtrl.animateTo(1);
              }),
              onKick: widget.role == NodeRole.host
                  ? () => showDialog(
                      context: context,
                      builder: (_) => _ConfirmDialog(
                        title: 'Remove Node',
                        message: 'Kick "$node" from the mesh?',
                        confirmLabel: 'KICK',
                        confirmColor: _red,
                        onConfirm: () => _mesh.kickNode(node),
                      ),
                    )
                  : null,
            ),
          );
        }),
      ],
    );
  }

  // ── Shared input bar ─────────────────────────────────────────────────────────
  Widget _buildInput({
    required TextEditingController ctrl,
    required String hint,
    required bool enabled,
    required VoidCallback onSend,
    bool isPrivate = false,
  }) {
    return _GlassBar(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      borderRadius: BorderRadius.circular(28),
      child: Row(
        children: [
          if (isPrivate) ...[
            const Icon(Icons.lock_rounded, size: 13, color: _green),
            SizedBox(width: 6),
          ],
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 14),
              decoration: _glass(
                tint: isPrivate ? _green : _accent,
                radius: 999,
                borderColor: enabled
                    ? Colors.white.withValues(alpha: .30)
                    : Colors.white.withValues(alpha: .12),
              ),
              child: TextField(
                controller: ctrl,
                enabled: enabled,
                style: GoogleFonts.shareTechMono(color: _text, fontSize: 14),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: GoogleFonts.shareTechMono(
                    color: _dim,
                    fontSize: 14,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                ),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _Pressable(
            onTap: enabled ? onSend : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              width: 44,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: enabled
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isPrivate
                            ? [_green, _accent]
                            : [_accent, _violet],
                      )
                    : null,
                color: enabled ? null : Colors.white.withValues(alpha: .08),
                border: Border.all(color: Colors.white.withValues(alpha: .35)),
                boxShadow: enabled
                    ? [
                        BoxShadow(
                          color: (isPrivate ? _green : _accent).withValues(
                            alpha: .38,
                          ),
                          blurRadius: 8,
                          offset: const Offset(0, 5),
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                Icons.send_rounded,
                size: 19,
                color: enabled ? Colors.white : _dim,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(String msg, {IconData? icon}) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon ?? Icons.chat_bubble_outline_rounded, color: _dim, size: 36),
        SizedBox(height: 10),
        Text(
          msg,
          style: GoogleFonts.shareTechMono(color: _textDim, fontSize: 12),
        ),
      ],
    ),
  );
}

// ═════════════════════════════════════════════════════════════════════════════
// Top-level widget classes (NOT methods — this was the original bug)
// ═════════════════════════════════════════════════════════════════════════════

class _StartStopButton extends StatelessWidget {
  final bool isRunning, isStarting;
  final NodeRole role;
  final VoidCallback onTap;

  const _StartStopButton({
    required this.isRunning,
    required this.isStarting,
    required this.role,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color col = isRunning
        ? _red
        : role == NodeRole.public
        ? _green
        : _accent;

    return _Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [col.withValues(alpha: .42), col.withValues(alpha: .16)],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: .38)),
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: col.withValues(alpha: .28),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isStarting) ...[
              SizedBox(
                width: 10,
                height: 10,
                child: CircularProgressIndicator(strokeWidth: 1.5, color: col),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              isRunning ? 'STOP' : 'START',
              style: GoogleFonts.oxanium(
                color: col,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final NodeRole role;
  const _RoleBadge({required this.role});
  @override
  Widget build(BuildContext context) {
    final label = role == NodeRole.host
        ? 'HOST'
        : role == NodeRole.public
        ? 'PUBLIC'
        : 'GUEST';
    final color = role == NodeRole.host
        ? _amber
        : role == NodeRole.public
        ? _green
        : _accent;
    final bg = role == NodeRole.host
        ? _amberBg
        : role == NodeRole.public
        ? _greenBg.withValues(alpha: .3)
        : _accentBg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: color.withValues(alpha: .3)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: GoogleFonts.oxanium(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: .5,
        ),
      ),
    );
  }
}

class _WaitingOverlay extends StatelessWidget {
  final String status;
  final VoidCallback onCancel;
  const _WaitingOverlay({required this.status, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
          child: Container(
            color: _bg.withValues(alpha: .80),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const _RadarAnimation(color: _amber),
                const SizedBox(height: 28),
                Text(
                  'Connecting to Fabric...',
                  style: GoogleFonts.oxanium(
                    color: _amber,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
                SizedBox(height: 8),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    status,
                    style: GoogleFonts.shareTechMono(
                      color: _textDim,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 36),
                GestureDetector(
                  onTap: onCancel,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: _redBg,
                      border: Border.all(color: _red.withValues(alpha: .45)),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'CANCEL',
                      style: GoogleFonts.oxanium(
                        color: _red,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PulseIcon extends StatefulWidget {
  final IconData icon;
  final Color color;
  const _PulseIcon({required this.icon, required this.color});
  @override
  State<_PulseIcon> createState() => _PulseIconState();
}

class _PulseIconState extends State<_PulseIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    builder: (_, _) => Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.color.withValues(alpha: .1 + _ctrl.value * .1),
        border: Border.all(
          color: widget.color.withValues(alpha: .3 + _ctrl.value * .3),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: widget.color.withValues(alpha: _ctrl.value * .2),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Icon(widget.icon, color: widget.color, size: 30),
    ),
  );
}

class _RadarAnimation extends StatefulWidget {
  final Color color;
  const _RadarAnimation({required this.color});
  @override
  State<_RadarAnimation> createState() => _RadarAnimationState();
}

class _RadarAnimationState extends State<_RadarAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    builder: (_, _) => SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ...List.generate(3, (i) {
            final p = (_ctrl.value + i / 3) % 1.0;
            return Container(
              width: 120 * p,
              height: 120 * p,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: widget.color.withValues(alpha: 1 - p),
                  width: 2,
                ),
              ),
            );
          }),
          Icon(Icons.radar_rounded, color: widget.color, size: 40),
        ],
      ),
    ),
  );
}

class _Bubble extends StatelessWidget {
  final MeshMessage msg;
  final String myName;
  const _Bubble({required this.msg, required this.myName});

  @override
  Widget build(BuildContext context) {
    final isMe = msg.from == myName;
    final isSys = msg.type == MessageType.sys;

    if (isSys) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _surface2,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _border),
          ),
          child: Text(
            msg.content,
            style: GoogleFonts.shareTechMono(color: _textDim, fontSize: 10),
          ),
        ),
      );
    }

    return _FadeSlideIn(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: 10,
          left: isMe ? 60 : 0,
          right: isMe ? 0 : 60,
        ),
        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isMe ? 'You' : msg.from,
                    style: GoogleFonts.shareTechMono(
                      color: isMe ? _accent : _green,
                      fontSize: 10,
                    ),
                  ),
                  if (!msg.isBroadcast) ...[
                    SizedBox(width: 4),
                    Icon(Icons.lock_rounded, size: 9, color: _textDim),
                  ],
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              decoration: _glass(
                tint: isMe ? _accent : _violet,
                radius: 20,
                borderColor: isMe
                    ? _accent.withValues(alpha: .45)
                    : Colors.white.withValues(alpha: .26),
              ),
              child: Text(
                msg.content,
                style: GoogleFonts.shareTechMono(
                  color: _text,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _fmt(msg.timestamp),
                    style: GoogleFonts.shareTechMono(color: _dim, fontSize: 9),
                  ),
                  if (isMe) ...[
                    SizedBox(width: 4),
                    Icon(
                      msg.delivered
                          ? Icons.done_all_rounded
                          : Icons.schedule_rounded,
                      size: 10,
                      color: msg.delivered ? _green : _dim,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

class _TabItem extends StatelessWidget {
  final int index;
  final TabController ctrl;
  final IconData icon;
  final String label;
  final int badge;
  final Color badgeColor;
  const _TabItem({
    required this.index,
    required this.ctrl,
    required this.icon,
    required this.label,
    this.badge = 0,
    this.badgeColor = _red,
  });
  @override
  Widget build(BuildContext context) {
    final sel = ctrl.index == index;
    return Expanded(
      child: _Pressable(
        onTap: () => ctrl.animateTo(
          index,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        ),
        child: AnimatedScale(
          scale: sel ? 1.05 : 1.0,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              gradient: sel
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        _violet.withValues(alpha: .55),
                        _orange.withValues(alpha: .45),
                      ],
                    )
                  : null,
              border: Border.all(
                color: sel
                    ? Colors.white.withValues(alpha: .38)
                    : Colors.transparent,
              ),
              borderRadius: BorderRadius.circular(999),
              boxShadow: sel
                  ? [
                      BoxShadow(
                        color: _accent.withValues(alpha: .22),
                        blurRadius: 14,
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(icon, size: 21, color: sel ? Colors.white : _textDim),
                  ],
                ),
                SizedBox(height: 3),
                Text(
                  label,
                  style: GoogleFonts.oxanium(
                    color: sel ? Colors.white : _textDim,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .6,
                  ),
                ),
                if (badge > 0) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '$badge',
                      style: GoogleFonts.oxanium(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NodeAvatar extends StatelessWidget {
  final String name;
  final double size;
  final Color color;
  const _NodeAvatar({
    required this.name,
    required this.size,
    required this.color,
  });
  @override
  Widget build(BuildContext context) {
    final ini = name.length >= 2
        ? name.substring(0, 2).toUpperCase()
        : name.toUpperCase();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: .55), color.withValues(alpha: .16)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: .38)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: .28),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Text(
          ini,
          style: GoogleFonts.oxanium(
            color: Colors.white,
            fontSize: size * .35,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _NodeChatTile extends StatelessWidget {
  final String name;
  final String? lastMsg;
  final int unread;
  final VoidCallback onTap;
  const _NodeChatTile({
    required this.name,
    this.lastMsg,
    required this.unread,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => _Pressable(
    onTap: onTap,
    child: Container(
      padding: EdgeInsets.all(14),
      decoration: _glass(
        tint: _accent,
        radius: 20,
        borderColor: unread > 0
            ? _accent.withValues(alpha: .55)
            : Colors.white.withValues(alpha: .26),
      ),
      child: Row(
        children: [
          _NodeAvatar(name: name, size: 40, color: _accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: GoogleFonts.shareTechMono(color: _text, fontSize: 14),
                ),
                if (lastMsg != null)
                  Text(
                    lastMsg!,
                    style: GoogleFonts.shareTechMono(
                      color: _textDim,
                      fontSize: 11,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
              ],
            ),
          ),
          if (unread > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _red,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                '$unread',
                style: GoogleFonts.shareTechMono(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _NodeInfoCard extends StatelessWidget {
  final String name, badge, status;
  final Color badgeColor;
  final bool isSelf;
  final VoidCallback? onMessage, onKick;
  const _NodeInfoCard({
    required this.name,
    required this.badge,
    required this.badgeColor,
    required this.status,
    this.isSelf = false,
    this.onMessage,
    this.onKick,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _glass(
      tint: badgeColor,
      radius: 20,
      borderColor: badgeColor.withValues(alpha: .35),
    ),
    child: Row(
      children: [
        _NodeAvatar(name: name, size: 38, color: badgeColor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: GoogleFonts.shareTechMono(color: _text, fontSize: 14),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: .1),
                      border: Border.all(
                        color: badgeColor.withValues(alpha: .3),
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      badge,
                      style: GoogleFonts.oxanium(
                        color: badgeColor,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(width: 6),
                  Text(
                    status,
                    style: GoogleFonts.shareTechMono(
                      color: _textDim,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (!isSelf)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onMessage != null)
                IconButton(
                  icon: Icon(Icons.chat_rounded, color: _accent, size: 18),
                  onPressed: onMessage,
                ),
              if (onKick != null)
                IconButton(
                  icon: const Icon(
                    Icons.person_remove_rounded,
                    color: _red,
                    size: 18,
                  ),
                  onPressed: onKick,
                ),
            ],
          ),
      ],
    ),
  );
}

class _PendingRequestCard extends StatelessWidget {
  final MeshPeer peer;
  final VoidCallback onApprove, onReject;
  const _PendingRequestCard({
    required this.peer,
    required this.onApprove,
    required this.onReject,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _glass(
      tint: _amber,
      radius: 20,
      borderColor: _amber.withValues(alpha: .5),
    ),
    child: Row(
      children: [
        _NodeAvatar(name: peer.nodeName, size: 36, color: _amber),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                peer.nodeName,
                style: GoogleFonts.shareTechMono(color: _text, fontSize: 14),
              ),
              Text(
                'Requesting to join',
                style: GoogleFonts.shareTechMono(color: _amber, fontSize: 10),
              ),
            ],
          ),
        ),
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.close_rounded, color: _red, size: 20),
              onPressed: onReject,
            ),
            IconButton(
              icon: const Icon(Icons.check_rounded, color: _green, size: 20),
              onPressed: onApprove,
            ),
          ],
        ),
      ],
    ),
  );
}

class _JoinRequestDialog extends StatelessWidget {
  final MeshPeer peer;
  final VoidCallback onApprove, onReject;
  const _JoinRequestDialog({
    required this.peer,
    required this.onApprove,
    required this.onReject,
  });
  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: const Color(0xCC10182E),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
      side: BorderSide(color: _amber.withValues(alpha: .3)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.person_add_rounded, color: _amber, size: 40),
          const SizedBox(height: 16),
          Text(
            'Join Request',
            style: GoogleFonts.oxanium(
              color: _amber,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            peer.nodeName,
            style: GoogleFonts.shareTechMono(
              color: _accent,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onReject,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _red,
                    side: BorderSide(color: _red.withValues(alpha: .4)),
                  ),
                  child: const Text('REJECT'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: onApprove,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _greenBg,
                    foregroundColor: _green,
                    side: BorderSide(color: _green.withValues(alpha: .4)),
                  ),
                  child: const Text('APPROVE'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _ConfirmDialog extends StatelessWidget {
  final String title, message, confirmLabel;
  final Color confirmColor;
  final VoidCallback onConfirm;
  const _ConfirmDialog({
    required this.title,
    required this.message,
    this.confirmLabel = 'CLEAR',
    this.confirmColor = _red,
    required this.onConfirm,
  });
  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: const Color(0xCC10182E),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: _border),
    ),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: GoogleFonts.oxanium(
              color: _text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 10),
          Text(
            message,
            style: GoogleFonts.shareTechMono(
              color: _textDim,
              fontSize: 12,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'CANCEL',
                    style: GoogleFonts.oxanium(
                      color: _textDim,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onConfirm();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: confirmColor.withValues(alpha: .15),
                    foregroundColor: confirmColor,
                    side: BorderSide(color: confirmColor.withValues(alpha: .4)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    confirmLabel,
                    style: GoogleFonts.oxanium(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  final String text;
  final Color? color;
  const _SectionHeader(this.text, {this.color});
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: GoogleFonts.oxanium(
      color: color ?? _textDim,
      fontSize: 10,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.5,
    ),
  );
}

class _AnimatedDot extends StatefulWidget {
  final bool active;
  const _AnimatedDot({required this.active});
  @override
  State<_AnimatedDot> createState() => _AnimatedDotState();
}

class _AnimatedDotState extends State<_AnimatedDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: .3, end: 1).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => !widget.active
      ? SizedBox(
          width: 8,
          height: 8,
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: _dim),
          ),
        )
      : AnimatedBuilder(
          animation: _anim,
          builder: (_, _) => Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _green,
              boxShadow: [
                BoxShadow(
                  color: _green.withValues(alpha: _anim.value),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
        );
}

class _MeshStat extends StatelessWidget {
  final String label, value;
  final Color color;
  const _MeshStat({
    required this.label,
    required this.value,
    required this.color,
  });
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: GoogleFonts.shareTechMono(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.oxanium(
            color: _textDim,
            fontSize: 8,
            letterSpacing: .8,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

/// Palette button that opens the theme customizer.
class _ThemeButton extends StatelessWidget {
  const _ThemeButton();
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        showModalBottomSheet(
          context: context,
          backgroundColor: Colors.transparent,
          isScrollControlled: true,
          builder: (_) => const _ThemeSheet(),
        );
      },
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [_violet, _orange]),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: .35)),
          boxShadow: [
            BoxShadow(
              color: _violet.withValues(alpha: .45),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Icon(Icons.palette_rounded, color: Colors.white, size: 18),
      ),
    );
  }
}

/// Crystal-glass theme customizer: 6 presets + a custom colour slider.
/// Applies instantly to the whole app and is remembered on restart.
class _ThemeSheet extends StatefulWidget {
  const _ThemeSheet();
  @override
  State<_ThemeSheet> createState() => _ThemeSheetState();
}

class _ThemeSheetState extends State<_ThemeSheet> {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.fromLTRB(12, 0, 12, 12),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * .88,
      ),
      padding: EdgeInsets.fromLTRB(20, 14, 20, 24),
      decoration: _glass(
        tint: _violet,
        radius: 28,
      ).copyWith(color: _bg.withValues(alpha: .92)),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .28),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Customize theme',
              style: GoogleFonts.oxanium(
                color: _text,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'Tap a theme — it applies everywhere, instantly.',
              style: GoogleFonts.shareTechMono(color: _textDim, fontSize: 11),
            ),
            const SizedBox(height: 18),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _themePresets.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: .92,
              ),
              itemBuilder: (context, i) {
                final t = _themePresets[i];
                final selected = _themeIndex == i;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _applyTheme(i);
                    setState(() {});
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [t.bgTop, t.bg],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: selected
                            ? t.accent
                            : Colors.white.withValues(alpha: .14),
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [t.primary, t.secondary],
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: t.primary.withValues(alpha: .55),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: selected
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : null,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t.name,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.oxanium(
                            color: _text,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            SizedBox(height: 20),
            Row(
              children: [
                Icon(Icons.color_lens_rounded, color: _accent, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Custom colour',
                  style: GoogleFonts.oxanium(
                    color: _text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Spacer(),
                if (_themeIndex < 0)
                  Text(
                    'ACTIVE',
                    style: GoogleFonts.shareTechMono(
                      color: _accent,
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              height: 14,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  colors: [
                    for (var h = 0; h <= 360; h += 30)
                      HSVColor.fromAHSV(1, h.toDouble(), .8, 1).toColor(),
                  ],
                ),
              ),
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                activeTrackColor: Colors.transparent,
                inactiveTrackColor: Colors.transparent,
                thumbColor: _accent,
                overlayColor: _accent.withValues(alpha: .18),
              ),
              child: Slider(
                value: _customHue,
                min: 0,
                max: 360,
                onChanged: (v) {
                  _applyTheme(-1, v);
                  setState(() {});
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KickedScreen extends StatelessWidget {
  const _KickedScreen();
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _bg,
    body: _CrystalBackground(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.block_rounded, color: _red, size: 60),
            const SizedBox(height: 20),
            Text(
              'Removed from Mesh',
              style: GoogleFonts.oxanium(
                color: _red,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const SetupScreen()),
              ),
              child: const Text('REJOIN'),
            ),
          ],
        ),
      ),
    ),
  );
}
