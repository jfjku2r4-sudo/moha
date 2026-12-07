import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'l10n.dart';

void toast(BuildContext context, String msg) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
}

Future<void> copyText(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) toast(context, tr(context, 'تم النسخ ✅', 'Copied ✅'));
}

/// يشارك نصًا كملف .txt
Future<void> shareTextFile(BuildContext context, String fileName, String text) async {
  try {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$fileName');
    await f.writeAsString(text);
    await Share.shareXFiles([XFile(f.path)]);
  } catch (e) {
    if (context.mounted) toast(context, '$e');
  }
}

/// يشارك ملفًا ثنائيًا (مثل PDF)
Future<void> shareBytesFile(
    BuildContext context, String fileName, List<int> bytes) async {
  try {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$fileName');
    await f.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(f.path)]);
  } catch (e) {
    if (context.mounted) toast(context, '$e');
  }
}

/// بطاقة بتدرج لوني للعناوين
class GradientCard extends StatelessWidget {
  final Widget child;
  final List<Color>? colors;
  final EdgeInsets padding;
  const GradientCard({
    super.key,
    required this.child,
    this.colors,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors ?? [cs.primary, cs.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (colors?.first ?? cs.primary).withAlpha(70),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// زر إجراء مربع ملوّن
class ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withAlpha(32),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: color,
                child: Icon(icon, color: Colors.white),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ResultBlock {
  final String title;
  final String text;
  const ResultBlock(this.title, this.text);
}

/// شاشة عرض نتيجة نصية (ملخص/برومبت/...) مع نسخ ومشاركة
class ResultScreen extends StatelessWidget {
  final String title;
  final List<ResultBlock> blocks;
  final String fileName;
  final String? hint;
  const ResultScreen({
    super.key,
    required this.title,
    required this.blocks,
    this.fileName = 'result.txt',
    this.hint,
  });

  String get _all => blocks
      .map((b) => b.title.isEmpty ? b.text : '===== ${b.title} =====\n${b.text}')
      .join('\n\n');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (hint != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(hint!, style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  for (final b in blocks)
                    Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (b.title.isNotEmpty)
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(b.title,
                                        style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                  IconButton(
                                    tooltip: tr(context, 'نسخ', 'Copy'),
                                    icon: const Icon(Icons.copy_rounded, size: 20),
                                    onPressed: () => copyText(context, b.text),
                                  ),
                                ],
                              ),
                            SelectableText(b.text, style: const TextStyle(height: 1.7)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => copyText(context, _all),
                      icon: const Icon(Icons.copy_all_rounded),
                      label: Text(tr(context, 'نسخ الكل', 'Copy all')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => shareTextFile(context, fileName, _all),
                      icon: const Icon(Icons.ios_share_rounded),
                      label: Text(tr(context, 'مشاركة', 'Share')),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
