import 'package:flutter/material.dart';

// ألوان التطبيق (لبني / سماوي)
const kSky = Color(0xFF039BE5);
const kSkyLight = Color(0xFF4FC3F7);
const kBg = Color(0xFFEAF6FD);
const kGreen = Color(0xFF2E7D32);
const kRed = Color(0xFFD32F2F);

const kMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
];

String fmt(double v) {
  final s = v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
  return s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
}
