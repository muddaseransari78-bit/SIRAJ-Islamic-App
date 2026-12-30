import 'dart:math' as math;
import 'package:flutter/material.dart' hide Icon, Icons;
import 'package:flutter/physics.dart';

/// Lite mode: fewer animations (for old / slow phones).
final ValueNotifier<bool> liteMode = ValueNotifier<bool>(false);

/// ---------------------------------------------------------------------------
/// SIRAJ motion kit. The 10 classic principles of animation, each one a small
/// reusable piece that the screens plug in:
///
///  1. Squash & Stretch      -> [SquashStretch]  (every tappable card / button)
///  2. Anticipation          -> [WindUp]         (big call-to-action buttons)
///  3. Staging               -> [StageFocus]     (the focused item is lit, the rest dim)
///  4. Pose to Pose          -> [poseToPose]     (key poses, used by the splash logo)
///  5. Follow Through        -> [PopIn], spring release in [SquashStretch], nav bubble
///  6. Slow In, Slow Out     -> [Mo.ease]        (easeInOutCubic everywhere)
///  7. Moving in Arcs        -> [ArcMove], nav bubble hop, splash logo sweep
///  8. Secondary Action      -> [SparkleRing], [Aura], label fade in nav
///  9. Snappy Timing         -> [Mo.snap] / [Mo.quick] (short, crisp durations)
/// 10. Exaggerated Feedback  -> [PulsePop]       (tasbeeh tap, save, selection)
/// ---------------------------------------------------------------------------
class Mo {
  static const snap = Duration(milliseconds: 160);
  static const quick = Duration(milliseconds: 240);
  static const medium = Duration(milliseconds: 420);
  static const slow = Duration(milliseconds: 700);
  static const Curve ease = Curves.easeInOutCubic; // slow in, slow out
  static const Curve out = Curves.easeOutCubic;
  static const Curve overshoot = Curves.easeOutBack; // follow through
  static const spring = SpringDescription(mass: 1, stiffness: 380, damping: 14);
}

/// 1. Squash & Stretch: the child squashes when pressed and, when released,
/// springs past its normal size (stretch) before it settles (follow through).
class SquashStretch extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double amount;
  const SquashStretch(
      {super.key, required this.child, this.onTap, this.amount = .12});
  @override
  State<SquashStretch> createState() => _SquashStretchState();
}

class _SquashStretchState extends State<SquashStretch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController.unbounded(vsync: this, value: 0);

  void _to(double target) {
    if (liteMode.value) {
      _c.value = target;
      return;
    }
    _c.animateWith(SpringSimulation(Mo.spring, _c.value, target, _c.velocity));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => _to(1),
      onTapUp: (_) => _to(0),
      onTapCancel: () => _to(0),
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, ch) {
          final v = _c.value;
          return Transform.scale(
            scaleX: 1 + widget.amount * .6 * v,
            scaleY: 1 - widget.amount * v,
            child: ch,
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// 2. Anticipation: before the button "launches" it dips back (wind-up),
/// then jumps forward and settles. The tap callback fires at the launch.
class WindUp extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double lift;
  const WindUp({super.key, required this.child, this.onTap, this.lift = 10});
  @override
  State<WindUp> createState() => _WindUpState();
}

class _WindUpState extends State<WindUp> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 520));
  late final Animation<double> _v = TweenSequence<double>([
    TweenSequenceItem(
        tween: Tween<double>(begin: 0, end: -1)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 22),
    TweenSequenceItem(
        tween: Tween<double>(begin: -1, end: 1.5)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 24),
    TweenSequenceItem(
        tween: Tween<double>(begin: 1.5, end: 0)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 54),
  ]).animate(_c);

  void _tap() {
    final cb = widget.onTap;
    if (cb == null) return;
    if (liteMode.value) {
      cb();
      return;
    }
    _c.forward(from: 0);
    Future.delayed(const Duration(milliseconds: 125), () {
      if (mounted) cb();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      child: AnimatedBuilder(
        animation: _v,
        builder: (_, ch) => Transform.translate(
          offset: Offset(0, -widget.lift * _v.value),
          child: Transform.scale(scale: 1 + .05 * _v.value, child: ch),
        ),
        child: widget.child,
      ),
    );
  }
}

