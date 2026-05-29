import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/app/controllers/controller.dart';

class ProfileController extends Controller {
  static const _nicknameKey = 'user_nickname';
  static const _avatarKey = 'user_avatar_path';

  final ImagePicker _picker = ImagePicker();

  String _nickname = '';
  String? _avatarPath;

  String get nickname => _nickname;
  String? get avatarPath => _avatarPath;

  @override
  construct(BuildContext context) async {
    super.construct(context);
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _nickname = prefs.getString(_nicknameKey) ?? '';
    _avatarPath = prefs.getString(_avatarKey);
  }

  Future<String?> pickAvatar(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 90,
    );
    if (picked == null) return null;

    final appDir = await getApplicationDocumentsDirectory();
    final fileName = 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final savedPath = path.join(appDir.path, 'profile', fileName);
    await Directory(path.dirname(savedPath)).create(recursive: true);
    await File(picked.path).copy(savedPath);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_avatarKey, savedPath);
    _avatarPath = savedPath;
    return savedPath;
  }

  Future<bool> saveNickname(String nickname) async {
    final trimmed = nickname.trim();
    if (trimmed.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nicknameKey, trimmed);
    _nickname = trimmed;
    return true;
  }
}
