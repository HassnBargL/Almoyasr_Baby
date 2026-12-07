import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// ===== تتحكم فيه أنت =====
/// ضع هنا رابط ملف JSON على استضافتك (GitHub Raw / Firebase / سيرفرك).
/// لو تركته فارغًا يظهر الإعلان الافتراضي بالأسفل.
const String kPromoConfigUrl = '';

/// شكل الملف:
/// {"enabled": true,
///  "text": "جرّب نظام الميسر لإدارة أعمالك",
///  "link": "https://example.com",
///  "bg": "#0288D1"}
/// الرابط الذي يُفتح عند الضغط على الشريط (غيّره إلى رابطك)
const String kPromoLink = 'https://www.facebook.com/profile.php?id=100063760672423';

const Map<String, dynamic> kDefaultPromo = {
  'enabled': true,
  'text': 'نظام الميسر — إدارة أعمالك بسهولة. اضغط للمعرفة أكثر',
  'link': kPromoLink,
  'bg': '#039BE5',
};

class PromoBanner extends StatefulWidget {
  const PromoBanner({super.key});
  @override
  State<PromoBanner> createState() => _PromoBannerState();
}

class _PromoBannerState extends State<PromoBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 10));
  Map<String, dynamic> _cfg = kDefaultPromo;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (kPromoConfigUrl.isEmpty) return;
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
      final req = await client.getUrl(Uri.parse(kPromoConfigUrl));
      final res = await req.close().timeout(const Duration(seconds: 6));
      final body = await res.transform(utf8.decoder).join();
      final m = jsonDecode(body) as Map<String, dynamic>;
      if (mounted) setState(() => _cfg = {...kDefaultPromo, ...m});
    } catch (_) {
      // بدون إنترنت: يظهر الإعلان الافتراضي
    }
  }

  Color _color(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.tryParse('FF$h', radix: 16) ?? 0xFF0288D1);
  }

  Future<void> _open() async {
    var link = ((_cfg['link'] as String?) ?? '').trim();
    if (link.isEmpty) return;
    if (!link.startsWith('http://') && !link.startsWith('https://')) link = 'https://$link';
    try {
      final ok = await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر فتح الرابط')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر فتح الرابط')));
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cfg['enabled'] != true) return const SizedBox.shrink();
    const style = TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold);
    final text = (_cfg['text'] as String?) ?? '';
    final tp = TextPainter(
        text: TextSpan(text: text, style: style), textDirection: TextDirection.rtl)
      ..layout();
    return SafeArea(
      top: false,
      child: GestureDetector(
        onTap: _open,
        child: Container(
          height: 54,
          color: _color((_cfg['bg'] as String?) ?? '#0288D1'),
          child: LayoutBuilder(builder: (context, box) {
            final dist = box.maxWidth + tp.width;
            final d = Duration(milliseconds: (dist / 60 * 1000).round());
            if (_c.duration != d) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                _c.duration = d;
                _c.repeat();
              });
            }
            return ClipRect(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, __) => Stack(children: [
                    Positioned(
                      left: -tp.width + _c.value * dist,
                      top: 0,
                      bottom: 0,
                      child: Center(
                          child: Text(text, style: style, textDirection: TextDirection.rtl, softWrap: false)),
                    ),
                  ]),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
