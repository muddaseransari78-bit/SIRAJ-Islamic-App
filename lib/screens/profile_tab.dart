import 'ai_chat_screen.dart';
import 'quiz_screen.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../core/actions.dart';
import '../core/db.dart';
import '../core/i18n.dart';
import '../core/notifier.dart';
import '../core/ui.dart';
import '../widgets/floating_nav.dart';
import '../widgets/top_bar.dart';
import 'admin_screen.dart';
import 'auth_screen.dart';
import 'bookmarks_screen.dart';
import 'dashboard_screen.dart';
import 'goals_screen.dart';
import 'info_screen.dart';
import 'notes_screen.dart';
import 'progress_screen.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  Future<void> _editName(BuildContext context, String cur) async {
    final c = TextEditingController(text: cur);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cs.surface,
        title: Text(tr('Edit name')),
        content: TextField(
            controller: c,
            autofocus: true,
            textCapitalization: TextCapitalization.words),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('Save'))),
        ],
      ),
    );
    if (ok == true && c.text.trim().isNotEmpty) {
      await FirebaseAuth.instance.currentUser?.updateDisplayName(c.text.trim());
      await Db.user.set({'name': c.text.trim()}, SetOptions(merge: true));
    }
  }

  /// Profile picture: 800 px, quality 90 (sharp, still small enough for one Firestore document).
  /// Cover photo: 1280 px wide, quality 85, kept in its own document (users/{uid}/media/cover).
  Future<void> _pickPhoto(BuildContext context, ImageSource src,
      {bool cover = false}) async {
    try {
      final f = await ImagePicker().pickImage(
        source: src,
        maxWidth: cover ? 1280 : 800,
        maxHeight: cover ? 800 : 800,
        imageQuality: cover ? 85 : 90,
      );
      if (f == null) return;
      final bytes = await f.readAsBytes();
      if (bytes.length > 650 * 1024) {
        if (context.mounted)
          context.toast(
              tr('This picture is too large. Please choose a smaller one.'));
        return;
      }
      final data = base64Encode(bytes);
      if (cover) {
        await Db.col('media')
            .doc('cover')
            .set({'data': data, 'updatedAt': FieldValue.serverTimestamp()});
      } else {
        await Db.user.set({'photo': data}, SetOptions(merge: true));
      }
      if (context.mounted)
        context.toast(cover
            ? tr('Cover photo updated.')
            : tr('Profile picture updated.'));
    } catch (_) {
      if (context.mounted) context.toast(tr('Could not use that picture.'));
    }
  }

  void _photoSheet(BuildContext context, bool hasPhoto, {bool cover = false}) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
            color: ctx.cs.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28))),
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 10),
            Text(cover ? tr('Cover photo') : tr('Profile photo'),
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(tr('Choose from gallery')),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(context, ImageSource.gallery, cover: cover);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(tr('Take a photo')),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(context, ImageSource.camera, cover: cover);
              },
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded,
                    color: Colors.redAccent),
                title: Text(tr('Remove picture'),
                    style: const TextStyle(color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(ctx);
                  if (cover) {
                    Db.col('media').doc('cover').delete();
                  } else {
                    Db.user.set({'photo': FieldValue.delete()},
                        SetOptions(merge: true));
                  }
                },
              ),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cs.surface,
        title: Text(tr('Sign out?')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('Sign out'))),
        ],
      ),
    );
    if (ok == true) await FirebaseAuth.instance.signOut();
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null || u.email == null) return;
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cs.surface,
        title: Text(tr('Delete account')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr(
              'This permanently deletes your account and all your data. Enter your password to confirm.')),
          const SizedBox(height: 12),
          TextField(
              controller: c,
              obscureText: true,
              decoration: InputDecoration(labelText: tr('Password'))),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('Cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Delete account')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await u.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: u.email!, password: c.text));
      for (final n in [
        'bookmarks',
        'notes',
        'goals',
        'tasbeeh',
        'prayerLogs',
        'activity',
        'readProgress',
        'favDuas',
        'ramadan',
        'plans'
      ]) {
        final q = await Db.col(n).get();
        for (final d in q.docs) {
          await d.reference.delete();
        }
      }
      await Db.user.delete();
      await u.delete();
    } on FirebaseAuthException catch (e) {
      if (context.mounted) {
        context.toast(
            (e.code == 'wrong-password' || e.code == 'invalid-credential')
                ? tr('Wrong password.')
                : '${tr('Something went wrong')}: ${e.code}');
      }
    } catch (e) {
      if (context.mounted) context.toast('${tr('Something went wrong')}: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = FirebaseAuth.instance.currentUser;
    final bottom = FloatingNav.reserve(context);
    if (u == null) return _guest(context, bottom);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: Db.user.snapshots(),
      builder: (context, s) {
        final m = s.data?.data() ?? <String, dynamic>{};
        final name = ((m['name'] ?? u.displayName ?? '') as String).trim();
        Uint8List? photo;
        try {
          if (m['photo'] is String) photo = base64Decode(m['photo'] as String);
        } catch (_) {}
        final t = context.th;
        return ListView(
          padding: EdgeInsets.fromLTRB(18, 14, 18, bottom),
          children: [
            FadeSlide(
              child: Glass(
                radius: 32,
                padding: EdgeInsets.zero,
                child: Column(children: [
                  SizedBox(
                    height: 178,
                    child: Stack(alignment: Alignment.topCenter, children: [
                      // banner (cover photo, tap to change)
                      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                        stream: Db.col('media').doc('cover').snapshots(),
                        builder: (context, cs) {
                          Uint8List? cover;
                          try {
                            final d = cs.data?.data()?['data'];
                            if (d is String) cover = base64Decode(d);
                          } catch (_) {}
                          return GestureDetector(
                            onTap: () => _photoSheet(context, cover != null,
                                cover: true),
                            child: Container(
                              height: 112,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      t.accent,
                                      t.accentBright.withOpacity(.75),
                                      t.accent.withOpacity(.55)
                                    ]),
                              ),
                              child: Stack(fit: StackFit.expand, children: [
                                if (cover != null)
                                  Image.memory(
                                    cover,
                                    width: double.infinity,
                                    height: 112,
                                    fit: BoxFit.cover,
                                    alignment: const Alignment(0, -0.25),
                                    cacheWidth: 1280,
                                    filterQuality: FilterQuality.high,
                                    gaplessPlayback: true,
                                  )
                                else ...[
                                  PositionedDirectional(
                                      top: -34,
                                      end: -20,
                                      child: Container(
                                          width: 130,
                                          height: 130,
                                          decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.white
                                                  .withOpacity(.12)))),
                                  PositionedDirectional(
                                      bottom: -46,
                                      start: 24,
                                      child: Container(
                                          width: 110,
                                          height: 110,
                                          decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.white
                                                  .withOpacity(.10)))),
                                ],
                                if (cover != null)
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.black.withOpacity(.38),
                                            Colors.transparent,
                                            Colors.black.withOpacity(.18)
                                          ]),
                                    ),
                                  ),
                                PositionedDirectional(
                                  top: 12,
                                  start: 16,
                                  child: Text(tr('Profile'),
                                      style: TextStyle(
                                          fontFamily: 'serif',
                                          fontSize: 22,
                                          color: cover != null
                                              ? Colors.white
                                              : t.onAccent,
                                          fontWeight: FontWeight.w600)),
                                ),
                                PositionedDirectional(
                                  top: 8,
                                  end: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                        color: Colors.black.withOpacity(.42),
                                        borderRadius:
                                            BorderRadius.circular(20)),
                                    child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.n_camera,
                                              size: 15, color: Colors.white),
                                          const SizedBox(width: 5),
                                          Text(tr('Cover'),
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700)),
                                        ]),
                                  ),
                                ),
                              ]),
                            ),
                          );
                        },
                      ),
                      // avatar (tap to change the picture)
                      Positioned(
                        top: 56,
                        child: SquashStretch(
                          onTap: () => _photoSheet(context, photo != null),
                          child: Stack(clipBehavior: Clip.none, children: [
                            Container(
                              width: 118,
                              height: 118,
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: t.surface,
                                border:
                                    Border.all(color: t.accentBright, width: 3),
                                boxShadow: [
                                  BoxShadow(
                                      color: t.accent.withOpacity(.5),
                                      blurRadius: 22)
                                ],
                              ),
                              child: ClipOval(
                                child: photo != null
                                    ? Image.memory(photo,
                                        fit: BoxFit.cover,
                                        width: 104,
                                        height: 104,
                                        cacheWidth: 420,
                                        filterQuality: FilterQuality.high,
                                        gaplessPlayback: true)
                                    : Container(
                                        decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                                colors: [
                                              t.accentBright,
                                              t.accent
                                            ])),
                                        alignment: Alignment.center,
                                        child: Text(
                                            name.isEmpty
                                                ? '?'
                                                : name[0].toUpperCase(),
                                            style: TextStyle(
                                                fontSize: 46,
                                                fontWeight: FontWeight.w800,
                                                color: t.onAccent)),
                                      ),
                              ),
                            ),
                            PositionedDirectional(
                              end: 0,
                              bottom: 2,
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: t.accent,
                                    border:
                                        Border.all(color: t.surface, width: 3)),
                                child: Icon(Icons.n_camera_solid,
                                    size: 18, color: t.onAccent),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: () => _editName(context, name),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                              child: Text(
                                  name.isEmpty ? tr('Set your name') : name,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 23,
                                      fontWeight: FontWeight.w800))),
                          const SizedBox(width: 8),
                          Icon(Icons.edit_outlined,
                              size: 17, color: context.muted),
                        ]),
                  ),
                  const SizedBox(height: 6),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.mail_outline_rounded,
                        size: 15, color: context.muted),
                    const SizedBox(width: 6),
                    Flexible(
                        child: Text(u.email ?? '',
                            overflow: TextOverflow.ellipsis,
                            style:
                                TextStyle(color: context.muted, fontSize: 13))),
                  ]),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                    child: Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _photoSheet(context, photo != null),
                          icon: const Icon(Icons.n_camera, size: 18),
                          label: Text(tr('Change photo')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _editName(context, name),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: Text(tr('Edit name')),
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 20),
            const Reveal(child: _StatRow()),
            const SizedBox(height: 22),
            Reveal(
                child: Text(tr('Your Library'),
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w800))),
            const SizedBox(height: 10),
            Reveal(
                child: _Library(
                    icon: Icons.bookmark_border_rounded,
                    label: tr('Bookmarks'),
                    col: 'bookmarks',
                    page: const BookmarksScreen())),
            Reveal(
                child: _Library(
                    icon: Icons.edit_note_rounded,
                    label: tr('Notes'),
                    col: 'notes',
                    page: const NotesScreen())),
            Reveal(
                child: _Library(
                    icon: Icons.flag_outlined,
                    label: tr('Goals'),
                    col: 'goals',
                    page: const GoalsScreen())),
            Reveal(
                child: _Library(
                    icon: Icons.insights_rounded,
                    label: tr('Progress'),
                    col: 'readProgress',
                    page: const ProgressScreen())),
            Reveal(
                child: _Library(
                    icon: Icons.dashboard_outlined,
                    label: tr('Dashboard'),
                    col: null,
                    page: const DashboardScreen())),
            Reveal(
                child: _Library(
                    icon: Icons.n_trophy,
                    label: tr('Quiz'),
                    col: 'quizResults',
                    page: const QuizScreen())),
            Reveal(
                child: _Library(
                    icon: Icons.n_sparkles,
                    label: tr('SIRAJ AI'),
                    col: null,
                    page: const AiChatScreen())),
            const SizedBox(height: 14),
            ..._settings(context, m, u),
          ],
        );
      },
    );
  }

  Widget _guest(BuildContext context, double bottom) {
    final t = context.th;
    return ListView(
      padding: EdgeInsets.fromLTRB(18, 14, 18, bottom),
      children: [
        FadeSlide(
          child: Glass(
            radius: 30,
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
            child: Column(children: [
              Aura(
                  color: t.accent,
                  blur: 30,
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: const AppLogo(size: 84, small: false))),
              const SizedBox(height: 16),
              Text(tr('Welcome to SIRAJ'),
                  style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 26,
                      color: t.accentBright)),
              const SizedBox(height: 6),
              Text(
                  tr('Log in to save bookmarks, notes, goals and your reading progress on every device.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.muted, height: 1.45)),
              const SizedBox(height: 20),
              GradientButton(
                  label: tr('Log in'),
                  icon: Icons.login_rounded,
                  onTap: () => openScreen(context, const AuthScreen())),
              TextButton(
                  onPressed: () => openScreen(
                      context, const AuthScreen(startOnRegister: true)),
                  child: Text(tr('Create account'),
                      style: TextStyle(
                          color: t.accentBright, fontWeight: FontWeight.w800))),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        ..._settings(context, const <String, dynamic>{}, null),
      ],
    );
  }

  List<Widget> _settings(
      BuildContext context, Map<String, dynamic> m, User? u) {
    final guest = u == null;
    Widget row(IconData i, String label,
            {Widget? trailing, VoidCallback? onTap, Color? color}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Reveal(
            child: SCard(
              onTap: onTap,
              child: Row(children: [
                Icon(i, color: color ?? context.bright),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(label,
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: color))),
                trailing ??
                    Icon(Icons.chevron_right_rounded, color: context.muted),
              ]),
            ),
          ),
        );
    return [
      row(Icons.palette_outlined, tr('Theme'),
          onTap: () => showThemeSheet(context)),
      ValueListenableBuilder<String>(
        valueListenable: langId,
        builder: (_, l, __) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SCard(
            child: Row(children: [
              Icon(Icons.translate_rounded, color: context.bright),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(tr('Language'),
                      style: const TextStyle(fontWeight: FontWeight.w600))),
              SegmentedButton<String>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.compact),
                segments: [
                  for (final e in kLangs.entries)
                    ButtonSegment<String>(value: e.key, label: Text(e.value))
                ],
                selected: {l},
                onSelectionChanged: (v) => chooseLang(v.first),
              ),
            ]),
          ),
        ),
      ),
      if (!guest) ...[
        row(Icons.notifications_active_outlined, tr('Prayer notifications'),
            trailing: Switch(
              value: m['notify'] == true,
              onChanged: (v) async {
                final ok = await Notifier.setEnabled(v);
                if (!ok && context.mounted)
                  context.toast(tr(
                      'Notification permission was not granted. Please allow it in the phone settings.'));
              },
            )),
        row(Icons.volume_up_outlined, tr('Azan sound'),
            trailing: Switch(
              value: m['azan'] == true,
              onChanged: (v) async {
                await Notifier.setAzan(v);
              },
            )),
        FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: Db.fs.collection('admins').doc(Db.uid).get(),
          builder: (context, a) {
            if (a.data?.exists != true) return const SizedBox.shrink();
            return row(Icons.admin_panel_settings_outlined, tr('Admin panel'),
                onTap: () => openScreen(context, const AdminScreen()));
          },
        ),
        row(Icons.lock_reset_rounded, tr('Change password (email link)'),
            onTap: () async {
          final mail = u.email;
          if (mail == null) return;
          await FirebaseAuth.instance.sendPasswordResetEmail(email: mail);
          if (context.mounted)
            context.toast('${tr('A reset link was sent to')} $mail');
        }),
      ],
      ValueListenableBuilder<bool>(
        valueListenable: liteMode,
        builder: (_, lite, __) => row(
            Icons.speed_rounded, tr('Lite mode (fewer animations)'),
            trailing:
                Switch(value: lite, onChanged: (v) => liteMode.value = v)),
      ),
      if (!guest) ...[
        row(Icons.logout_rounded, tr('Sign out'),
            color: Colors.redAccent, onTap: () => _logout(context)),
        row(Icons.delete_forever_outlined, tr('Delete account'),
            color: Colors.redAccent, onTap: () => _deleteAccount(context)),
      ],
      const SizedBox(height: 6),
      Wrap(alignment: WrapAlignment.center, spacing: 4, children: [
        for (final p in const ['about', 'privacy', 'terms', 'contact'])
          TextButton(
              onPressed: () => openScreen(context, InfoScreen(page: p)),
              child: Text(tr('info.$p.title'),
                  style: const TextStyle(fontSize: 12))),
      ]),
      if (!guest)
        Center(
          child: TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: u.uid));
              if (context.mounted) context.toast(tr('Copied'));
            },
            icon: const Icon(Icons.copy_rounded, size: 14),
            label: Text('${tr('My UID')}: ${u.uid}',
                style: const TextStyle(fontSize: 10)),
          ),
        ),
      const SizedBox(height: 10),
      Text(
          'SIRAJ  |  ${tr('Quran text')}: Tanzil.net (Uthmani)  |  ${tr('Prayer times')}: AlAdhan API',
          textAlign: TextAlign.center,
          style: TextStyle(color: context.muted, fontSize: 11)),
    ];
  }
}

