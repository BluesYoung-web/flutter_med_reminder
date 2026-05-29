import '/app/controllers/controller.dart';
import 'package:flutter/material.dart';
import 'package:nylo_framework/theme/helper/ny_theme.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'dart:convert';
import '/app/services/database_service.dart';
import '/app/services/data_export_service.dart';

class SettingsController extends Controller {
  
  @override
  construct(BuildContext context) async {
    super.construct(context);
  }

  /// 即时切换主题
  void applyTheme(BuildContext context, String mode) {
    if (mode == 'dark') {
      NyTheme.set(context, id: 'dark_theme');
    } else if (mode == 'light') {
      NyTheme.set(context, id: 'light_theme');
    } else {
      final isDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
      NyTheme.set(context, id: isDark ? 'dark_theme' : 'light_theme');
    }
  }

  /// 导出数据并分享
  Future<void> exportData(String mode) async {
    try {
      // 获取所有药品
      final db = await DatabaseService.database;
      final medicines = await db.query('medicines');
      
      List<Map<String, dynamic>>? schedules;
      List<Map<String, dynamic>>? history;
      
      if (mode == 'full') {
        schedules = await db.query('schedules');
        history = await db.query('history');
      }
      
      final exportMap = DataExportService.export(
        mode: mode,
        medicines: medicines,
        schedules: schedules,
        history: history,
      );
      
      final jsonStr = const JsonEncoder.withIndent('  ').convert(exportMap);
      
      // 写入临时文件
      final tempDir = await Directory.systemTemp.createTemp('med_export_');
      final fileName = 'med_backup_${DateTime.now().millisecondsSinceEpoch}.json';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsString(jsonStr);
      
      // 分享文件
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: '康服药数据备份',
          text: '模式: ${mode == "full" ? "全量备份" : "仅药品"}',
        ),
      );
    } catch (e) {
      rethrow;
    }
  }

  /// 导入数据
  Future<ImportResult?> importData() async {
    try {
      final pickedFile = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      
      if (pickedFile == null) return null;
      
      final file = File(pickedFile.path!);
      final jsonStr = await file.readAsString();
      
      final importResult = DataExportService.import(jsonStr);
      return importResult;
    } catch (e) {
      rethrow;
    }
  }

  /// 执行导入（覆盖现有数据）
  Future<void> performImport(ImportResult importResult) async {
    final db = await DatabaseService.database;
    
    await db.transaction((txn) async {
      // 清空现有数据（按外键顺序）
      await txn.delete('history');
      await txn.delete('schedules');
      await txn.delete('medicines');
      
      // 插入药品
      for (final medicine in importResult.medicines) {
        await txn.insert('medicines', medicine);
      }
      
      // 插入日程
      for (final schedule in importResult.schedules) {
        await txn.insert('schedules', schedule);
      }
      
      // 插入历史
      for (final history in importResult.history) {
        await txn.insert('history', history);
      }
    });
  }
}
