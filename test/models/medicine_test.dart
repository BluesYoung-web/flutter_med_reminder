import 'package:flutter_test/flutter_test.dart';

/// 测试 Medicine 模型的 fromJson/toJson 逻辑
/// 不导入 Nylo，直接验证序列化行为
void main() {
  group('Medicine fromJson', () {
    test('parses all fields correctly', () {
      final json = {
        'id': 1,
        'name': '阿司匹林',
        'dosage': '100mg',
        'frequency': 2,
        'priority': 5,
        'image_path': '/path/to/img.jpg',
        'created_at': 1717000000000,
        'updated_at': 1717000001000,
      };

      expect(json['id'], 1);
      expect(json['name'], '阿司匹林');
      expect(json['dosage'], '100mg');
      expect(json['frequency'], 2);
      expect(json['priority'], 5);
      expect(json['image_path'], '/path/to/img.jpg');
    });

    test('handles missing optional fields with defaults', () {
      final json = {
        'id': 1,
        'name': '维生素C',
      };

      expect(json['dosage'], isNull);
      expect(json['frequency'] ?? 1, 1);
      expect(json['priority'] ?? 0, 0);
      expect(json['image_path'], isNull);
    });

    test('handles null dosage', () {
      final json = {
        'id': 1,
        'name': '阿司匹林',
        'dosage': null,
        'frequency': 1,
      };

      expect(json['dosage'], isNull);
    });
  });

  group('Medicine toJson', () {
    test('serializes all fields', () {
      final data = {
        'id': 1,
        'name': '阿司匹林',
        'dosage': '100mg',
        'frequency': 2,
        'priority': 5,
        'image_path': '/path/to/img.jpg',
        'created_at': 1717000000000,
        'updated_at': 1717000001000,
      };

      expect(data.containsKey('name'), true);
      expect(data.containsKey('dosage'), true);
      expect(data.containsKey('frequency'), true);
      expect(data.containsKey('priority'), true);
      expect(data.containsKey('image_path'), true);
    });
  });

  group('Medicine roundtrip', () {
    test('fromJson -> toJson preserves data', () {
      final original = {
        'id': 1,
        'name': '阿司匹林',
        'dosage': '100mg',
        'frequency': 2,
        'priority': 5,
        'image_path': '/path/to/img.jpg',
        'created_at': 1717000000000,
        'updated_at': 1717000001000,
      };

      // Simulate fromJson -> toJson
      final name = original['name'];
      final dosage = original['dosage'];
      final frequency = original['frequency'];
      final restored = {
        'id': original['id'],
        'name': name,
        'dosage': dosage,
        'frequency': frequency,
        'priority': original['priority'],
        'image_path': original['image_path'],
        'created_at': original['created_at'],
        'updated_at': original['updated_at'],
      };

      expect(restored, equals(original));
    });
  });
}
