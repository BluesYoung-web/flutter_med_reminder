import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_med_reminder/app/services/medicine_info_extractor.dart';

void main() {
  group('MedicineInfoExtractor', () {
    group('extract dosage', () {
      test('extracts dosage with mg unit', () {
        final info = MedicineInfoExtractor.extract('阿莫西林胶囊\n500mg');
        expect(info.dosage, isNotNull);
        expect(info.dosage, contains('500'));
        expect(info.dosage, contains('mg'));
      });

      test('extracts dosage with g unit', () {
        final info = MedicineInfoExtractor.extract('药品名\n0.5g');
        expect(info.dosage, isNotNull);
        expect(info.dosage, contains('0.5'));
      });

      test('extracts dosage with ml unit', () {
        final info = MedicineInfoExtractor.extract('口服液\n10ml');
        expect(info.dosage, isNotNull);
        expect(info.dosage, contains('10'));
      });

      test('extracts dosage with Chinese unit 毫克', () {
        final info = MedicineInfoExtractor.extract('药品\n250毫克');
        expect(info.dosage, isNotNull);
        expect(info.dosage, contains('250'));
      });

      test('extracts dosage with 片 unit', () {
        final info = MedicineInfoExtractor.extract('药品\n2片');
        expect(info.dosage, isNotNull);
        expect(info.dosage, contains('2'));
        expect(info.dosage, contains('片'));
      });
    });

    group('extract frequency', () {
      test('extracts frequency from 每日N次 pattern', () {
        final info = MedicineInfoExtractor.extract('阿莫西林\n每日3次');
        expect(info.frequency, 3);
      });

      test('extracts frequency from 每天N次 pattern', () {
        final info = MedicineInfoExtractor.extract('药品\n每天2次');
        expect(info.frequency, 2);
      });

      test('extracts frequency from 一日N次 pattern', () {
        final info = MedicineInfoExtractor.extract('药品\n一日1次');
        expect(info.frequency, 1);
      });

      test('extracts frequency from N次/日 pattern', () {
        final info = MedicineInfoExtractor.extract('药品\n3次/日');
        expect(info.frequency, 3);
      });
    });

    group('extract name', () {
      test('extracts Chinese medicine name with suffix', () {
        final info = MedicineInfoExtractor.extract('阿莫西林胶囊\n500mg\n每日3次');
        expect(info.name, isNotNull);
        expect(info.name, contains('阿莫西林'));
      });

      test('extracts name excluding keyword lines', () {
        final text = '国药准字H12345678\n用法用量\n阿莫西林胶囊\n500mg';
        final info = MedicineInfoExtractor.extract(text);
        expect(info.name, isNotNull);
        expect(info.name, isNot(contains('国药准字')));
      });
    });

    group('extract combined', () {
      test('extracts all info from realistic text', () {
        final text = '阿莫西林胶囊\n规格 500mg\n用法用量 口服\n每日3次\n国药准字H12345678';
        final info = MedicineInfoExtractor.extract(text);
        expect(info.name, isNotNull);
        expect(info.dosage, isNotNull);
        expect(info.frequency, 3);
      });

      test('returns nulls for empty text', () {
        final info = MedicineInfoExtractor.extract('');
        expect(info.name, isNull);
        expect(info.dosage, isNull);
        expect(info.frequency, isNull);
      });

      test('returns nulls for text with no relevant info', () {
        final info = MedicineInfoExtractor.extract('这是无关的文本\n没有药品信息');
        expect(info.dosage, isNull);
        expect(info.frequency, isNull);
      });
    });

    group('edge cases - empty and whitespace input', () {
      test('whitespace-only string returns nulls', () {
        final info = MedicineInfoExtractor.extract('   \n  \n   ');
        expect(info.name, isNull);
        expect(info.dosage, isNull);
        expect(info.frequency, isNull);
      });

      test('single newline returns nulls', () {
        final info = MedicineInfoExtractor.extract('\n');
        expect(info.name, isNull);
        expect(info.dosage, isNull);
        expect(info.frequency, isNull);
      });

      test('only tabs and spaces returns nulls', () {
        final info = MedicineInfoExtractor.extract('\t  \t');
        expect(info.name, isNull);
        expect(info.dosage, isNull);
        expect(info.frequency, isNull);
      });
    });

    group('edge cases - mixed language input', () {
      test('extracts dosage from mixed Chinese-English "500mg每日3次"', () {
        final info = MedicineInfoExtractor.extract('阿莫西林\n500mg每日3次');
        expect(info.dosage, isNotNull);
        expect(info.dosage, contains('500'));
      });

      test('extracts frequency from mixed "每日3次" on same line as dosage', () {
        final info = MedicineInfoExtractor.extract('布洛芬\n400mg每日3次');
        expect(info.frequency, 3);
      });

      test('mixed English medicine name with Chinese instructions', () {
        final info = MedicineInfoExtractor.extract('Aspirin\n500mg\n每日1次');
        expect(info.frequency, 1);
        expect(info.dosage, isNotNull);
      });
    });

    group('edge cases - special characters in names', () {
      test('medicine name with parentheses', () {
        final info = MedicineInfoExtractor.extract('阿莫西林(胶囊)\n500mg\n每日3次');
        expect(info.dosage, isNotNull);
        expect(info.frequency, 3);
      });

      test('medicine name with dash', () {
        final info = MedicineInfoExtractor.extract('感冒灵-颗粒\n10g\n每日2次');
        expect(info.dosage, isNotNull);
        expect(info.frequency, 2);
      });

      test('medicine name with dot', () {
        final info = MedicineInfoExtractor.extract('vit.c片\n100mg\n每日1次');
        expect(info.frequency, 1);
      });
    });

    group('edge cases - very long input', () {
      test('very long irrelevant text does not crash', () {
        final longText = List.filled(1000, '无关文本行').join('\n');
        final info = MedicineInfoExtractor.extract(longText);
        expect(info.dosage, isNull);
        expect(info.frequency, isNull);
      });

      test('very long text with info buried at the end', () {
        final prefix = List.filled(500, '无关行').join('\n');
        final text = '$prefix\n阿莫西林\n500mg\n每日3次';
        final info = MedicineInfoExtractor.extract(text);
        expect(info.dosage, isNotNull);
        expect(info.frequency, 3);
      });
    });

    group('edge cases - dosage boundary values', () {
      test('extracts zero dosage "0mg"', () {
        final info = MedicineInfoExtractor.extract('药品\n0mg');
        expect(info.dosage, isNotNull);
        expect(info.dosage, contains('0'));
      });

      test('extracts very large dosage "9999mg"', () {
        final info = MedicineInfoExtractor.extract('药品\n9999mg');
        expect(info.dosage, isNotNull);
        expect(info.dosage, contains('9999'));
      });

      test('extracts decimal dosage "0.25mg"', () {
        final info = MedicineInfoExtractor.extract('药品\n0.25mg');
        expect(info.dosage, isNotNull);
        expect(info.dosage, contains('0.25'));
      });
    });

    group('edge cases - frequency boundary values', () {
      test('extracts frequency 1 from 每日1次', () {
        final info = MedicineInfoExtractor.extract('药品\n每日1次');
        expect(info.frequency, 1);
      });

      test('extracts frequency 9 from 每日9次', () {
        final info = MedicineInfoExtractor.extract('药品\n每日9次');
        expect(info.frequency, 9);
      });

      test('no frequency when text has 次 but no number pattern', () {
        final info = MedicineInfoExtractor.extract('药品\n次');
        expect(info.frequency, isNull);
      });
    });
  });
}
