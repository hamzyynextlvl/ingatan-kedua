import 'package:flutter/material.dart';

/// Kategori catatan. `key` disimpan di database, jangan diubah setelah dipakai.
class Category {
  final String key;
  final String name;
  final String short;
  final String hint;

  /// Ikon duotone: [iconBack] (terisi, warna kategori) di belakang,
  /// [iconFront] (garis, putih) di depan.
  final IconData iconBack;
  final IconData iconFront;
  final Color color;
  final Color tint;

  /// "Terakhir kali": menampilkan sudah berapa lama sejak kejadian.
  final bool tracksLastTime;

  /// "Dokumen": punya tanggal habis berlaku.
  final bool hasDueDate;

  /// "Brankas": isi dienkripsi dan disembunyikan.
  final bool isSecret;

  const Category({
    required this.key,
    required this.name,
    required this.short,
    required this.hint,
    required this.iconBack,
    required this.iconFront,
    required this.color,
    required this.tint,
    this.tracksLastTime = false,
    this.hasDueDate = false,
    this.isSecret = false,
  });
}

const categories = <Category>[
  Category(
    key: 'password',
    name: 'Petunjuk password',
    short: 'Password',
    hint: 'Contoh: nama kucing pertama + tahun lulus SMA',
    iconBack: Icons.key,
    iconFront: Icons.key_outlined,
    color: Color(0xFFE76F51),
    tint: Color(0xFFFFB9A6),
  ),
  Category(
    key: 'brankas',
    name: 'Brankas',
    short: 'Brankas',
    hint: 'Password wifi, PIN gembok, kode pintu',
    iconBack: Icons.lock,
    iconFront: Icons.lock_outline,
    color: Color(0xFF5B5BD6),
    tint: Color(0xFFC3C3FF),
    isSecret: true,
  ),
  Category(
    key: 'nomor',
    name: 'Nomor & kode penting',
    short: 'Nomor penting',
    hint: 'Contoh: ID pelanggan listrik 5123 4567 890',
    iconBack: Icons.pin,
    iconFront: Icons.pin_outlined,
    color: Color(0xFF2A9D8F),
    tint: Color(0xFF8FE6DA),
  ),
  Category(
    key: 'dokumen',
    name: 'Dokumen & masa berlaku',
    short: 'Dokumen',
    hint: 'Contoh: SIM C, pajak motor, paspor',
    iconBack: Icons.badge,
    iconFront: Icons.badge_outlined,
    color: Color(0xFF4F9D69),
    tint: Color(0xFFA9E2BC),
    hasDueDate: true,
  ),
  Category(
    key: 'ukuran',
    name: 'Ukuran barang',
    short: 'Ukuran',
    hint: 'Contoh: jendela kamar 120 x 150 cm',
    iconBack: Icons.straighten,
    iconFront: Icons.straighten_outlined,
    color: Color(0xFF457B9D),
    tint: Color(0xFFB3D4EE),
  ),
  Category(
    key: 'lokasi',
    name: 'Lokasi barang',
    short: 'Lokasi',
    hint: 'Contoh: kunci cadangan di laci lemari paling bawah',
    iconBack: Icons.inventory_2,
    iconFront: Icons.inventory_2_outlined,
    color: Color(0xFF8D6E63),
    tint: Color(0xFFE3C6B6),
  ),
  Category(
    key: 'terakhir',
    name: 'Terakhir kali',
    short: 'Terakhir kali',
    hint: 'Contoh: cuci AC kamar (servis Pak Budi, Rp75rb)',
    iconBack: Icons.watch_later,
    iconFront: Icons.watch_later_outlined,
    color: Color(0xFF6D597A),
    tint: Color(0xFFE2CCF0),
    tracksLastTime: true,
  ),
  Category(
    key: 'garansi',
    name: 'Garansi & pembelian',
    short: 'Garansi',
    hint: 'Contoh: kipas angin, beli di toko online, nota di map merah',
    iconBack: Icons.verified_user,
    iconFront: Icons.verified_user_outlined,
    color: Color(0xFFE9A23B),
    tint: Color(0xFFFFD996),
    hasDueDate: true,
  ),
  Category(
    key: 'orang',
    name: 'Tentang orang',
    short: 'Tentang orang',
    hint: 'Contoh: nama anak rekan kerja, alergi, ukuran baju',
    iconBack: Icons.person,
    iconFront: Icons.person_outline,
    color: Color(0xFFC2577F),
    tint: Color(0xFFF5B8CF),
  ),
];

Category categoryByKey(String key) =>
    categories.firstWhere((c) => c.key == key, orElse: () => categories.first);
