import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/app_settings.dart';
import '../models/category.dart';
import '../theme/glass.dart';
import '../widgets/profile_avatar.dart';

/// Edit profil: foto, warna avatar, nama panggilan, sapaan di beranda.
/// Perubahan baru berlaku setelah "Simpan".
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final s = AppSettings.instance;
  late final _name = TextEditingController(text: s.nickname);
  late int _color = s.avatarColor;
  late String? _photo = s.avatarPath;
  late bool _greet = s.greetOn;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 600, imageQuality: 85);
    if (picked == null) return;
    // Salin ke folder aplikasi supaya tetap ada walau foto asli dihapus.
    final dir = await getApplicationDocumentsDirectory();
    final dest = p.join(dir.path, 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await File(picked.path).copy(dest);
    setState(() => _photo = dest);
  }

  /// Hapus foto langsung (tanpa perlu menekan Simpan), lalu avatar memakai warna.
  Future<void> _removePhoto({String message = 'Foto dihapus'}) async {
    final old = _photo;
    if (old == null) return;
    setState(() => _photo = null);
    if (old == s.avatarPath) await s.setAvatarPath(null);
    try {
      await FileImage(File(old)).evict();
      await File(old).delete();
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _photoOptions() async {
    if (_photo == null) return _pickPhoto();
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF1A2238),
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Ganti foto'),
              onTap: () => Navigator.pop(ctx, 'pick'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: Glass.coralTint),
              title: const Text('Hapus foto', style: TextStyle(color: Glass.coralTint)),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == 'pick') await _pickPhoto();
    if (choice == 'remove') await _removePhoto();
  }

  Future<void> _save() async {
    final old = s.avatarPath;
    await s.setNickname(_name.text);
    await s.setAvatarColor(_color);
    await s.setAvatarPath(_photo);
    await s.setGreetOn(_greet);
    if (old != null && old != _photo) {
      try {
        await File(old).delete();
      } catch (_) {}
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profil disimpan')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final nick = _name.text.trim();
    final preview = _greet
        ? 'Beranda menampilkan “${nick.isEmpty ? 'Ingatan Kedua' : 'Halo, $nick'}”'
        : 'Mati · beranda menampilkan “Ingatan Kedua”';

    return GlassScaffold(
      title: 'Edit profil',
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: PillButton(label: 'Simpan', icon: Icons.check_rounded, height: 44, onPressed: _save),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Center(
            child: SizedBox(
              width: 120,
              height: 120,
              child: Stack(
                children: [
                  ProfileAvatar(nickname: nick, color: _color, photoPath: _photo, size: 116),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(side: BorderSide(color: Glass.bg, width: 2)),
                      child: IconButton(
                        tooltip: _photo == null ? 'Pilih foto profil' : 'Ganti atau hapus foto',
                        onPressed: _photoOptions,
                        icon: const Icon(Icons.photo_camera_outlined, color: Glass.bg),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: _photo == null
                ? Text('Pilih foto dari galeri, atau pakai warna di bawah',
                    style: TextStyle(fontSize: 13, color: Glass.white(0.78)))
                : PillButton(
                    label: 'Hapus foto',
                    icon: Icons.delete_outline_rounded,
                    primary: false,
                    danger: true,
                    height: 44,
                    onPressed: _removePhoto,
                  ),
          ),
          const SectionLabel('Warna avatar'),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final c in categories)
                Semantics(
                  label: 'Warna ${c.short}',
                  selected: _color == c.color.toARGB32(),
                  button: true,
                  child: InkWell(
                    onTap: () {
                      setState(() => _color = c.color.toARGB32());
                      // Memilih warna berarti ingin avatar warna: foto dilepas.
                      if (_photo != null) _removePhoto(message: 'Foto dihapus, avatar memakai warna');
                    },
                    customBorder: const CircleBorder(),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Center(
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: c.color.withValues(alpha: 0.9),
                            border: Border.all(
                              color: _color == c.color.toARGB32() ? Colors.white : Glass.white(0.35),
                              width: _color == c.color.toARGB32() ? 3 : 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            maxLength: 20,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Nama panggilan', counterText: ''),
          ),
          const SizedBox(height: 16),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Sapaan di beranda'),
              subtitle: Text(preview, style: TextStyle(color: Glass.white(0.75))),
              value: _greet,
              onChanged: (v) => setState(() => _greet = v),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 14, color: Glass.white(0.72)),
              const SizedBox(width: 8),
              Text('Profil hanya tersimpan di HP ini.',
                  style: TextStyle(fontSize: 12, color: Glass.white(0.72))),
            ],
          ),
        ],
      ),
    );
  }
}
