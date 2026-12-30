import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/actions.dart';
import '../core/db.dart';
import '../core/i18n.dart';
import '../core/notifier.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../widgets/ai_fab.dart';
import '../widgets/app_drawer.dart';
import '../widgets/floating_nav.dart';
import '../widgets/mini_audio.dart';
import '../widgets/top_bar.dart';
import 'ai_chat_screen.dart';
import 'hadith_tab.dart';
import 'home_tab.dart';
import 'prayer_tab.dart';
import 'profile_tab.dart';
import 'qibla_screen.dart';
import 'quran_tab.dart';

/// The main page: top bar, the five tabs and the floating bottom bar.
/// It opens for everybody; signing in is only asked for when something has to be saved.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _key = GlobalKey<ScaffoldState>();
  final ValueNotifier<double> _progress = ValueNotifier<double>(0);
  StreamSubscription<User?>? _sub;
  int _i = 0;
  String _who = Db.uid;
  final ScrollController _homeScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    NavBus.goTab = _go;
    _sub = FirebaseAuth.instance.authStateChanges().listen((u) {
      if (u != null) _onLogin();
      if (mounted) setState(() => _who = u?.uid ?? '_guest');
    });
    if (!Db.isGuest) _onLogin();
    // re-plan the prayer notifications after the screen is up (guests too)
    Future<void>.delayed(
        const Duration(seconds: 4), () => Notifier.syncFromSettings());
  }

  Future<void> _onLogin() async {
    try {
      final d = await Db.ensureUser();
      if (d['active'] == false) {
        Db.notice = tr('Your account was disabled by an admin.');
        await FirebaseAuth.instance.signOut();
        return;
      }
      final t = d['theme'];
      if (t is String) themeId.value = t;
      final l = d['lang'];
      if (l is String) langId.value = l;
      Notifier.syncFromSettings();
    } catch (_) {}
  }

  @override
  void dispose() {
    _sub?.cancel();
    if (NavBus.goTab == _go) NavBus.goTab = null;
    _progress.dispose();
    _homeScroll.dispose();
    super.dispose();
  }

  /// Tap on the logo / SIRAJ name: go to Home (and back to the top when already there).
  void _home() {
    if (_i == 0) {
      if (_homeScroll.hasClients) {
        final p = _homeScroll.positions.last;
        if (p.pixels > 0)
          p.animateTo(0,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic);
      }
      return;
    }
    _go(0);
  }

  void _go(int i) {
    if (i == _i) return;
    _progress.value = 0;
    setState(() => _i = i);
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.of(context).viewInsets.bottom > 0;
    return ValueListenableBuilder<String>(
      valueListenable: langId,
      builder: (context, lang, _) {
        final pages = <Widget>[
          HomeTab(goTab: _go, controller: _homeScroll),
          const QuranTab(),
          const HadithTab(),
          const PrayerTab(),
          const QiblaScreen(embedded: true),
          const ProfileTab(),
        ];
        final items = <NavItem>[
          NavItem(Icons.home_outlined, Icons.home_rounded, tr('Home')),
          NavItem(
              Icons.menu_book_outlined, Icons.menu_book_rounded, tr('Quran')),
          NavItem(Icons.description_outlined, Icons.n_file_solid, tr('Hadith')),
          NavItem(Icons.schedule_rounded, Icons.access_time_filled_rounded,
              tr('Prayer')),
          NavItem(Icons.explore_outlined, Icons.explore_rounded, tr('Qibla')),
          NavItem(Icons.person_outline_rounded, Icons.person_rounded,
              tr('Profile')),
        ];
        return WillPopScope(
          onWillPop: () async {
            if (_i != 0) {
              _go(0);
              return false;
            }
            return true;
          },
          child: Scaffold(
            key: _key,
            endDrawer: AppDrawer(shell: context),
            body: ShellScope(
              child: BgScope(
                child: SiteBackground(
                  child: Stack(children: [
                    Column(children: [
                      SirajTopBar(
                          progress: _progress,
                          onHome: _home,
                          onMenu: () => _key.currentState?.openEndDrawer()),
                      Expanded(
                        child: MediaQuery.removePadding(
                          context: context,
                          removeTop: true,
                          removeBottom: true,
                          child: NotificationListener<ScrollNotification>(
                            onNotification: (n) {
                              if (n.depth == 0 &&
                                  n.metrics.axis == Axis.vertical) {
                                final max = n.metrics.maxScrollExtent;
                                _progress.value = max <= 0
                                    ? 0
                                    : (n.metrics.pixels / max).clamp(0.0, 1.0);
                              }
                              return false;
                            },
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 380),
                              switchInCurve: Curves.easeOutCubic,
                              transitionBuilder: (child, a) => FadeTransition(
                                opacity: a,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                          begin: const Offset(0, .03),
                                          end: Offset.zero)
                                      .animate(a),
                                  child: child,
                                ),
                              ),
                              child: KeyedSubtree(
                                  key: ValueKey('$_who-$_i-$lang'),
                                  child: pages[_i]),
                            ),
                          ),
                        ),
                      ),
                    ]),
                    // AI assistant button: floats above the page on Home (like Meta AI in WhatsApp)
                    PositionedDirectional(
                      end: 16,
                      bottom: FloatingNav.reserve(context) - 6,
                      child: IgnorePointer(
                        ignoring: _i != 0 || keyboard,
                        child: AnimatedScale(
                          scale: (_i == 0 && !keyboard) ? 1 : 0,
                          duration: const Duration(milliseconds: 380),
                          curve: Curves.easeOutBack,
                          child: AiFab(
                              onTap: () =>
                                  openLocked(context, const AiChatScreen())),
                        ),
                      ),
                    ),
                    // recitation mini player (stays while you move around the app)
                    PositionedDirectional(
                      start: 14,
                      end: 14,
                      bottom:
                          FloatingNav.reserve(context) - 8 + (_i == 0 ? 66 : 0),
                      child: AnimatedSlide(
                        offset: keyboard ? const Offset(0, 3) : Offset.zero,
                        duration: Mo.medium,
                        curve: Mo.ease,
                        child: const MiniAudioBar(),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: AnimatedSlide(
                        offset: keyboard ? const Offset(0, 1.6) : Offset.zero,
                        duration: Mo.medium,
                        curve: Mo.ease,
                        child: FloatingNav(index: _i, onTap: _go, items: items),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
