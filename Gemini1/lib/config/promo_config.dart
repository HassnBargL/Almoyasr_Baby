import 'package:flutter/material.dart';

class PromoSlide {
  final String title;
  final String subtitle;
  final String badgeText;
  final String ctaText;
  final String actionUrl;
  final IconData icon;
  final List<Color> gradientColors;

  const PromoSlide({
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.ctaText,
    required this.actionUrl,
    required this.icon,
    required this.gradientColors,
  });

  factory PromoSlide.fromJson(Map<String, dynamic> json) {
    return PromoSlide(
      title: (json['title'] as String?) ?? 'سيستم الميسر المحاسبي',
      subtitle: (json['subtitle'] as String?) ?? '',
      badgeText: (json['badge_text'] as String?) ?? 'إعلان',
      ctaText: (json['cta_text'] as String?) ?? 'المزيد',
      actionUrl: (json['action_url'] as String?) ?? '',
      icon: _parseIcon(json['icon_name'] as String?),
      gradientColors: [
        _parseHexColor(json['start_color'] as String?, const Color(0xFF0B5E8A)),
        _parseHexColor(json['end_color'] as String?, const Color(0xFF0D8ABC)),
      ],
    );
  }

  static IconData _parseIcon(String? name) {
    switch (name) {
      case 'analytics':
        return Icons.analytics_rounded;
      case 'verified':
        return Icons.verified_rounded;
      case 'star':
        return Icons.star_rounded;
      case 'store':
        return Icons.storefront_rounded;
      case 'wallet':
      default:
        return Icons.account_balance_wallet_rounded;
    }
  }

  static Color _parseHexColor(String? hex, Color fallback) {
    if (hex == null || hex.trim().isEmpty) return fallback;
    final cleaned = hex.trim().replaceFirst('#', '');
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      if (value != null) return Color(value);
    } else if (cleaned.length == 8) {
      final value = int.tryParse(cleaned, radix: 16);
      if (value != null) return Color(value);
    }
    return fallback;
  }
}

class PromoBannerData {
  final bool enableBanner;
  final int autoSlideSeconds;
  final List<PromoSlide> slides;

  const PromoBannerData({
    required this.enableBanner,
    required this.autoSlideSeconds,
    required this.slides,
  });
}

class PromoConfig {
  /// ضع هنا الرابط المباشر لملف promo.json المرفوع على استضافتك
  static const String remoteJsonUrl = '';

  static const bool defaultEnableBanner = true;
  static const int defaultAutoSlideSeconds = 4;

  static const List<PromoSlide> defaultSlides = [
    PromoSlide(
      title: 'سيستم الميسر المحاسبي',
      subtitle: 'إدارة متكاملة للحسابات والمخازن والفواتير بسهولة وأمان',
      badgeText: 'إعلان',
      ctaText: 'المزيد',
      actionUrl: 'https://wa.me/201000000000',
      icon: Icons.account_balance_wallet_rounded,
      gradientColors: [Color(0xFF0B5E8A), Color(0xFF0D8ABC)],
    ),
    PromoSlide(
      title: 'الميسر لإدارة المعامل والمؤسسات',
      subtitle: 'تقارير دقيقة، نسخ احتياطي، ودعم فني مستمر لأعمالك',
      badgeText: 'الميسر ERP',
      ctaText: 'تواصل',
      actionUrl: 'https://wa.me/201000000000',
      icon: Icons.analytics_rounded,
      gradientColors: [Color(0xFF1B5E20), Color(0xFF2E7D32)],
    ),
    PromoSlide(
      title: 'طوّر إدارة نشاطك مع الميسر',
      subtitle: 'حلول برمجية مستقرة مصممة خصيصاً لسرعة ودقة العمل اليومي',
      badgeText: 'مميز',
      ctaText: 'اطلب الآن',
      actionUrl: 'https://wa.me/201000000000',
      icon: Icons.verified_rounded,
      gradientColors: [Color(0xFF1A237E), Color(0xFF283593)],
    ),
  ];

  static PromoBannerData get fallbackData => const PromoBannerData(
        enableBanner: defaultEnableBanner,
        autoSlideSeconds: defaultAutoSlideSeconds,
        slides: defaultSlides,
      );
}
