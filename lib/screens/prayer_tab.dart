import 'auth_screen.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/db.dart';
import '../core/i18n.dart';
import '../core/notifier.dart';
import '../core/prayer_service.dart';
import '../core/ui.dart';
import '../widgets/floating_nav.dart';

class PrayerTab extends StatefulWidget {
  const PrayerTab({super.key});
  @override
  State<PrayerTab> createState() => _PrayerTabState();
}

class _PrayerTabState extends State<PrayerTab> {
  late Future<PrayerData> _f = PrayerService.load();
  final ValueNotifier<DateTime> _now = ValueNotifier<DateTime>(DateTime.now());
  Timer? _t;

  static const _order = ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
  static const _icons = <String, IconData>{
    'Fajr': Icons.nights_stay_outlined,
    'Sunrise': Icons.wb_twilight,
    'Dhuhr': Icons.wb_sunny_outlined,
    'Asr': Icons.wb_cloudy_outlined,
    'Maghrib': Icons.wb_twilight,
    'Isha': Icons.dark_mode_outlined,
  };

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(
        Duration(seconds: 1), (_) => _now.value = DateTime.now());
  }

  @override
  void dispose() {
    _t?.cancel();
    _now.dispose();
    super.dispose();
  }

  DateTime _at(String hhmm, DateTime base) {
    final p = hhmm.split(':');
    return DateTime(
        base.year, base.month, base.day, int.parse(p[0]), int.parse(p[1]));
  }

  /// (next prayer name, time)
  MapEntry<String, DateTime> _next(PrayerData d, DateTime now) {
    for (final k in ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']) {
      final t = _at(d.times[k]!, now);
      if (t.isAfter(now)) return MapEntry(k, t);
    }
    return MapEntry('Fajr', _at(d.times['Fajr']!, now.add(Duration(days: 1))));
  }

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  String _ampm(String hhmm) {
    final p = hhmm.split(':');
    var h = int.parse(p[0]);
    final suf = h >= 12 ? 'PM' : 'AM';
    h = h % 12 == 0 ? 12 : h % 12;
    return '$h:${p[1]} $suf';
  }

  Future<void> _edit(PrayerData d) async {
    final s = await Db.ensureUser();
    final city = TextEditingController(text: (s['city'] ?? 'Lahore') as String);
    final country =
        TextEditingController(text: (s['country'] ?? 'Pakistan') as String);
    int method = (s['method'] is int) ? s['method'] as int : 1;
    int school = (s['school'] is int) ? s['school'] as int : 1;
    String action = 'cancel';
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: ctx.cs.surface,
          title: Text(tr('Location & method')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              OutlinedButton.icon(
                onPressed: () {
                  action = 'gps';
                  Navigator.pop(ctx);
                },
                icon: Icon(Icons.my_location),
                label: Text(tr('Use my location (GPS)')),
              ),
              SizedBox(height: 12),
              TextField(
                  controller: city,
                  decoration: InputDecoration(labelText: tr('City'))),
              SizedBox(height: 12),
              TextField(
                  controller: country,
                  decoration: InputDecoration(labelText: tr('Country'))),
              SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: method,
                isExpanded: true,
                decoration:
                    InputDecoration(labelText: tr('Calculation method')),
                items: PrayerService.methods.entries
                    .map((e) => DropdownMenuItem<int>(
                        value: e.key,
                        child: Text(e.value, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (v) => setD(() => method = v ?? 1),
              ),
              SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: school,
                isExpanded: true,
                decoration: InputDecoration(labelText: tr('Asr calculation')),
                items: PrayerService.schools.entries
                    .map((e) => DropdownMenuItem<int>(
                        value: e.key,
                        child: Text(e.value, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (v) => setD(() => school = v ?? 1),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: Text(tr('Cancel'))),
            FilledButton(
              onPressed: () {
                action = 'save';
                Navigator.pop(ctx);
              },
              child: Text(tr('Save')),
            ),
          ],
        ),
      ),
    );
    if (action == 'cancel') return;
    if (action == 'gps') {
      final err = await PrayerService.detectLocation();
      if (err != null) {
        if (mounted) context.toast(tr(err));
        return;
      }
      await Db.saveSettings({'method': method, 'school': school});
    } else {
      await Db.saveSettings({
        'city': city.text.trim().isEmpty ? 'Lahore' : city.text.trim(),
        'country':
            country.text.trim().isEmpty ? 'Pakistan' : country.text.trim(),
        'method': method,
        'school': school,
        'useGps': false,
      });
    }
    PrayerService.clearCache();
    if (mounted) setState(() => _f = PrayerService.load(force: true));
    Notifier.syncFromSettings();
  }

  Future<void> _toggle(String k, bool cur) async {
    if (!await ensureLogin(context)) return;
    await Db.col('prayerLogs').doc(Db.today()).set({
      k: !cur,
      'date': Db.today(),
      'updatedAt': FieldValue.serverTimestamp()
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    return AppBg(
      child: SafeArea(
        child: FutureBuilder<PrayerData>(
          future: _f,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.wifi_off, size: 52),
                    SizedBox(height: 12),
                    Text('${snap.error}'.replaceFirst('Exception: ', ''),
                        textAlign: TextAlign.center),
                    SizedBox(height: 16),
                    FilledButton(
                        onPressed: () => setState(
                            () => _f = PrayerService.load(force: true)),
                        child: Text(tr('Retry'))),
                  ]),
                ),
              );
            }
            final d = snap.data!;
            return ListView(
              padding:
                  EdgeInsets.fromLTRB(20, 12, 20, FloatingNav.reserve(context)),
              children: [
                FadeSlide(
                  child: Row(children: [
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tr('Prayer times'),
                                style: TextStyle(
                                    fontFamily: 'serif',
                                    fontSize: 30,
                                    color: context.bright)),
                            SizedBox(height: 4),
                            Text('${d.city}, ${d.country}  |  ${d.hijri}',
                                style: TextStyle(color: context.muted)),
                          ]),
                    ),
                    IconButton(
                        onPressed: () => _edit(d),
                        icon: Icon(Icons.edit_location_alt_outlined)),
                  ]),
                ),
                SizedBox(height: 16),
                FadeSlide(
                  index: 1,
                  child: ValueListenableBuilder<DateTime>(
                    valueListenable: _now,
                    builder: (_, now, __) {
                      final n = _next(d, now);
                      final left = n.value.difference(now);
                      return Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: LinearGradient(colors: [
                            context.cs.primary.withOpacity(.9),
                            Color.lerp(context.cs.primary, Colors.black, .35)!,
                          ]),
                        ),
                        child: Column(children: [
                          Text('${tr('Next')}: ${tr(n.key)}',
                              style: TextStyle(
                                  color: context.cs.onPrimary.withOpacity(.85),
                                  fontSize: 15)),
                          SizedBox(height: 6),
                          Text(_fmt(left),
                              style: TextStyle(
                                  fontSize: 44,
                                  fontWeight: FontWeight.w800,
                                  color: context.cs.onPrimary,
                                  fontFeatures: [
                                    FontFeature.tabularFigures()
                                  ])),
                          SizedBox(height: 2),
                          Text('${tr('at')} ${_ampm(d.times[n.key]!)}',
                              style: TextStyle(
                                  color:
                                      context.cs.onPrimary.withOpacity(.85))),
                        ]),
                      );
                    },
                  ),
                ),
                SizedBox(height: 16),
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: Db.isGuest
                      ? const Stream<
                          DocumentSnapshot<Map<String, dynamic>>>.empty()
                      : Db.col('prayerLogs').doc(Db.today()).snapshots(),
                  builder: (context, ls) {
                    final log = ls.data?.data() ?? <String, dynamic>{};
                    return ValueListenableBuilder<DateTime>(
                      valueListenable: _now,
                      builder: (_, now, __) {
                        final nextKey = _next(d, now).key;
                        return Column(children: [
                          for (int i = 0; i < _order.length; i++)
                            FadeSlide(
                              index: i + 2,
                              child: _row(
                                  context,
                                  _order[i],
                                  d.times[_order[i]]!,
                                  log[_order[i]] == true,
                                  _order[i] == nextKey),
                            ),
                        ]);
                      },
                    );
                  },
                ),
                SizedBox(height: 8),
                FadeSlide(index: 8, child: const _NotifyCard()),
                SizedBox(height: 10),
                Text(
                    tr('Tick each prayer once you have prayed. Today\'s record is saved to your account.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.muted, fontSize: 12)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _row(
      BuildContext context, String k, String time, bool done, bool isNext) {
    final trackable = k != 'Sunrise';
    final c = context.cs;
    return StageFocus(
      focused: isNext,
      anyFocus: true,
      child: Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: Glass(
          radius: 20,
          blur: 0,
          tint: isNext ? c.primary : null,
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            IconTile(_icons[k]!,
                size: 44, color: isNext ? c.primary : context.muted),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr(k),
                        style: TextStyle(
                            fontSize: 16.5, fontWeight: FontWeight.w800)),
                    SizedBox(height: 2),
                    Text(_ampm(time),
                        style: TextStyle(
                            color: isNext ? context.bright : context.muted,
                            fontWeight: FontWeight.w600)),
                  ]),
            ),
            if (trackable)
              PulsePop(
                trigger: done ? 1 : 0,
                color: Colors.green,
                ringSize: 70,
                child: SquashStretch(
                  onTap: () => _toggle(k, done),
                  child: Padding(
                    padding: EdgeInsets.all(6),
                    child: AnimatedSwitcher(
                      duration: Duration(milliseconds: 250),
                      transitionBuilder: (ch, a) =>
                          ScaleTransition(scale: a, child: ch),
                      child: Icon(
                        done
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        key: ValueKey(done),
                        size: 32,
                        color: done ? Colors.green : context.muted,
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Prayer notification + azan switches (work for everybody, also without login).
class _NotifyCard extends StatefulWidget {
  const _NotifyCard();
  @override
  State<_NotifyCard> createState() => _NotifyCardState();
}

class _NotifyCardState extends State<_NotifyCard> {
  bool _notify = false, _azan = false, _loaded = false;

  @override
  void initState() {
    super.initState();
    Db.ensureUser().then((s) {
      if (mounted) {
        setState(() {
          _notify = s['notify'] == true;
          _azan = s['azan'] == true;
          _loaded = true;
        });
      }
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    return Glass(
      radius: 20,
      blur: 0,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      child: Column(children: [
        Row(children: [
          Icon(Icons.notifications_active_outlined, color: context.cs.primary),
          const SizedBox(width: 12),
          Expanded(
              child: Text(tr('Prayer notifications'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15.5))),
          Switch(
            value: _notify,
            onChanged: (v) async {
              final ok = await Notifier.setEnabled(v);
              if (!mounted) return;
              setState(() => _notify = ok && v);
              if (!ok)
                context.toast(tr(
                    'Notification permission was not granted. Please allow it in the phone settings.'));
            },
          ),
        ]),
        Row(children: [
          Icon(Icons.volume_up_outlined, color: context.cs.primary),
          const SizedBox(width: 12),
          Expanded(
              child: Text(tr('Azan sound'),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15.5))),
          Switch(
            value: _azan,
            onChanged: (v) async {
              setState(() => _azan = v);
              await Notifier.setAzan(v);
            },
          ),
        ]),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: () async {
              final ok = await Notifier.testNow();
              if (!ok && mounted)
                context.toast(tr(
                    'Notification permission was not granted. Please allow it in the phone settings.'));
            },
            icon: Icon(Icons.notifications_none, size: 18),
            label: Text(tr('Test notification')),
          ),
        ),
      ]),
    );
  }
}
