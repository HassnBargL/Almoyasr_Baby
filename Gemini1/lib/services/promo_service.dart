import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/promo_config.dart';

class PromoService {
  static Future<PromoBannerData> fetchPromoData() async {
    final urlString = PromoConfig.remoteJsonUrl.trim();
    if (urlString.isEmpty) {
      return PromoConfig.fallbackData;
    }

    try {
      final uri = Uri.parse(urlString);
      final response = await http.get(uri).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) {
          final enableBanner = (decoded['enable_banner'] as bool?) ?? true;
          final rawSeconds = (decoded['auto_slide_seconds'] as num?)?.toInt() ?? 4;
          final autoSlideSeconds = rawSeconds < 2 ? 2 : rawSeconds;

          final rawSlides = decoded['slides'];
          final slides = <PromoSlide>[];
          if (rawSlides is List) {
            for (final entry in rawSlides) {
              if (entry is Map<String, dynamic>) {
                slides.add(PromoSlide.fromJson(entry));
              }
            }
          }

          return PromoBannerData(
            enableBanner: enableBanner,
            autoSlideSeconds: autoSlideSeconds,
            slides: slides.isNotEmpty ? slides : PromoConfig.defaultSlides,
          );
        }
      }
    } catch (_) {
      // العودة للإعدادات الافتراضية بصمت عند عدم توفر الإنترنت
    }

    return PromoConfig.fallbackData;
  }
}
