import 'package:flutter/material.dart';

import '../models/category.dart';

/// Ikon kategori bergaya duotone kaca:
/// wadah kaca berwarna, lapisan belakang terisi warna kategori,
/// garis depan putih.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon(this.category, {super.key, this.size = 40});

  final Category category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return DuotoneTile(
      back: category.iconBack,
      front: category.iconFront,
      color: category.color,
      tint: category.tint,
      size: size,
    );
  }
}

/// Wadah ikon duotone umum (juga dipakai untuk ikon non-kategori).
class DuotoneTile extends StatelessWidget {
  const DuotoneTile({
    super.key,
    required this.back,
    required this.front,
    required this.color,
    required this.tint,
    this.size = 40,
  });

  final IconData back;
  final IconData front;
  final Color color;
  final Color tint;
  final double size;

  @override
  Widget build(BuildContext context) {
    final iconSize = size * 0.6;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(size * 0.35),
        border: Border.all(color: color.withValues(alpha: 0.75)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(back, size: iconSize, color: tint.withValues(alpha: 0.6)),
          Icon(front, size: iconSize, color: Colors.white),
        ],
      ),
    );
  }
}