/// 3. Staging: the item in focus is lit up and slightly raised, the others dim.
class StageFocus extends StatelessWidget {
  final Widget child;
  final bool focused;
  final bool anyFocus;
  const StageFocus(
      {super.key,
      required this.child,
      required this.focused,
      this.anyFocus = true});

  @override
  Widget build(BuildContext context) {
    final dim = anyFocus && !focused;
    return AnimatedOpacity(
      opacity: dim ? .62 : 1,
      duration: Mo.medium,
      curve: Mo.ease,
      child: AnimatedScale(
        scale: focused ? 1.015 : 1,
        duration: Mo.medium,
        curve: Mo.overshoot,
        child: child,
      ),
    );
  }
}

/// 4. Pose to pose: describe a few key poses, get one smooth animation through them.
class Pose {
  final double value;
  final double weight;
  final Curve curve;
  const Pose(this.value, this.weight, [this.curve = Curves.easeInOutCubic]);
}

Animation<double> poseToPose(Animation<double> c, List<Pose> poses) {
  final items = <TweenSequenceItem<double>>[];
  for (int i = 0; i < poses.length - 1; i++) {
    items.add(TweenSequenceItem<double>(
      tween: Tween<double>(begin: poses[i].value, end: poses[i + 1].value)
          .chain(CurveTween(curve: poses[i + 1].curve)),
      weight: poses[i + 1].weight,
    ));
  }
  return TweenSequence<double>(items).animate(c);
}

/// 5. Follow through: the child pops in past its size and settles, a little after its neighbours.
class PopIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final double from;
  const PopIn(
      {super.key,
      required this.child,
      this.delay = Duration.zero,
      this.from = .6});
  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 620));

  @override
  void initState() {
    super.initState();
    if (liteMode.value) {
      _c.value = 1;
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, ch) {
        final s = widget.from +
            (1 - widget.from) * Curves.easeOutBack.transform(_c.value);
        return Opacity(
          opacity: Curves.easeOut.transform((_c.value * 1.6).clamp(0.0, 1.0)),
          child: Transform.scale(scale: s, child: ch),
        );
      },
      child: widget.child,
    );
  }
}

/// 7. Arcs: moves the child from [from] to [to] along a curved path (not a straight line).
class ArcMove extends StatelessWidget {
  final Animation<double> t;
  final Offset from, to;
  final double height;
  final Widget child;
  const ArcMove(
      {super.key,
      required this.t,
      required this.from,
      required this.to,
      this.height = 60,
      required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: t,
      builder: (_, ch) {
        final v = Mo.ease.transform(t.value.clamp(0.0, 1.0));
        final dx = from.dx + (to.dx - from.dx) * v;
        final dy =
            from.dy + (to.dy - from.dy) * v - math.sin(math.pi * v) * height;
        return Transform.translate(offset: Offset(dx, dy), child: ch);
      },
      child: child,
    );
  }
}

/// 8. Secondary action: little stars twinkle and orbit around the main element.
class SparkleRing extends StatefulWidget {
  final double radius;
  final int count;
  final Color color;
  const SparkleRing(
      {super.key, required this.radius, this.count = 8, required this.color});
  @override
  State<SparkleRing> createState() => _SparkleRingState();
}

class _SparkleRingState extends State<SparkleRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (liteMode.value) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(
          size: Size(widget.radius * 2.6, widget.radius * 2.6),
          painter: _SparklePainter(
              _c.value, widget.radius, widget.count, widget.color),
        ),
      ),
    );
  }
}

class _SparklePainter extends CustomPainter {
  final double t, r;
  final int n;
  final Color color;
  _SparklePainter(this.t, this.r, this.n, this.color);

  void _star(Canvas c, Offset o, double s, Paint p) {
    final path = Path()
      ..moveTo(o.dx, o.dy - s)
      ..quadraticBezierTo(o.dx, o.dy, o.dx + s, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + s)
      ..quadraticBezierTo(o.dx, o.dy, o.dx - s, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - s)
      ..close();
    c.drawPath(path, p);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (int i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n + t * 2 * math.pi * .35;
      final wob = 1 + .12 * math.sin(t * 2 * math.pi * 2 + i * 1.7);
      final o = c + Offset(math.cos(a), math.sin(a)) * (r * wob);
      final tw = .5 + .5 * math.sin(t * 2 * math.pi * 3 + i * 2.1);
      final p = Paint()..color = color.withOpacity(.25 + .6 * tw);
      _star(canvas, o, 2.5 + 4.5 * tw, p);
    }
  }

