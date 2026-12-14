import 'package:flutter/material.dart';

class Review {
  final String userName;
  final String avatarEmoji;
  final Color avatarColor;
  final double rating;
  final String comment;
  final DateTime createdAt;

  const Review({
    required this.userName,
    required this.avatarEmoji,
    required this.avatarColor,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });
}
