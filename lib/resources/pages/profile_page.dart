import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/app/controllers/profile_controller.dart';
import '/app/services/permission_service.dart';
import '/bootstrap/extensions.dart';
import '/resources/themes/app_colors.dart';

class ProfilePage extends NyStatefulWidget<ProfileController> {
  static RouteView path = ("/profile", (_) => ProfilePage());

  ProfilePage({super.key}) : super(child: () => _ProfilePageState());
}

class _ProfilePageState extends NyPage<ProfilePage> {
  ProfileController get controller => widget.controller;

  final TextEditingController _nameController = TextEditingController();

  @override
  bool get stateManaged => true;

  @override
  get init => () async {
    await controller.load();
    _nameController.text = controller.nickname;
    setState(() {});
  };

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget view(BuildContext context) {
    return Scaffold(
      backgroundColor: context.color.general.background,
      appBar: AppBar(
        backgroundColor: context.color.general.background,
        foregroundColor: context.color.general.content,
        title: const Text('个人信息').titleLarge(color: context.color.general.content),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 20),
            GestureDetector(
              onTap: _changeAvatar,
              child: Stack(
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: context.color.general.primaryAccent.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: _buildAvatar(context),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: context.color.general.primaryAccent,
                        shape: BoxShape.circle,
                        border: Border.all(color: context.color.general.background, width: 3),
                      ),
                      child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _changeAvatar,
              child: Text('更换头像', style: TextStyle(fontSize: 14, color: context.color.general.primaryAccent)),
            ),
            const SizedBox(height: 32),
            TextField(
              controller: _nameController,
              style: const TextStyle(fontSize: 17),
              decoration: InputDecoration(
                labelText: '昵称',
                labelStyle: TextStyle(color: context.color.muted),
                hintText: '请输入您的昵称',
                hintStyle: TextStyle(color: context.color.muted),
                filled: true,
                fillColor: context.color.general.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: context.color.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: context.color.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: context.color.general.primaryAccent, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.color.general.primaryAccent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('保存', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final path = controller.avatarPath;
    if (path != null && path.isNotEmpty && File(path).existsSync()) {
      return ClipOval(child: Image.file(File(path), fit: BoxFit.cover, width: 96, height: 96));
    }
    return Icon(Icons.person, size: 48, color: context.color.general.primaryAccent);
  }

  void _changeAvatar() {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.color.general.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.camera_alt, color: context.color.general.primaryAccent),
              title: const Text('拍照'),
              onTap: () async {
                Navigator.pop(ctx);
                final ok = await PermissionService.ensureCameraAccess(context);
                if (!ok || !mounted) return;
                await controller.pickAvatar(ImageSource.camera);
                if (mounted) setState(() {});
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library, color: context.color.general.primaryAccent),
              title: const Text('从相册选择'),
              onTap: () async {
                Navigator.pop(ctx);
                final ok = await PermissionService.ensurePhotosAccess(context);
                if (!ok || !mounted) return;
                await controller.pickAvatar(ImageSource.gallery);
                if (mounted) setState(() {});
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final ok = await controller.saveNickname(_nameController.text);
    if (!ok) {
      showToastWarning(description: '请输入昵称');
      return;
    }
    showToastSuccess(description: '保存成功');
    if (mounted) Navigator.pop(context, true);
  }
}