  @override
  bool shouldRepaint(covariant _SparklePainter o) => o.t != t;
}

/// 8. Secondary action: a soft breathing glow behind the main element.
class Aura extends StatefulWidget {
  final Widget child;
  final Color color;
  final double blur;
  const Aura(
      {super.key, required this.child, required this.color, this.blur = 40});
  @override
  State<Aura> createState() => _AuraState();
}

class _AuraState extends State<Aura> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, ch) {
        final g = liteMode.value ? .5 : Mo.ease.transform(_c.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                  color: widget.color.withOpacity(.20 + .30 * g),
                  blurRadius: widget.blur * (.7 + .5 * g),
                  spreadRadius: 2 + 8 * g)
            ],
          ),
          child: ch,
        );
      },
      child: widget.child,
    );
  }
}

/// 10. Exaggerated feedback: every time [trigger] changes the child pops far past
/// its size and a ring flies out, so a tap is impossible to miss.
class PulsePop extends StatefulWidget {
  final Widget child;
  final int trigger;
  final Color color;
  final double ringSize;
  const PulsePop(
      {super.key,
      required this.child,
      required this.trigger,
      required this.color,
      this.ringSize = 220});
  @override
  State<PulsePop> createState() => _PulsePopState();
}

class _PulsePopState extends State<PulsePop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 520));
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
        tween: Tween<double>(begin: 1, end: 1.22)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 30),
    TweenSequenceItem(
        tween: Tween<double>(begin: 1.22, end: .95)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30),
    TweenSequenceItem(
        tween: Tween<double>(begin: .95, end: 1)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40),
  ]).animate(_c);

  @override
  void didUpdateWidget(covariant PulsePop old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger && !liteMode.value) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, ch) {
        final t = _c.value;
        return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              if (_c.isAnimating)
                IgnorePointer(
                  child: Container(
                    width: widget.ringSize *
                        (.6 + .6 * Curves.easeOut.transform(t)),
                    height: widget.ringSize *
                        (.6 + .6 * Curves.easeOut.transform(t)),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: widget.color.withOpacity((1 - t) * .8),
                          width: 3 * (1 - t) + .5),
                    ),
                  ),
                ),
              Transform.scale(scale: _scale.value, child: ch),
            ]);
      },
      child: widget.child,
    );
  }
}

/// Scroll reveal: a section waits off-screen and flies in (with a little
/// overshoot) the first time it scrolls into view.
enum RevealFrom { bottom, left, right, zoom }

class Reveal extends StatefulWidget {
  final Widget child;
  final RevealFrom from;
  final Duration delay;
  const Reveal(
      {super.key,
      required this.child,
      this.from = RevealFrom.bottom,
      this.delay = Duration.zero});
  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700));
  ScrollPosition? _pos;
  bool _shown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = Scrollable.maybeOf(context)?.position;
    if (p != _pos) {
      _pos?.removeListener(_check);
      _pos = p;
      _pos?.addListener(_check);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (_shown || !mounted) return;
    if (liteMode.value) {
      _shown = true;
      _c.value = 1;
      return;
    }
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.attached || !ro.hasSize) return;
    final top = ro.localToGlobal(Offset.zero).dy;
    final h = MediaQuery.of(context).size.height;
    if (top < h * .93) {
      _shown = true;
      Future.delayed(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _pos?.removeListener(_check);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, ch) {
        final t = _c.value;
        final move = Curves.easeOutBack.transform(t);
        final fade = Curves.easeOut.transform((t * 1.4).clamp(0.0, 1.0));
        double dx = 0, dy = 0, sc = 1;
        switch (widget.from) {
          case RevealFrom.bottom:
            dy = 46 * (1 - move);
            break;
          case RevealFrom.left:
            dx = -56 * (1 - move);
            break;
          case RevealFrom.right:
            dx = 56 * (1 - move);
            break;
          case RevealFrom.zoom:
            sc = .86 + .14 * move;
            break;
        }
        return Opacity(
          opacity: fade,
          child: Transform.translate(
              offset: Offset(dx, dy),
              child: Transform.scale(scale: sc, child: ch)),
        );
      },
      child: widget.child,
    );
  }
}
