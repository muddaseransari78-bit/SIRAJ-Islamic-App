import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/i18n.dart';
import '../core/ui.dart';

/// The animated circle of the AI assistant: a turning colour ring, a soft glow and a pulsing sparkle.
class AiOrb extends StatefulWidget {
  final double size;
  const AiOrb({super.key, this.size = 58});
  @override
  State<AiOrb> createState() => _AiOrbState();
}

class _AiOrbState extends State<AiOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 4));

  @override
  void initState() {
    super.initState();
    if (!liteMode.value) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    final s = widget.size;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final v = _c.value;
        final glow = (math.sin(v * math.pi * 2) + 1) / 2;
        return Container(
          width: s,
          height: s,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                  color: t.accent.withOpacity(.30 + .30 * glow),
                  blurRadius: s * .45,
                  spreadRadius: s * .02)
            ],
          ),
          child: Stack(alignment: Alignment.center, children: [
            Transform.rotate(
              angle: v * math.pi * 2,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: SweepGradient(colors: [
                    t.accentBright,
                    const Color(0xFF7C5CFF),
                    const Color(0xFF22D3EE),
                    t.accent,
                    t.accentBright
                  ]),
                ),
              ),
            ),
            Container(
              width: s * .82,
              height: s * .82,
              decoration:
                  BoxDecoration(shape: BoxShape.circle, color: t.surface),
              alignment: Alignment.center,
              child: Transform.scale(
                scale: 1 + .10 * glow,
                child: Icon(Icons.n_sparkles_solid,
                    size: s * .42, color: t.accentBright),
              ),
            ),
          ]),
        );
      },
    );
  }
}

/// Floating AI button (like the Meta AI circle in WhatsApp). Shows a small label for a few seconds.
class AiFab extends StatefulWidget {
  final VoidCallback onTap;
  const AiFab({super.key, required this.onTap});
  @override
  State<AiFab> createState() => _AiFabState();
}

class _AiFabState extends State<AiFab> {
  bool _label = false;
  Timer? _a, _b;

  @override
  void initState() {
    super.initState();
    _a = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _label = true);
    });
    _b = Timer(const Duration(seconds: 7), () {
      if (mounted) setState(() => _label = false);
    });
  }

  @override
  void dispose() {
    _a?.cancel();
    _b?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      AnimatedSize(
        duration: Mo.medium,
        curve: Mo.ease,
        child: _label
            ? Container(
                margin: const EdgeInsetsDirectional.only(end: 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: t.surface.withOpacity(.96),
                  border: Border.all(color: t.accent.withOpacity(.5)),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4))
                  ],
                ),
                child: Text(tr('Ask SIRAJ AI'),
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: t.text)),
              )
            : const SizedBox.shrink(),
      ),
      Semantics(
        button: true,
        label: tr('Ask SIRAJ AI'),
        child: SquashStretch(
            amount: .10, onTap: widget.onTap, child: const AiOrb(size: 60)),
      ),
    ]);
  }
}
