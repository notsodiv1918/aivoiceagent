import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const String _serverAddressPrefKey = 'server_address';
const String _defaultServerAddress = 'http://192.168.1.100:8000';

// ---------------------------------------------------------------------
// Palette -- matches the reference design's CSS custom properties.
// ---------------------------------------------------------------------
const Color peach = Color(0xFFFBE3D0);
const Color lav = Color(0xFFE7DDF8);
const Color sky = Color(0xFFD8EBF9);
const Color mint = Color(0xFFDCF3E7);
const Color inkColor = Color(0xFF211D30);
const Color inkSoftColor = Color(0xFF5A5470);
const Color paperColor = Color(0xFFFBF8F4);
const Color chipColor = Color(0xFF231F32);
const Color marigold = Color(0xFFEFA023);
const Color marigoldDark = Color(0xFFB9720C);
const Color cBlue = Color(0xFF3B82F6);
const Color cTeal = Color(0xFF2DD3C4);
const Color cGold = Color(0xFFF5B93D);
const Color cCoral = Color(0xFFF26B4E);
const Color cYellow = Color(0xFFFBD34D);
const Color errorColor = Color(0xFFB23B32);

TextStyle _fraunces({
  required double size,
  FontWeight weight = FontWeight.w500,
  Color color = inkColor,
  double? letterSpacing,
  FontStyle? style,
}) {
  return GoogleFonts.fraunces(
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
    fontStyle: style,
  );
}

TextStyle _jakarta({
  required double size,
  FontWeight weight = FontWeight.w400,
  Color color = inkColor,
  double? height,
}) {
  return GoogleFonts.plusJakartaSans(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );
}

Future<void> _requestAndroidBluetoothPermissions() async {
  try {
    await Permission.bluetooth.request();
    await Permission.bluetoothConnect.request();
  } catch (_) {
    // Harmless no-op on iOS / where these permissions don't apply.
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _requestAndroidBluetoothPermissions();
  runApp(const GuruSaathiApp());
}

class GuruSaathiApp extends StatelessWidget {
  const GuruSaathiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GuruSaathi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: paperColor,
        colorScheme: ColorScheme.fromSeed(seedColor: cBlue, surface: paperColor),
        useMaterial3: true,
      ),
      home: const OnboardingScreen(),
    );
  }
}

