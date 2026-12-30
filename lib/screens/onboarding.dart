import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/i18n.dart';
import '../core/prefs.dart';
import '../core/ui.dart';
import 'home_shell.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _i = 0;

  static const _pages = <List<Object>>[
    [
      Icons.menu_book_rounded,
      'Read and listen to the Quran',
      'Mushaf style text, tajweed colours, translations and four reciters in one place.'
    ],
    [
      Icons.access_time_filled_rounded,
      'Never miss a prayer',
      'Prayer times for your city, a live countdown and reminders.'
    ],
    [
      Icons.insights_rounded,
      'Grow every day',
      'Tasbeeh, goals, fasting and Quran progress with streaks and a heatmap.'
    ],
  ];

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await Prefs.setOnboarded();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 600),
      pageBuilder: (_, __, ___) => const HomeShell(),
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final last = _i == _pages.length - 1;
    final t = context.th;
    return Scaffold(
      body: SiteBackground(
        child: SafeArea(
          child: Column(children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(onPressed: _finish, child: Text(tr('Skip'))),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _i = i),
                itemBuilder: (_, i) => StageFocus(
                  focused: i == _i,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 26),
                    child: Glass(
                      radius: 34,
                      padding: const EdgeInsets.fromLTRB(24, 34, 24, 30),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            PopIn(
                              key: ValueKey('p$i${i == _i}'),
                              child: Aura(
                                color: t.accent,
                                child: Container(
                                  width: 140,
                                  height: 140,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: t.accent.withOpacity(.16),
                                      border: Border.all(
                                          color: t.accent.withOpacity(.5))),
                                  child: Icon(_pages[i][0] as IconData,
                                      size: 70, color: t.accentBright),
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),
                            Text(tr(_pages[i][1] as String),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontFamily: 'serif',
                                    fontSize: 28,
                                    height: 1.15,
                                    color: t.accentBright)),
                            const SizedBox(height: 12),
                            Text(tr(_pages[i][2] as String),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: context.muted, height: 1.5)),
                          ]),
                    ),
                  ),
                ),
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (int i = 0; i < _pages.length; i++)
                AnimatedContainer(
                  duration: Mo.quick,
                  margin: const EdgeInsets.all(4),
                  width: _i == i ? 28 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                      color: _i == i ? t.accent : t.border,
                      borderRadius: BorderRadius.circular(8)),
                ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 18, 26, 24),
              child: GradientButton(
                label: last ? tr('Get started') : tr('Next'),
                onTap: () => last
                    ? _finish()
                    : _pc.nextPage(duration: Mo.medium, curve: Mo.ease),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
