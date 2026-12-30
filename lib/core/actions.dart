import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import 'db.dart';
import 'i18n.dart';
import 'theme.dart';
import 'ui.dart';

/// Lets other parts of the app change the bottom tab / the Quran sub-tab (menu, home cards ...).
class NavBus {
  static void Function(int)? goTab;
  static final ValueNotifier<int> quranTab = ValueNotifier<int>(0);

  /// Quran sub-tabs: 0 Surah, 1 Juz, 2 Page, 3 Hizb, 4 Ruku, 5 Mushaf, 6 Audio
  static void openQuran(int sub) {
    quranTab.value = sub;
    goTab?.call(1);
  }
}

/// Changes the theme on the phone and, when signed in, in the account.
Future<void> chooseTheme(String id) async {
  themeId.value = id;
  if (Db.isGuest) return;
  try {
    await Db.user.set({'theme': id}, SetOptions(merge: true));
  } catch (_) {}
}

Future<void> chooseLang(String id) async {
  langId.value = id;
  if (Db.isGuest) return;
  try {
    await Db.user.set({'lang': id}, SetOptions(merge: true));
  } catch (_) {}
}

void openScreen(BuildContext c, Widget w) =>
    Navigator.of(c).push(SirajRoute<void>(builder: (_) => w));

/// Ramadan page can be switched off by an admin.
Future<void> openRamadan(BuildContext context, Widget page) async {
  bool enabled = true;
  try {
    final s = await Db.fs.collection('settings').doc('app').get();
    enabled = s.data()?['ramadanEnabled'] != false;
  } catch (_) {}
  if (!context.mounted) return;
  if (!enabled) {
    context.toast(tr('The Ramadan page is switched off right now.'));
    return;
  }
  openScreen(context, page);
}