// ---------------------------------------------------------------------
// Owl mascot -- transcribed directly from the reference SVG's path
// data (viewBox 0 0 200 212), using canvas.scale to fit any size.
// ---------------------------------------------------------------------
class OwlPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 200, size.height / 212);

    // Ground shadow
    _paintEllipse(canvas, 100, 205, 46, 7, const Color(0xFF3C2850).withValues(alpha: 0.14));

    // Ear tufts
    _paintTriangle(canvas, [const Offset(70, 58), const Offset(58, 28), const Offset(88, 50)], marigold);
    _paintTriangle(canvas, [const Offset(130, 58), const Offset(142, 28), const Offset(112, 50)], marigold);

    // Wings
    final leftWing = Path()
      ..moveTo(46, 112)
      ..cubicTo(34, 130, 37, 152, 55, 160)
      ..cubicTo(57, 138, 50, 124, 62, 112)
      ..close();
    canvas.drawPath(leftWing, Paint()..color = const Color(0xFFD98A18));

    final rightWing = Path()
      ..moveTo(154, 112)
      ..cubicTo(166, 130, 163, 152, 145, 160)
      ..cubicTo(143, 138, 150, 124, 138, 112)
      ..close();
    canvas.drawPath(rightWing, Paint()..color = const Color(0xFFD98A18));

    // Body + belly
    _paintEllipse(canvas, 100, 118, 58, 72, marigold);
    _paintEllipse(canvas, 100, 136, 40, 50, const Color(0xFFFBF3E4));

    // Eye whites
    canvas.drawCircle(const Offset(77, 96), 26, Paint()..color = const Color(0xFFFBF3E4));
    canvas.drawCircle(const Offset(123, 96), 26, Paint()..color = const Color(0xFFFBF3E4));

    // Pupils + highlights
    canvas.drawCircle(const Offset(79, 99), 11, Paint()..color = inkColor);
    canvas.drawCircle(const Offset(121, 99), 11, Paint()..color = inkColor);
    canvas.drawCircle(const Offset(83, 95), 3.4, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(125, 95), 3.4, Paint()..color = Colors.white);

    // Beak
    _paintTriangle(canvas, [const Offset(100, 108), const Offset(91, 121), const Offset(109, 121)], cCoral);

    // Feet
    _paintEllipse(canvas, 86, 190, 10, 6, cCoral);
    _paintEllipse(canvas, 114, 190, 10, 6, cCoral);

    canvas.restore();
  }

  void _paintEllipse(Canvas canvas, double cx, double cy, double rx, double ry, Color color) {
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
      Paint()..color = color,
    );
  }

  void _paintTriangle(Canvas canvas, List<Offset> points, Color color) {
    final path = Path()..moveTo(points[0].dx, points[0].dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The owl with a gentle sway animation, matching the reference's
/// `sway` keyframe (slight rotation + vertical bob).
class SwayingOwl extends StatefulWidget {
  final double size;
  const SwayingOwl({super.key, this.size = 184});

  @override
  State<SwayingOwl> createState() => _SwayingOwlState();
}

class _SwayingOwlState extends State<SwayingOwl> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 6))
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value * 2 * math.pi;
        final angle = math.sin(t) * (1.6 * math.pi / 180);
        final dy = -math.sin(t).abs() * 9;
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.rotate(angle: angle, child: child),
        );
      },
      child: SizedBox(
        width: widget.size,
        height: widget.size * (212 / 200),
        child: CustomPaint(painter: OwlPainter()),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Glow blob behind the orb/owl -- soft blurred radial glow that
// breathes gently.
// ---------------------------------------------------------------------
class GlowBlob extends StatefulWidget {
  final bool thinking;
  const GlowBlob({super.key, this.thinking = false});

  @override
  State<GlowBlob> createState() => _GlowBlobState();
}

class _GlowBlobState extends State<GlowBlob> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.thinking ? 1600 : 5000),
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant GlowBlob oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.thinking != widget.thinking) {
      _controller.duration = Duration(milliseconds: widget.thinking ? 1600 : 5000);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.thinking
        ? [cBlue.withValues(alpha: 0.55), cTeal.withValues(alpha: 0.35)]
        : [cGold.withValues(alpha: 0.55), cCoral.withValues(alpha: 0.35)];

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale = 1.0 + (_controller.value * 0.12);
        return Transform.scale(
          scale: scale,
          child: Opacity(opacity: 0.55 + (_controller.value * 0.25), child: child),
        );
      },
      child: Container(
        width: 290,
        height: 290,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [...colors, Colors.transparent]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Floating chip -- small pill badge that bobs gently, matching the
// reference's `bob` keyframe.
// ---------------------------------------------------------------------
class FloatingChip extends StatefulWidget {
  final String icon;
  final String label;
  final Duration delay;

  const FloatingChip({
    super.key,
    required this.icon,
    required this.label,
    this.delay = Duration.zero,
  });

  @override
  State<FloatingChip> createState() => _FloatingChipState();
}

class _FloatingChipState extends State<FloatingChip> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 6));
    Future.delayed(widget.delay, () {
      if (mounted) _controller.repeat();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final dy = -math.sin(_controller.value * 2 * math.pi).abs() * 9;
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
        decoration: BoxDecoration(
          color: chipColor,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 20, offset: const Offset(0, 10)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.icon, style: const TextStyle(fontSize: 15)),
            const SizedBox(width: 8),
            Text(widget.label, style: _jakarta(size: 13, weight: FontWeight.w500, color: const Color(0xFFF4EFF7))),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Liquid orb -- a dark sphere with rotating colored "liquid" stripes,
// a vignette rim for a 3D glass look, and expanding ripple rings while
// listening. Matches the reference's `.orb` + `.liquid` + `.ripple`.
// ---------------------------------------------------------------------
enum OrbMode { idle, listening, thinking }

class LiquidOrb extends StatefulWidget {
  final OrbMode mode;
  final VoidCallback? onTap;

  const LiquidOrb({super.key, required this.mode, required this.onTap});

  @override
  State<LiquidOrb> createState() => _LiquidOrbState();
}

class _LiquidOrbState extends State<LiquidOrb> with TickerProviderStateMixin {
  late final AnimationController _spin;
  late final AnimationController _ripple1;
  late final AnimationController _ripple2;

  static const double _orbSize = 186;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();
    _ripple1 = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
    _ripple2 = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
    _updateRipple();
  }

  @override
  void didUpdateWidget(covariant LiquidOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode) {
      _spin.duration = Duration(milliseconds: widget.mode == OrbMode.thinking ? 2600 : 14000);
      _updateRipple();
    }
  }

  void _updateRipple() {
    if (widget.mode == OrbMode.listening) {
      _ripple1.repeat();
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted && widget.mode == OrbMode.listening) _ripple2.repeat();
      });
    } else {
      _ripple1.stop();
      _ripple2.stop();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    _ripple1.dispose();
    _ripple2.dispose();
    super.dispose();
  }

  static const List<Color> _stripeColors = [cBlue, cCoral, cGold, cTeal, cYellow];
  static const List<double> _stripePositions = [0.20, 0.36, 0.52, 0.66, 0.80];

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: SizedBox(
        width: _orbSize + 100,
        height: _orbSize + 100,
        child: Stack(
          alignment: Alignment.center,
          children: [
            GlowBlob(thinking: widget.mode == OrbMode.thinking),
            _ripple(_ripple1),
            _ripple(_ripple2),
            ClipOval(
              child: Container(
                width: _orbSize,
                height: _orbSize,
                color: const Color(0xFF161022),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _spin,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _spin.value * 2 * math.pi,
                          child: child,
                        );
                      },
                      child: SizedBox(
                        width: _orbSize,
                        height: _orbSize,
                        child: Stack(
                          children: List.generate(_stripeColors.length, (i) {
                            return Positioned(
                              top: _orbSize * _stripePositions[i] - 17,
                              left: -_orbSize * 0.3,
                              child: Transform.rotate(
                                angle: -12 * math.pi / 180,
                                child: Container(
                                  width: _orbSize * 1.6,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: _stripeColors[i].withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(40),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                    // Rim vignette for a 3D glass-sphere look
                    Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          center: Alignment(0, -0.16),
                          radius: 0.75,
                          colors: [Colors.transparent, Color(0xBF0F0819)],
                          stops: [0.52, 1.0],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ripple(AnimationController controller) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        if (!controller.isAnimating) return const SizedBox.shrink();
        final scale = 1.0 + (controller.value * 0.55);
        final opacity = (1 - controller.value) * 0.7;
        return Transform.scale(
          scale: scale,
          child: Opacity(
            opacity: opacity,
            child: Container(
              width: _orbSize,
              height: _orbSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: marigold.withValues(alpha: 0.5), width: 2),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------
// Ambient background -- soft pastel radial blobs, matching the
// reference's `.ambient` layer.
// ---------------------------------------------------------------------
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.9),
          radius: 1.1,
          colors: [peach, Colors.transparent],
          stops: [0.0, 0.6],
        ),
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.75, -0.2),
            radius: 0.9,
            colors: [lav, Colors.transparent],
            stops: [0.0, 0.6],
          ),
        ),
        child: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.85, 0.05),
              radius: 0.9,
              colors: [sky, Colors.transparent],
              stops: [0.0, 0.6],
            ),
          ),
          child: Container(color: paperColor),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Onboarding screen
// ---------------------------------------------------------------------
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AmbientBackground()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 8, 26, 26),
              child: Column(
                children: [
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Positioned(top: 6, left: 0, child: FloatingChip(icon: '📄', label: 'Class 8 Science paper')),
                        const Positioned(top: 40, right: 0, child: FloatingChip(icon: '✍️', label: '40-mark unit test', delay: Duration(milliseconds: 600))),
                        const Positioned(bottom: 60, left: 8, child: FloatingChip(icon: '⚡', label: 'MCQ worksheet, Ch. 3', delay: Duration(milliseconds: 1400))),
                        const Positioned(bottom: 10, right: 0, child: FloatingChip(icon: '📎', label: 'Reuse last year\'s paper', delay: Duration(milliseconds: 2100))),
                        Stack(
                          alignment: Alignment.center,
                          children: const [
                            GlowBlob(),
                            SwayingOwl(),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Text('Your AI teaching\ncompanion', textAlign: TextAlign.center, style: _fraunces(size: 33, letterSpacing: -0.5)),
                      const SizedBox(height: 14),
                      Text('Talk · Type · Tap', style: _fraunces(size: 16, style: FontStyle.italic, color: inkSoftColor, letterSpacing: 0.5)),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: 290,
                        child: Text(
                          'Make question papers, worksheets and more -- just by talking, in your own language.',
                          textAlign: TextAlign.center,
                          style: _jakarta(size: 14.5, color: inkSoftColor, height: 1.55),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 56,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(builder: (context) => const HomeScreen()),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: marigold,
                            foregroundColor: const Color(0xFF3A2405),
                            shape: const CircleBorder(),
                            elevation: 8,
                            padding: EdgeInsets.zero,
                          ),
                          child: const Icon(Icons.arrow_forward, size: 22),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Home / listening screen -- the real functional screen.
// ---------------------------------------------------------------------
enum CallState { idle, connecting, connected, error }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _serverBase = _defaultServerAddress;
  bool _prefsLoaded = false;

  lk.Room? _room;
  lk.EventsListener<lk.RoomEvent>? _listener;

  CallState _state = CallState.idle;
  String _statusHint = 'Tap to talk';
  String? _lastError;
  bool _permissionDenied = false;

  @override
  void initState() {
    super.initState();
    _loadServerAddress();
  }

  Future<void> _loadServerAddress() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _serverBase = prefs.getString(_serverAddressPrefKey) ?? _defaultServerAddress;
      _prefsLoaded = true;
    });
  }

  @override
  void dispose() {
    _listener?.dispose();
    _room?.dispose();
    super.dispose();
  }

  Future<void> _openSettings() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (context) => SettingsScreen(currentAddress: _serverBase)),
    );
    if (result != null && result.isNotEmpty) {
      setState(() => _serverBase = result);
    }
  }

  Future<void> _connect() async {
    setState(() {
      _state = CallState.connecting;
      _statusHint = 'Connecting...';
      _lastError = null;
      _permissionDenied = false;
    });

    Map<String, dynamic> data;
    try {
      final res = await http.get(Uri.parse('$_serverBase/token')).timeout(const Duration(seconds: 10));
      data = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (err) {
      setState(() {
        _state = CallState.error;
        _lastError = 'Could not reach the server. Check the address in Settings.';
      });
      return;
    }

    final room = lk.Room(roomOptions: const lk.RoomOptions(adaptiveStream: true));
    final listener = room.createListener();

    listener
      ..on<lk.RoomDisconnectedEvent>((event) {
        if (!mounted) return;
        setState(() {
          _state = CallState.idle;
          _statusHint = 'Tap to talk';
        });
      })
      ..on<lk.TrackSubscribedEvent>((event) {
        // Remote audio plays automatically through the device's audio
        // session once subscribed -- no explicit renderer needed.
      });

    try {
      await room.connect(data['url'] as String, data['token'] as String);
    } catch (err) {
      setState(() {
        _state = CallState.error;
        _lastError = 'Could not connect to the call. Check your internet connection.';
      });
      return;
    }

    try {
      await room.localParticipant?.setMicrophoneEnabled(true);
    } catch (err) {
      await room.disconnect();
      setState(() {
        _state = CallState.error;
        _permissionDenied = true;
        _lastError = 'Microphone access is needed to talk to Ananya.';
      });
      return;
    }

    setState(() {
      _room = room;
      _listener = listener;
      _state = CallState.connected;
      _statusHint = 'Listening...';
    });
  }

  Future<void> _disconnect() async {
    await _room?.disconnect();
    _listener?.dispose();
    setState(() {
      _room = null;
      _listener = null;
      _state = CallState.idle;
      _statusHint = 'Tap to talk';
    });
  }

  Future<void> _checkForPaper() async {
    setState(() => _statusHint = 'Checking for your paper...');

    final url = Uri.parse('$_serverBase/paper?t=${DateTime.now().millisecondsSinceEpoch}');

    try {
      final res = await http.head(url).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        setState(() {
          _statusHint = _state == CallState.connected ? 'Listening...' : 'Tap to talk';
        });
        if (mounted) _showPaperReadySheet(url);
      } else {
        setState(() {
          _statusHint = 'No paper generated yet -- finish the conversation with Ananya first.';
        });
      }
    } catch (err) {
      setState(() => _statusHint = 'Could not reach the server. Check Settings.');
    }
  }

  void _showPaperReadySheet(Uri paperUrl) {
    showModalBottomSheet(
      context: context,
      backgroundColor: paperColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(color: inkColor.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(3)),
                ),
              ),
              Text('Your paper is ready', style: _fraunces(size: 21)),
              const SizedBox(height: 6),
              Text(
                'Open it now, or come back to this screen anytime and tap "My paper" to fetch it again.',
                style: _jakarta(size: 13, color: inkSoftColor, height: 1.5),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                decoration: BoxDecoration(color: mint, borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: [
                    const Text('✅', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Paper ready to download.',
                        style: _jakarta(size: 13, weight: FontWeight.w600, color: const Color(0xFF1A5C3F)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    await launchUrl(paperUrl, mode: LaunchMode.externalApplication);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: marigold,
                    foregroundColor: const Color(0xFF3A2405),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  child: Text('Open PDF', style: _jakarta(size: 14, weight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  OrbMode get _orbMode {
    switch (_state) {
      case CallState.connecting:
        return OrbMode.thinking;
      case CallState.connected:
        return OrbMode.listening;
      case CallState.idle:
      case CallState.error:
        return OrbMode.idle;
    }
  }

  @override
  Widget build(BuildContext context) {
    final connected = _state == CallState.connected;

    if (!_prefsLoaded) {
      return const Scaffold(backgroundColor: paperColor, body: Center(child: CircularProgressIndicator(color: cBlue)));
    }

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AmbientBackground()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 8, 26, 16),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('GURUSAATHI', style: _jakarta(size: 12, weight: FontWeight.w700, color: inkSoftColor).copyWith(letterSpacing: 1)),
                            const SizedBox(height: 2),
                            Text('Namaste 👋', style: _fraunces(size: 26)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.settings_outlined, color: inkSoftColor),
                        onPressed: _state == CallState.idle ? _openSettings : null,
                        tooltip: 'Settings',
                      ),
                    ],
                  ),
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (!connected) ...const [
                          Positioned(top: 30, left: -4, child: FloatingChip(icon: '📄', label: 'Question paper')),
                          Positioned(top: 20, right: -2, child: FloatingChip(icon: '📝', label: 'Worksheet', delay: Duration(milliseconds: 600))),
                          Positioned(bottom: 40, left: 14, child: FloatingChip(icon: '🔁', label: 'Revise a paper', delay: Duration(milliseconds: 1400))),
                        ],
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            LiquidOrb(
                              mode: _orbMode,
                              onTap: _state == CallState.connecting
                                  ? null
                                  : (connected ? _disconnect : _connect),
                            ),
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.66),
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [BoxShadow(color: inkColor.withValues(alpha: 0.15), blurRadius: 20, offset: const Offset(0, 8))],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _state == CallState.connecting ? cTeal : cCoral,
                                    ),
                                  ),
                                  const SizedBox(width: 9),
                                  Text(
                                    _lastError ?? _statusHint,
                                    style: _jakarta(size: 13.5, weight: FontWeight.w600, color: _lastError != null ? errorColor : inkColor),
                                  ),
                                ],
                              ),
                            ),
                            if (_permissionDenied) ...[
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: openAppSettings,
                                child: Text('Open app settings to allow the microphone', style: _jakarta(size: 12, color: cBlue)),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!connected) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        _quickChip('My paper', _checkForPaper),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: chipColor,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 30, offset: const Offset(0, 16))],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _iconBtn(Icons.settings_outlined, _state == CallState.idle ? _openSettings : null),
                        GestureDetector(
                          onTap: _state == CallState.connecting
                              ? null
                              : (connected ? _disconnect : _connect),
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: const BoxDecoration(color: marigold, shape: BoxShape.circle),
                            child: Icon(
                              connected ? Icons.call_end : Icons.mic,
                              color: const Color(0xFF3A2405),
                              size: 22,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(shape: BoxShape.circle, color: cTeal),
                            ),
                            const SizedBox(width: 7),
                            Text(connected ? 'Listening' : 'Tap to talk', style: _jakarta(size: 12, weight: FontWeight.w600, color: const Color(0xFFC9C2DA))),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickChip(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: inkColor.withValues(alpha: 0.12)),
        ),
        child: Text(label, style: _jakarta(size: 12.5, weight: FontWeight.w600, color: inkColor)),
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), shape: BoxShape.circle),
        child: Icon(icon, color: const Color(0xFFEDE7F5), size: 18),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Settings screen -- server address, persisted via SharedPreferences.
// ---------------------------------------------------------------------
class SettingsScreen extends StatefulWidget {
  final String currentAddress;

  const SettingsScreen({super.key, required this.currentAddress});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentAddress);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final value = _controller.text.trim();
    if (value.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_serverAddressPrefKey, value);

    if (mounted) Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: paperColor,
      appBar: AppBar(
        backgroundColor: paperColor,
        elevation: 0,
        title: Text('Settings', style: _fraunces(size: 20)),
        iconTheme: const IconThemeData(color: inkColor),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Server address', style: _jakarta(size: 14, weight: FontWeight.w600, color: inkColor)),
            const SizedBox(height: 6),
            Text(
              'Your PC\'s address running the backend. Change this if you switch networks or set up a public tunnel (e.g. ngrok).',
              style: _jakarta(size: 12, color: inkSoftColor, height: 1.4),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              style: _jakarta(size: 14),
              decoration: InputDecoration(
                hintText: 'http://192.168.1.42:8000',
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: cBlue,
                  foregroundColor: paperColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text('Save', style: _jakarta(size: 14, weight: FontWeight.w600, color: paperColor)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}