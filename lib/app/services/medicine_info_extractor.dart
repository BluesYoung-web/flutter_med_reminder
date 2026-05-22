class ExtractedInfo {
  String? name;
  String? dosage;
  int? frequency;

  ExtractedInfo({this.name, this.dosage, this.frequency});
}

class MedicineInfoExtractor {
  static final RegExp _specRegExp = RegExp(
    r'(\d+(?:\.\d+)?)\s*(mg|g|ml|毫克|克|毫升|片|粒|支|瓶|盒|包|袋| capsules?|tablets?)(?:\s*[xX×]\s*(\d+))?',
    caseSensitive: false,
  );

  static final RegExp _frequencyRegExp = RegExp(
    r'(?:每日|每天|一日|每次|口服)\s*(\d+)\s*次|(\d+)\s*次\s*(?:每日|每天|一日|/日)',
    caseSensitive: false,
  );

  static final RegExp _nameRegExp = RegExp(
    r'^[^0-9\s][一-龥a-zA-Z]+(?:片|胶囊|颗粒|口服液|丸|散|贴|喷剂|注射液|肠溶片|缓释片|控释片)?$',
  );

  static final List<String> _excludeKeywords = [
    '国药准字',
    '批准文号',
    '生产企业',
    '生产地址',
    '有效期',
    '贮藏',
    '规格',
    '用法用量',
    '不良反应',
    '禁忌',
    '注意事项',
    '药物相互作用',
    '药理毒理',
    '药代动力学',
    '执行标准',
    '说明书',
    'OTC',
    'Rx',
    '外用',
    '内服',
    '请仔细阅读',
    '本品为',
    '成分',
    '性状',
    '适应症',
    '功能主治',
  ];

  static ExtractedInfo extract(String rawText) {
    final lines = rawText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final info = ExtractedInfo();

    // 提取规格
    for (final line in lines) {
      final match = _specRegExp.firstMatch(line);
      if (match != null) {
        info.dosage = match.group(0);
        break;
      }
    }

    // 提取频次
    for (final line in lines) {
      final match = _frequencyRegExp.firstMatch(line);
      if (match != null) {
        final freqStr = match.group(1) ?? match.group(2);
        if (freqStr != null) {
          info.frequency = int.tryParse(freqStr);
          break;
        }
      }
    }

    // 提取药品名称
    info.name = _extractName(lines);

    return info;
  }

  static String? _extractName(List<String> lines) {
    // 策略1：匹配药品名称模式（中文+可选剂型后缀）
    for (final line in lines) {
      if (_nameRegExp.hasMatch(line) && !_containsExcludeKeyword(line)) {
        return line;
      }
    }

    // 策略2：取最长的不含数字的中文文本行（排除关键词）
    String? bestCandidate;
    int maxLen = 0;
    for (final line in lines) {
      if (_containsExcludeKeyword(line)) continue;
      if (line.length > maxLen && _isMostlyChinese(line)) {
        maxLen = line.length;
        bestCandidate = line;
      }
    }

    return bestCandidate;
  }

  static bool _containsExcludeKeyword(String line) {
    for (final keyword in _excludeKeywords) {
      if (line.contains(keyword)) return true;
    }
    return false;
  }

  static bool _isMostlyChinese(String line) {
    final chineseCount = RegExp(r'[一-龥]').allMatches(line).length;
    return chineseCount >= line.length * 0.5;
  }
}
