import '../screens/ai_chat_screen.dart';
import '../screens/quiz_screen.dart';
import 'dart:ui' show ImageFilter;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/actions.dart';
import '../core/db.dart';
import '../core/i18n.dart';
import '../core/ui.dart';
import '../screens/asma_screen.dart';
import '../screens/auth_screen.dart';
import '../screens/bookmarks_screen.dart';
import '../screens/calendar_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/duas_screen.dart';
import '../screens/feedback_screen.dart';
import '../screens/goals_screen.dart';
import '../screens/info_screen.dart';
import '../screens/khatam_screen.dart';
import '../screens/notes_screen.dart';
import '../screens/progress_screen.dart';
import '../screens/ramadan_screen.dart';
import '../screens/tasbeeh_tab.dart';
import '../screens/zakat_screen.dart';

/// The page that Tasbeeh opens in (it was a tab before, now it is reached from the menu and Home).
class TasbeehPage extends StatelessWidget {
  const TasbeehPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Tasbeeh'))),
        body: const TasbeehTab(),
      );
}

/// Opens a screen that needs an account: asks to log in first when needed.
Future<void> openLocked(BuildContext context, Widget page) async {
  if (!await ensureLogin(context)) return;
  if (!context.mounted) return;
  openScreen(context, page);
}

/// The menu opened by the 3-line button.
class AppDrawer extends StatelessWidget {
  final BuildContext shell;
  const AppDrawer({super.key, required this.shell});

  void _close(BuildContext c) => Navigator.of(c).pop();

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    final w = MediaQuery.of(context).size.width;
    final guest = Db.isGuest;
    final user = FirebaseAuth.instance.currentUser;

