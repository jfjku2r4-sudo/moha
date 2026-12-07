import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n.dart';
import '../main.dart';
import '../services/ai_service.dart';
import '../services/local_db.dart';
import '../services/session.dart';
import '../services/sync_service.dart';
import '../widgets.dart';
import 'auth_screen.dart';

const String kDeveloperName = 'محمد عبد الله';
const String kDeveloperNameEn = 'Mohamed Abdullah';
const String kWhatsApp = '01156595034';

class SettingsDeveloperScreen extends StatefulWidget {
  const SettingsDeveloperScreen({super.key});

  @override
  State<SettingsDeveloperScreen> createState() => _SettingsDeveloperScreenState();
}

class _SettingsDeveloperScreenState extends State<SettingsDeveloperScreen> {
  Map<String, dynamic>? _user;
  final _keyCtrl = TextEditingController();
  String _selectedModel = 'gemini-2.5-flash';
  List<String> _models = ['gemini-2.5-flash', 'gemini-2.5-pro', 'gemini-2.0-flash'];
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final u = await LocalDB.instance.getCurrentUser();
    List<String> saved = [];
    try {
      final p = await SharedPreferences.getInstance();
      saved = List<String>.from(jsonDecode(p.getString('models') ?? '[]') as List);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _user = u;
      _keyCtrl.text = (u?['api_key'] ?? '').toString();
      _selectedModel = (u?['model'] ?? 'gemini-2.5-flash').toString();
      if (saved.isNotEmpty) _models = saved;
      if (!_models.contains(_selectedModel)) _models = [_selectedModel, ..._models];
    });
  }

  Future<void> _changeCover() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (img != null) {
      await LocalDB.instance.updateUserConfig(coverPath: img.path);
      await _load();
    }
  }

  /// يتحقق من المفتاح ويجلب قائمة الموديلات المتاحة له
  Future<void> _verifyKey() async {
    final ar = isAr(context);
    final key = _keyCtrl.text.trim();
    if (key.isEmpty) {
      toast(context, tr(context, 'اكتب مفتاح API أولاً', 'Enter your API key first'));
      return;
    }
    setState(() => _checking = true);
    try {
      final list = await ContentEngine.listModels(key);
      if (list.isEmpty) throw Exception(ar ? 'لا توجد موديلات متاحة لهذا المفتاح' : 'No models available for this key');
      try {
        final p = await SharedPreferences.getInstance();
        await p.setString('models', jsonEncode(list));
      } catch (_) {}
      await LocalDB.instance.updateUserConfig(apiKey: key);
      if (!mounted) return;
      setState(() {
        _models = list;
        if (!list.contains(_selectedModel)) {
          _selectedModel = list.contains('gemini-2.5-flash') ? 'gemini-2.5-flash' : list.first;
        }
      });
      toast(context, ar ? '✅ المفتاح صالح (${list.length} موديل)' : '✅ Key is valid (${list.length} models)');
    } catch (e) {
      if (mounted) {
        toast(context, ContentEngine.errText(e, ar));
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _save() async {
    await LocalDB.instance.updateUserConfig(apiKey: _keyCtrl.text.trim(), model: _selectedModel);
    if (mounted) toast(context, tr(context, 'تم حفظ الإعدادات بنجاح ✅', 'Settings saved ✅'));
  }

  Future<void> _logout() async {
    OnlineSyncService.stop();
    StudySession.I.clear();
    await LocalDB.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
      (_) => false,
    );
  }

  Widget _card(Widget child) => Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      );

  @override
  Widget build(BuildContext context) {
    final cover = (_user?['cover_path'] ?? '').toString();
    final ar = isAr(context);
    final cs = Theme.of(context).colorScheme;
    final app = StudySparkApp.of(context);
    final themeId = app?.themeId ?? 'violet';

    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'الإعدادات', 'Settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // صورة الغلاف الشخصية
          GestureDetector(
            onTap: _changeCover,
            child: Container(
              height: 160,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(colors: [cs.primary, cs.secondary]),
                image: cover.isNotEmpty && File(cover).existsSync()
                    ? DecorationImage(image: FileImage(File(cover)), fit: BoxFit.cover)
                    : null,
              ),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withAlpha(150)],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (_user?['name'] ?? '').toString(),
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${tr(context, 'رقمي الخاص', 'My number')}: ${_user?['unique_code'] ?? ''}  •  ${tr(context, 'اضغط لتغيير الغلاف', 'tap to change cover')}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // المظهر واللغة
          _card(Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr(context, '🎨 المظهر واللغة', '🎨 Appearance & language'),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in kPalettes)
                    ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: p.primary, radius: 8),
                      label: Text(ar ? p.ar : p.en),
                      selected: themeId == p.id,
                      onSelected: (_) {
                        app?.setTheme(p.id);
                        setState(() {});
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tr(context, 'الوضع الداكن', 'Dark mode')),
                value: app?.darkMode ?? false,
                onChanged: (_) {
                  app?.toggleDark();
                  setState(() {});
                },
              ),
              OutlinedButton.icon(
                onPressed: () => app?.setLocale(Locale(ar ? 'en' : 'ar')),
                icon: const Icon(Icons.language),
                label: Text(ar ? 'Switch to English' : 'التبديل إلى العربية'),
              ),
            ],
          )),
          const SizedBox(height: 14),

          // المفتاح والموديل
          _card(Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr(context, '🔑 مفتاح الذكاء والموديل', '🔑 AI key & model'),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(
                tr(context, 'احصل على مفتاح مجاني من aistudio.google.com', 'Get a free key from aistudio.google.com'),
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _keyCtrl,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: 'API Key',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _checking ? null : _verifyKey,
                icon: _checking
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.verified_outlined),
                label: Text(tr(context, 'تحقق من المفتاح وحمّل الموديلات', 'Verify key & load models')),
              ),
              const SizedBox(height: 10),
              InputDecorator(
                decoration: InputDecoration(
                  labelText: tr(context, 'الموديل النشط', 'Active model'),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _selectedModel,
                    items: [
                      for (final m in _models) DropdownMenuItem<String>(value: m, child: Text(m)),
                    ],
                    onChanged: (v) => setState(() => _selectedModel = v ?? _selectedModel),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _save, child: Text(tr(context, 'حفظ الإعدادات', 'Save settings'))),
            ],
          )),
          const SizedBox(height: 14),

          // بيانات الإدارة والدعم
          _card(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(context, '📌 بيانات الإدارة والدعم', '📌 Admin & support'),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person, color: Colors.deepPurple),
                title: Text(tr(context, 'الاسم', 'Name')),
                subtitle: Text(ar ? kDeveloperName : kDeveloperNameEn,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.chat, color: Colors.green),
                title: Text(tr(context, 'واتساب التواصل', 'WhatsApp')),
                subtitle: const Text(kWhatsApp,
                    textDirection: TextDirection.ltr, style: TextStyle(fontWeight: FontWeight.bold)),
                trailing: IconButton(
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () => copyText(context, kWhatsApp),
                ),
              ),
            ],
          )),
          const SizedBox(height: 14),

          // صفحة المطور
          Card(
            color: cs.primaryContainer,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  const Icon(Icons.verified_rounded, size: 42),
                  const SizedBox(height: 8),
                  Text(tr(context, 'صفحة المطور', 'Developer'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    tr(context, 'تصميم وتطوير: $kDeveloperName', 'Designed & developed by: $kDeveloperNameEn'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(tr(context, 'جميع الحقوق محفوظة © 2026', 'All rights reserved © 2026'),
                      style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout, color: Colors.red),
            label: Text(tr(context, 'تسجيل الخروج', 'Sign out'), style: const TextStyle(color: Colors.red)),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
