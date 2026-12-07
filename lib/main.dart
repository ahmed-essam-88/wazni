import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui.dart';

const _accent = Color(0xFF4ADE80);

void main() => runApp(const WazniApp());

class WazniApp extends StatelessWidget {
  const WazniApp({super.key});
  @override
  Widget build(BuildContext context) =>
      MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(_accent), home: const Home());
}

class Entry {
  Entry(this.day, this.kg);
  final String day;
  final double kg;
  Map<String, dynamic> toJson() => {'d': day, 'k': kg};
  static Entry from(Map<String, dynamic> m) => Entry(m['d'] as String, (m['k'] as num).toDouble());
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool ar = false;
  List<Entry> log = [];
  double height = 175;
  final weight = TextEditingController();
  final hField = TextEditingController(text: '175');
  S get s => S(ar);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('wazni.log');
    final list = raw == null
        ? <Entry>[]
        : (jsonDecode(raw) as List).map((e) => Entry.from(e as Map<String, dynamic>)).toList();
    setState(() {
      log = list;
      ar = p.getBool('wazni.ar') ?? false;
      height = p.getDouble('wazni.h') ?? 175;
      hField.text = height.toStringAsFixed(0);
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('wazni.log', jsonEncode(log.map((e) => e.toJson()).toList()));
  }

  void _add() {
    final kg = double.tryParse(weight.text.trim().replaceAll(',', '.'));
    if (kg == null || kg <= 20 || kg > 400) return;
    final today = iso(DateTime.now());
    setState(() {
      log.removeWhere((e) => e.day == today);
      log.add(Entry(today, kg));
      log.sort((a, b) => a.day.compareTo(b.day));
      weight.clear();
    });
    _save();
  }

  void _setHeight() {
    final h = double.tryParse(hField.text.trim());
    if (h == null || h < 80 || h > 250) return;
    setState(() => height = h);
    SharedPreferences.getInstance().then((p) => p.setDouble('wazni.h', h));
  }

  @override
  Widget build(BuildContext context) {
    final last = log.isEmpty ? null : log.last;
    final first = log.isEmpty ? null : log.first;
    final diff = (last != null && first != null) ? last.kg - first.kg : 0.0;
    final bmi = last == null ? null : last.kg / ((height / 100) * (height / 100));
    final tail = log.length > 14 ? log.sublist(log.length - 14) : log;

    return Screen(
      title: 'WAZNI',
      accent: _accent,
      ar: ar,
      onLang: () {
        setState(() => ar = !ar);
        SharedPreferences.getInstance().then((p) => p.setBool('wazni.ar', ar));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Text(s.t('Weight, tracked honestly.', 'وزنك، متسجل بصراحة.'),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.15)),
          const SizedBox(height: 6),
          Text(
              s.t('One weigh-in a day. The app keeps the trend, the change and your BMI.',
                  'قياس واحد في اليوم. التطبيق بيحفظ الاتجاه والتغيير ومؤشر كتلة الجسم.'),
              style: const TextStyle(color: Color(0xFF9AA3B8), height: 1.5)),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: _stat(s.t('Current', 'الحالي'), last == null ? '—' : '${last.kg.toStringAsFixed(1)} kg')),
            const SizedBox(width: 10),
            Expanded(
                child: _stat(
                    s.t('Change', 'التغيير'),
                    last == null
                        ? '—'
                        : '${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(1)} kg',
                    color: diff == 0 ? Colors.white : (diff < 0 ? const Color(0xFF4ADE80) : const Color(0xFFFBBF24)))),
            const SizedBox(width: 10),
            Expanded(child: _stat('BMI', bmi == null ? '—' : bmi.toStringAsFixed(1))),
          ]),
          const SizedBox(height: 18),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Label(s.t('Add today\'s weight', 'سجّل وزن النهاردة')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: weight,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(hintText: s.t('e.g. 78.4', 'مثال ٧٨.٤'), suffixText: 'kg'),
                    onSubmitted: (_) => _add(),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                    width: 96,
                    child: Solid(label: s.t('Save', 'حفظ'), accent: _accent, icon: Icons.add, onTap: _add)),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: hField,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: s.t('Height', 'الطول'), suffixText: 'cm'),
                    onSubmitted: (_) => _setHeight(),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                    width: 96,
                    child: Solid(
                        label: s.t('Set', 'تعيين'),
                        accent: const Color(0xFF334155),
                        onTap: _setHeight)),
              ]),
            ]),
          ),
          const SizedBox(height: 18),
          Label(s.t('Last ${tail.length} weigh-ins', 'آخر ${tail.length} قياس')),
          const SizedBox(height: 10),
          Panel(
            pad: const EdgeInsets.fromLTRB(14, 16, 14, 10),
            child: tail.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 26),
                    child: Center(
                        child: Text(s.t('No entries yet.', 'مفيش قياسات لسه.'),
                            style: const TextStyle(color: Color(0xFF6E778C)))),
                  )
                : _chart(tail),
          ),
          const SizedBox(height: 16),
          if (log.isNotEmpty)
            TextButton(
              onPressed: () {
                setState(() => log.clear());
                _save();
              },
              child: Text(s.t('Clear all entries', 'مسح كل القياسات'),
                  style: const TextStyle(color: Color(0xFF7A8399))),
            ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, {Color color = Colors.white}) {
    return Panel(
      pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF8C96AE), fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(value, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: color)),
        ),
      ]),
    );
  }

  Widget _chart(List<Entry> rows) {
    final values = rows.map((e) => e.kg).toList();
    var lo = values.reduce((a, b) => a < b ? a : b);
    var hi = values.reduce((a, b) => a > b ? a : b);
    if (hi - lo < 2) {
      lo -= 1;
      hi += 1;
    }
    return SizedBox(
      height: 140,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: rows.map((e) {
          final f = (e.kg - lo) / (hi - lo);
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text(e.kg.toStringAsFixed(1),
                    style: const TextStyle(fontSize: 9, color: Color(0xFF9AA3B8))),
                const SizedBox(height: 4),
                Container(
                  height: 12 + f * 74,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [_accent.withOpacity(0.35), _accent]),
                  ),
                ),
                const SizedBox(height: 6),
                Text(e.day.substring(5),
                    style: const TextStyle(fontSize: 8, color: Color(0xFF5F6779))),
              ]),
            ),
          );
        }).toList(),
      ),
    );
  }
}
