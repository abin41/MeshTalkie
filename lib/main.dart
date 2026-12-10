import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';

import 'mesh_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
    return MaterialApp(
      title: 'MeshTalkie',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: _bg,
        colorScheme: const ColorScheme.dark(primary: _accent),
        splashColor: _accent.withOpacity(.08),
        highlightColor: _accent.withOpacity(.04),
      ),
      home: const SetupScreen(),
    );
  }
}

// ─── Palette · Crystal Glass ────────────────────────────────────────────────
const _bg = Color(0xFF030208);
const _surface = Color(0x14FFFFFF);
const _surface2 = Color(0x1FFFFFFF);
const _border = Color(0x38FFFFFF);
const _accent = Color(0xFF9D8CFF);
const _accentBg = Color(0x269D8CFF);
const _green = Color(0xFF3DFFC0);
const _greenBg = Color(0x263DFFC0);
const _red = Color(0xFFFF5C8A);
const _redBg = Color(0x26FF5C8A);
const _amber = Color(0xFFFFB84D);
const _amberBg = Color(0x26FFB84D);
const _dim = Color(0xFF7A7396);
const _textDim = Color(0xFFB9B2D9);
const _text = Color(0xFFF6F3FF);
const _violet = Color(0xFF7C5CFF);
const _orange = Color(0xFFFF7A59);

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
        Colors.white.withOpacity(.12),
        base.withOpacity(.06),
        Colors.white.withOpacity(.02),
      ],
      stops: const [0, .45, 1],
    ),
    border: Border.all(color: borderColor ?? Colors.white.withOpacity(.20)),
    borderRadius: BorderRadius.circular(radius),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(.22),
        blurRadius: 10,
        offset: const Offset(0, 4),
      ),
    ],
  );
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
        const Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(painter: _AuroraPainter())),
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
  const _AuroraPainter();

  void _blob(Canvas canvas, Offset center, double radius, Color color) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withOpacity(0)],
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
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0B0524), Color(0xFF030208), Color(0xFF07030A)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, base);

    // Aurora light blobs
    _blob(canvas, Offset(w * .08, h * .02), w * .95, _violet.withOpacity(.30));
    _blob(canvas, Offset(w * 1.02, h * .30), w * .80, _orange.withOpacity(.18));
    _blob(
      canvas,
      Offset(w * .55, h * .58),
      w * .90,
      const Color(0xFF3D5AFE).withOpacity(.12),
    );
    _blob(canvas, Offset(w * .95, h * 1.02), w * .95, _orange.withOpacity(.22));
    _blob(canvas, Offset(w * -.05, h * .88), w * .70, _green.withOpacity(.08));

    // Tiny distant mesh-node dots (sparse, no lines)
    final dot = Paint()..color = Colors.white.withOpacity(.16);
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
        colors: [Colors.transparent, Colors.black.withOpacity(.38)],
        stops: const [.62, 1],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, vignette);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
            Colors.white.withOpacity(.10),
            const Color(0xFF0D0820).withOpacity(.85),
          ],
        ),
        border: Border.all(color: Colors.white.withOpacity(.18)),
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.30),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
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

  @override
  void dispose() {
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
        pageBuilder: (_, a, __) => HomeScreen(
          nodeName: name,
          role: _role,
          meshId: meshId,
          password: pass,
        ),
        transitionDuration: const Duration(milliseconds: 430),
        transitionsBuilder: (_, a, __, child) {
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: _glass(tint: _orange, radius: 999),
                      child: Text(
                        'v3.8.2',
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
                        shaderCallback: (r) => const LinearGradient(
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
                      const SizedBox(height: 12),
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
                  duration: const Duration(milliseconds: 260),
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
                  delay: const Duration(milliseconds: 120),
                  child: Container(
                    padding: const EdgeInsets.all(18),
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
                              gradient: const LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [_violet, _orange],
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withOpacity(.4),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _violet.withOpacity(.45),
                                  blurRadius: 11,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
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
                        'MeshTalkie v3.8.2\n\nDecentralised offline P2P '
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
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            gradient: sel
                ? const LinearGradient(colors: [_violet, _orange])
                : null,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: sel ? Colors.white.withOpacity(.4) : Colors.transparent,
            ),
            boxShadow: sel
                ? [
                    BoxShadow(
                      color: _violet.withOpacity(.4),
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
              const SizedBox(width: 6),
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
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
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
          side: BorderSide(color: Colors.white.withOpacity(.25)),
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
            child: const Text('CLOSE', style: TextStyle(color: _accent)),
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
        const SizedBox(height: 7),
        Container(
          decoration: _glass(radius: 18),
          padding: const EdgeInsets.symmetric(horizontal: 14),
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

    _addSys('FABRIC: ${widget.meshId}');
    _addSys('ROLE: ${widget.role.name.toUpperCase()}');
    _addSys('Tap START to connect');
  }

  void _onTabChanged() {
    if (_tabCtrl.indexIsChanging) return;
    if (_tabCtrl.index == 0) setState(() => _broadcastUnread = 0);
    if (_tabCtrl.index == 1 && _chatTarget != null)
      setState(() => _unread.remove(_chatTarget));
    setState(() {});
  }

  @override
  void dispose() {
    _mesh.stop();
    _tabCtrl.removeListener(_onTabChanged);
    _tabCtrl.dispose();
    _broadcastCtrl.dispose();
    _privateCtrl.dispose();
    _broadcastScroll.dispose();
    for (final sc in _chatScrolls.values) sc.dispose();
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
            side: BorderSide(color: _red.withOpacity(.3)),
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
          side: BorderSide(color: _amber.withOpacity(.4)),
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
                  border: Border.all(color: _amber.withOpacity(.3)),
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
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _surface2,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _border),
              ),
              child: const Icon(Icons.home_rounded, color: _textDim, size: 18),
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
                  border: Border.all(color: _amber.withOpacity(.4)),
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
              const SizedBox(width: 10),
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
                      const Icon(
                        Icons.delete_sweep_rounded,
                        size: 15,
                        color: _textDim,
                      ),
                      const SizedBox(width: 4),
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
              const SizedBox(width: 10),
              Text(
                'PRIVATE CHATS',
                style: GoogleFonts.oxanium(
                  color: _accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(width: 6),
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
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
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
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _accentBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_rounded,
                    size: 13,
                    color: _accent,
                  ),
                ),
              ),
              const SizedBox(width: 12),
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
                        const Icon(
                          Icons.lock_rounded,
                          size: 9,
                          color: _textDim,
                        ),
                        const SizedBox(width: 3),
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
                child: const Icon(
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
                ? _greenBg.withOpacity(.4)
                : _surface2,
            border: Border.all(
              color: _mesh.isRunning && _mesh.joinApproved
                  ? _green.withOpacity(.3)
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
                const SizedBox(width: 2),
                Container(width: 1, height: 28, color: _border),
                const SizedBox(width: 2),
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
                const SizedBox(width: 2),
                Container(width: 1, height: 28, color: _border),
                const SizedBox(width: 2),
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
            padding: const EdgeInsets.only(bottom: 8),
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
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: _glass(
                tint: isPrivate ? _green : _accent,
                radius: 999,
                borderColor: enabled
                    ? Colors.white.withOpacity(.30)
                    : Colors.white.withOpacity(.12),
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
                color: enabled ? null : Colors.white.withOpacity(.08),
                border: Border.all(color: Colors.white.withOpacity(.35)),
                boxShadow: enabled
                    ? [
                        BoxShadow(
                          color: (isPrivate ? _green : _accent).withOpacity(
                            .38,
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
        const SizedBox(height: 10),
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

class _RoleButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String description;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const _RoleButton({
    required this.icon,
    required this.label,
    required this.description,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: _glass(
          tint: color,
          radius: 22,
          borderColor: color.withOpacity(.45),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color.withOpacity(.55), color.withOpacity(.18)],
                ),
                border: Border.all(color: Colors.white.withOpacity(.35)),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(.30),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 21),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: GoogleFonts.oxanium(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: GoogleFonts.shareTechMono(
                color: _textDim,
                fontSize: 9.5,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _SmallButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: _glass(radius: 999),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: _textDim),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.shareTechMono(
                color: _textDim,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
            colors: [col.withOpacity(.42), col.withOpacity(.16)],
          ),
          border: Border.all(color: Colors.white.withOpacity(.38)),
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: col.withOpacity(.28),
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
        ? _greenBg.withOpacity(.3)
        : _accentBg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: color.withOpacity(.3)),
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
            color: _bg.withOpacity(.80),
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
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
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
                      border: Border.all(color: _red.withOpacity(.45)),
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
    builder: (_, __) => Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.color.withOpacity(.1 + _ctrl.value * .1),
        border: Border.all(
          color: widget.color.withOpacity(.3 + _ctrl.value * .3),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: widget.color.withOpacity(_ctrl.value * .2),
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
    builder: (_, __) => SizedBox(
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
                  color: widget.color.withOpacity(1 - p),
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
                    const SizedBox(width: 4),
                    const Icon(Icons.lock_rounded, size: 9, color: _textDim),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              decoration: _glass(
                tint: isMe ? _accent : _violet,
                radius: 20,
                borderColor: isMe
                    ? _accent.withOpacity(.45)
                    : Colors.white.withOpacity(.26),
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
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _fmt(msg.timestamp),
                    style: GoogleFonts.shareTechMono(color: _dim, fontSize: 9),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: 4),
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            gradient: sel
                ? LinearGradient(
                    colors: [_accent.withOpacity(.38), _green.withOpacity(.26)],
                  )
                : null,
            border: Border.all(
              color: sel ? Colors.white.withOpacity(.38) : Colors.transparent,
            ),
            borderRadius: BorderRadius.circular(999),
            boxShadow: sel
                ? [BoxShadow(color: _accent.withOpacity(.22), blurRadius: 14)]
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
              const SizedBox(height: 3),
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
          colors: [color.withOpacity(.55), color.withOpacity(.16)],
        ),
        border: Border.all(color: Colors.white.withOpacity(.38)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(.28),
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
      padding: const EdgeInsets.all(14),
      decoration: _glass(
        tint: _accent,
        radius: 20,
        borderColor: unread > 0
            ? _accent.withOpacity(.55)
            : Colors.white.withOpacity(.26),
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
      borderColor: badgeColor.withOpacity(.35),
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
                      color: badgeColor.withOpacity(.1),
                      border: Border.all(color: badgeColor.withOpacity(.3)),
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
                  const SizedBox(width: 6),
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
                  icon: const Icon(
                    Icons.chat_rounded,
                    color: _accent,
                    size: 18,
                  ),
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
      borderColor: _amber.withOpacity(.5),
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
      side: BorderSide(color: _amber.withOpacity(.3)),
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
          const SizedBox(height: 8),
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
                    side: BorderSide(color: _red.withOpacity(.4)),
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
                    side: BorderSide(color: _green.withOpacity(.4)),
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
          const SizedBox(height: 10),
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
                    backgroundColor: confirmColor.withOpacity(.15),
                    foregroundColor: confirmColor,
                    side: BorderSide(color: confirmColor.withOpacity(.4)),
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
  final Color color;
  const _SectionHeader(this.text, {this.color = _textDim});
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: GoogleFonts.oxanium(
      color: color,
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
      ? const SizedBox(
          width: 8,
          height: 8,
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: _dim),
          ),
        )
      : AnimatedBuilder(
          animation: _anim,
          builder: (_, __) => Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _green,
              boxShadow: [
                BoxShadow(
                  color: _green.withOpacity(_anim.value),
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