/// Streak / bookmarks / goals boxes at the top of the profile.
class _StatRow extends StatelessWidget {
  const _StatRow();

  Future<int> _streak() async {
    final q = await Db.col('activity').get();
    final days = q.docs.map((d) => d.id).toSet();
    var n = 0;
    var d = DateTime.now();
    if (!days.contains(Db.key(d))) d = d.subtract(const Duration(days: 1));
    while (days.contains(Db.key(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  Widget _box(
          BuildContext context, IconData icon, String label, Widget value) =>
      Expanded(
        child: Glass(
          radius: 22,
          blur: 0,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(children: [
            IconTile(icon, size: 38),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(fontSize: 11.5, color: context.muted)),
            const SizedBox(height: 2),
            value,
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    const st = TextStyle(fontSize: 17, fontWeight: FontWeight.w800);
    return Row(children: [
      _box(
          context,
          Icons.local_fire_department_outlined,
          tr('Streak'),
          FutureBuilder<int>(
              future: _streak(),
              builder: (_, s) => Text(
                  s.hasData ? '${s.data} ${tr('days')}' : '-',
                  style: st))),
      const SizedBox(width: 10),
      _box(
          context,
          Icons.bookmark_border_rounded,
          tr('Bookmarks'),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: Db.col('bookmarks').snapshots(),
              builder: (_, s) => Text('${s.data?.size ?? '-'}', style: st))),
      const SizedBox(width: 10),
      _box(
          context,
          Icons.radio_button_checked_rounded,
          tr('Tasbeeh today'),
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: Db.col('tasbeeh').doc(Db.today()).snapshots(),
              builder: (_, s) =>
                  Text('${s.data?.data()?['count'] ?? 0}', style: st))),
    ]);
  }
}

class _Library extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? col;
  final Widget page;
  const _Library(
      {required this.icon,
      required this.label,
      required this.col,
      required this.page});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SquashStretch(
        amount: .05,
        onTap: () => openScreen(context, page),
        child: Glass(
          radius: 22,
          blur: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(children: [
            IconTile(icon, size: 40),
            const SizedBox(width: 14),
            Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15.5))),
            if (col != null)
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: Db.col(col!).snapshots(),
                builder: (_, s) => Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: context.cs.primary.withOpacity(.18)),
                  child: Text('${s.data?.size ?? 0}',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, color: context.bright)),
                ),
              ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, color: context.muted),
          ]),
        ),
      ),
    );
  }
}
