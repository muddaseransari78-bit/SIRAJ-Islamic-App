import 'dart:math' as math;
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/boot.dart';
import '../core/i18n.dart';
import '../core/prefs.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import 'home_shell.dart';
import 'onboarding.dart';

/// Opening animation. It uses all the principles on purpose:
/// anticipation (the logo dips before it flies), arcs (it sweeps in on a curve),
/// squash & stretch (long in flight, flat on landing), pose to pose (key poses),
/// follow through (overshoot, then settle), secondary action (sparkles, glow, letters),
/// slow in / slow out (easing), staging (everything else waits for the logo).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _m = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600));
  late final AnimationController _idle =
      AnimationController(vsync: this, duration: const Duration(seconds: 5))
        ..repeat();

  late final Animation<double> _flyT =
      CurvedAnimation(parent: _m, curve: const Interval(.10, .50));
  late final Animation<double> _scale = poseToPose(
    CurvedAnimation(parent: _m, curve: const Interval(0, .62)),
    const [
      Pose(.22, 0),
      Pose(.80, 18, Curves.easeInOutCubic), // anticipation: a small dip first
      Pose(.18, 22, Curves.easeInOutCubic),
      Pose(1.14, 30, Curves.easeOutCubic),
      Pose(.97, 12, Curves.easeInOut),
      Pose(1.0, 18, Curves.easeOut),
    ],
  );
  late final Animation<double> _squash = poseToPose(
    CurvedAnimation(parent: _m, curve: const Interval(0, .62)),
    const [
      Pose(0, 0),
      Pose(.05, 18),
      Pose(-.10, 22),
      Pose(.16, 30),
      Pose(-.05, 12),
      Pose(0, 18),
    ],
  );

  bool _gone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted)
        precacheImage(
            ResizeImage(AssetImage(themeById(themeId.value).bgPath),
                height: 1400),
            context);
    });
    _m.forward();
    _m.addStatusListener((s) {
      if (s == AnimationStatus.completed)
        Future.delayed(const Duration(milliseconds: 150), _next);
    });
  }

  Future<void> _next() async {
    if (!mounted || _gone) return;
    _gone = true;
    // normally already finished while the animation played
    final err = await Boot.run();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) => err != null
          ? ErrorScreen(error: err.toString())
          : (Prefs.onboarded ? const HomeShell() : const OnboardingScreen()),
      transitionsBuilder: (_, a, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeInOut),
          child: child),
    ));
  }

  @override
  void dispose() {
    _m.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    final size = MediaQuery.of(context).size;
    return Scaffold(
      body: SiteBackground(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _next,
          child: Stack(children: [
            Center(
              child: AnimatedBuilder(
                animation: Listenable.merge([_m, _idle]),
                builder: (_, __) {
                  final fly = _flyT.value;
                  final swing = math.sin(_idle.value * 2 * math.pi);
                  final spin = (1 - Curves.easeOutCubic.transform(fly)) * -1.45;
                  final done = Curves.easeOut
                      .transform(((_m.value - .5) / .2).clamp(0.0, 1.0));
                  final ry = spin + .20 * swing * done;
                  final rx =
                      .07 * math.sin(_idle.value * 2 * math.pi + 1) * done;
                  final sc = _scale.value;
                  final sq = _squash.value;
                  final letters = langId.value == 'en'
                      ? 'SIRAJ'.split('')
                      : <String>[tr('SIRAJ')];
                  return Column(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(
                      width: 260,
                      height: 260,
                      child: Stack(alignment: Alignment.center, children: [
                        Opacity(
                            opacity: done,
                            child: SparkleRing(
                                radius: 112, count: 10, color: t.accentBright)),
                        ArcMove(
                          t: _flyT,
                          from: Offset(-size.width * .45, size.height * .30),
                          to: Offset.zero,
                          height: 150,
                          child: Opacity(
                            opacity: Curves.easeOut
                                .transform((_m.value / .12).clamp(0.0, 1.0)),
                            child: Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, .0012)
                                ..rotateY(ry)
                                ..rotateX(rx)
                                ..scale(sc * (1 + sq), sc * (1 - sq), 1.0),
                              child: Aura(
                                color: t.accent,
                                blur: 46,
                                child: ClipRRect(
                                    borderRadius: BorderRadius.circular(40),
                                    child:
                                        const AppLogo(size: 176, small: false)),
                              ),
                            ),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 22),
                    // letters pop in one after another (follow through, secondary action)
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      for (int i = 0; i < letters.length; i++)
                        Builder(builder: (_) {
                          final a = ((_m.value - (.50 + i * .045)) / .16)
                              .clamp(0.0, 1.0);
                          final pop = Curves.easeOutBack.transform(a);
                          return Opacity(
                            opacity: Curves.easeOut.transform(a),
                            child: Transform.translate(
                              offset: Offset(0, 22 * (1 - pop)),
                              child: Transform.scale(
                                scale: .5 + .5 * pop,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 3),
                                  child: Text(letters[i],
                                      style: TextStyle(
                                          fontFamily: 'serif',
                                          fontSize: 46,
                                          fontWeight: FontWeight.w600,
                                          color: t.accentBright,
                                          shadows: [
                                            Shadow(
                                                color: t.accent.withOpacity(.6),
                                                blurRadius: 18),
                                          ])),
                                ),
                              ),
                            ),
                          );
                        }),
                    ]),
                    const SizedBox(height: 8),
                    Opacity(
                      opacity: Curves.easeOut
                          .transform(((_m.value - .74) / .16).clamp(0.0, 1.0)),
                      child: Transform.translate(
                        offset: Offset(
                            0,
                            12 *
                                (1 - ((_m.value - .74) / .16).clamp(0.0, 1.0))),
                        child: Text(tr('brand.tagline'),
                            textAlign: TextAlign.center,
                            style:
                                TextStyle(color: t.muted, letterSpacing: .4)),
                      ),
                    ),
                  ]);
                },
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 64,
              child: Center(
                child: AnimatedBuilder(
                  animation: _m,
                  builder: (_, __) {
                    final p = Curves.easeInOutCubic
                        .transform(((_m.value - .30) / .70).clamp(0.0, 1.0));
                    return Container(
                      width: 150,
                      height: 4,
                      decoration: BoxDecoration(
                          color: t.accent.withOpacity(.18),
                          borderRadius: BorderRadius.circular(4)),
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: p,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            gradient: LinearGradient(
                                colors: [t.accent, t.accentBright]),
                            boxShadow: [
                              BoxShadow(
                                  color: t.accent.withOpacity(.7),
                                  blurRadius: 10)
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class ErrorScreen extends StatelessWidget {
  final String error;
  const ErrorScreen({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SiteBackground(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Glass(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const IconTile(Icons.cloud_off_rounded, size: 72),
                  const SizedBox(height: 16),
                  Text(tr('Firebase is not connected'),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Text(
                    '${tr('Run this command inside the project folder:')}\n\nflutterfire configure\n\n${tr('Then run the app again.')}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(error,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
