import 'dart:io';

import 'package:flutter/material.dart';

/// Avatar profil: foto (kalau ada) atau huruf depan nama di lingkaran warna.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.nickname,
    required this.color,
    this.photoPath,
    this.size = 52,
  });

  final String nickname;
  final int color;
  final String? photoPath;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = Color(color);
    final initial = nickname.trim().isEmpty ? '–' : nickname.trim()[0].toUpperCase();
    final hasPhoto = photoPath != null && File(photoPath!).existsSync();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c.withValues(alpha: 0.38),
        border: Border.all(color: c.withValues(alpha: 0.85)),
        image: hasPhoto
            ? DecorationImage(image: FileImage(File(photoPath!)), fit: BoxFit.cover)
            : null,
      ),
      alignment: Alignment.center,
      child: hasPhoto
          ? null
          : Text(initial,
              style: TextStyle(
                  fontSize: size * 0.42,
                  fontWeight: FontWeight.w800,
                  color: Colors.white)),
    );
  }
}