    Widget tile(IconData icon, String label, VoidCallback go,
            {bool locked = false}) =>
        _Tile(
          icon: icon,
          label: label,
          locked: locked && guest,
          onTap: () {
            _close(context);
            go();
          },
        );

    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      width: w * .86 > 340 ? 340 : w * .86,
      child: ClipRRect(
        borderRadius: const BorderRadiusDirectional.horizontal(
            start: Radius.circular(30)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            decoration: BoxDecoration(
              color: t.surface.withOpacity(t.dark ? .84 : .93),
              border: BorderDirectional(
                  start: BorderSide(color: t.accent.withOpacity(.35))),
            ),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                children: [
                  Row(children: [
                    const AppLogo(size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tr('SIRAJ'),
                                style: TextStyle(
                                    fontFamily: 'serif',
                                    fontSize: 24,
                                    color: t.accentBright)),
                            Text(tr('brand.tagline'),
                                maxLines: 2,
                                style: TextStyle(fontSize: 11, color: t.muted)),
                          ]),
                    ),
                    IconButton(
                        onPressed: () => _close(context),
                        icon: const Icon(Icons.close_rounded)),
                  ]),
                  const SizedBox(height: 14),
                  // language chips
                  ValueListenableBuilder<String>(
                    valueListenable: langId,
                    builder: (_, l, __) => Row(children: [
                      for (final e in kLangNames.entries)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: SquashStretch(
                              onTap: () => chooseLang(e.key),
                              child: AnimatedContainer(
                                duration: Mo.quick,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 9),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  color: e.key == l
                                      ? t.accent
                                      : t.accent.withOpacity(.12),
                                  border: Border.all(
                                      color: t.accent.withOpacity(.45)),
                                ),
                                child: Text(e.value,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                        color:
                                            e.key == l ? t.onAccent : t.text)),
                              ),
                            ),
                          ),
                        ),
                    ]),
                  ),
                  _Head(tr('Quran')),
                  tile(Icons.menu_book_outlined, tr('Surah'),
                      () => NavBus.openQuran(0)),
                  tile(Icons.layers_outlined, tr('Juz'),
                      () => NavBus.openQuran(1)),
                  tile(Icons.description_outlined, tr('Page'),
                      () => NavBus.openQuran(2)),
                  tile(Icons.grid_view_rounded, tr('Hizb'),
                      () => NavBus.openQuran(3)),
                  tile(Icons.format_list_numbered_rounded, tr('Ruku'),
                      () => NavBus.openQuran(4)),
                  tile(Icons.auto_stories_outlined, tr('Mushaf'),
                      () => NavBus.openQuran(5)),
                  tile(Icons.headphones_outlined, tr('Audio'),
                      () => NavBus.openQuran(6)),
                  _Head(tr('Learn')),
                  tile(Icons.n_sparkles, tr('SIRAJ AI'),
                      () => openLocked(shell, const AiChatScreen()),
                      locked: true),
                  tile(Icons.n_trophy, tr('Quiz'),
                      () => openLocked(shell, const QuizScreen()),
                      locked: true),
                  _Head(tr('Worship')),
                  tile(Icons.schedule_rounded, tr('Prayer'),
                      () => NavBus.goTab?.call(3)),
                  tile(Icons.explore_outlined, tr('Qibla'),
                      () => NavBus.goTab?.call(4)),
                  tile(Icons.radio_button_checked_rounded, tr('Tasbeeh'),
                      () => openScreen(shell, const TasbeehPage())),
                  tile(Icons.nightlight_outlined, tr('Ramadan'),
                      () => openRamadan(shell, const RamadanScreen())),
                  tile(Icons.calendar_month_outlined, tr('Calendar'),
                      () => openScreen(shell, const CalendarScreen())),
                  tile(Icons.volunteer_activism_outlined, tr('Duas'),
                      () => openScreen(shell, const DuasScreen())),
                  tile(Icons.auto_awesome_outlined, tr('Allah Names'),
                      () => openScreen(shell, const AsmaScreen())),
                  tile(Icons.calculate_outlined, tr('Zakat'),
                      () => openScreen(shell, const ZakatScreen())),
                  _Head(tr('My SIRAJ')),
                  tile(Icons.auto_stories_rounded, tr('Khatam'),
                      () => openLocked(shell, const KhatamScreen()),
                      locked: true),
                  tile(Icons.bookmark_border_rounded, tr('Bookmarks'),
                      () => openLocked(shell, const BookmarksScreen()),
                      locked: true),
                  tile(Icons.edit_note_rounded, tr('Notes'),
                      () => openLocked(shell, const NotesScreen()),
                      locked: true),
                  tile(Icons.flag_outlined, tr('Goals'),
                      () => openLocked(shell, const GoalsScreen()),
                      locked: true),
                  tile(Icons.insights_rounded, tr('Progress'),
                      () => openLocked(shell, const ProgressScreen()),
                      locked: true),
                  tile(Icons.dashboard_outlined, tr('Dashboard'),
                      () => openLocked(shell, const DashboardScreen()),
                      locked: true),
                  tile(Icons.chat_bubble_outline_rounded, tr('Feedback'),
                      () => openLocked(shell, const FeedbackScreen()),
                      locked: true),
                  _Head(tr('Information')),
                  for (final p in const [
                    'about',
                    'privacy',
                    'terms',
                    'contact'
                  ])
                    tile(
                        p == 'about'
                            ? Icons.info_outline_rounded
                            : p == 'privacy'
                                ? Icons.shield_outlined
                                : p == 'terms'
                                    ? Icons.gavel_rounded
                                    : Icons.mail_outline_rounded,
                        tr('info.$p.title'),
                        () => openScreen(shell, InfoScreen(page: p))),
                  const SizedBox(height: 16),
                  if (guest) ...[
                    GradientButton(
                      label: tr('Log in'),
                      icon: Icons.login_rounded,
                      compact: true,
                      onTap: () {
                        _close(context);
                        openScreen(shell, const AuthScreen());
                      },
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () {
                        _close(context);
                        openScreen(
                            shell, const AuthScreen(startOnRegister: true));
                      },
                      child: Text(tr('Register'),
                          style: TextStyle(
                              color: t.accentBright,
                              fontWeight: FontWeight.w800)),
                    ),
                  ] else
                    tile(
                        Icons.person_outline_rounded,
                        (user?.displayName ?? '').trim().isEmpty
                            ? tr('Profile')
                            : user!.displayName!,
                        () => NavBus.goTab?.call(5)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Head extends StatelessWidget {
  final String text;
  const _Head(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 18, 6, 6),
        child: Text(text.toUpperCase(),
            style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w800,
                color: context.cs.primary)),
      );
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool locked;
  final VoidCallback onTap;
  const _Tile(
      {required this.icon,
      required this.label,
      required this.locked,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SquashStretch(
      amount: .06,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: context.cs.primary.withOpacity(.06)),
          child: Row(children: [
            Icon(icon, size: 21, color: context.bright),
            const SizedBox(width: 14),
            Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 14.5, fontWeight: FontWeight.w600))),
            if (locked)
              Icon(Icons.lock_outline_rounded, size: 16, color: context.muted),
          ]),
        ),
      ),
    );
  }
}
