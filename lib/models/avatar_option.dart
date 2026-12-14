import 'package:flutter/material.dart';

class AvatarOption {
  final String emoji;
  final Color color;
  const AvatarOption(this.emoji, this.color);
}

const List<AvatarOption> kAvatars = [
  AvatarOption('⚽', Color(0xFF0F766E)),
  AvatarOption('🏀', Color(0xFFEA580C)),
  AvatarOption('🎾', Color(0xFF65A30D)),
  AvatarOption('🥅', Color(0xFF2563EB)),
  AvatarOption('🏆', Color(0xFFCA8A04)),
  AvatarOption('🔥', Color(0xFFDC2626)),
  AvatarOption('😎', Color(0xFF7C3AED)),
  AvatarOption('🦁', Color(0xFFDB2777)),
];
