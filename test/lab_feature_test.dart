import 'package:center_mobile/data/features.dart';
import 'package:center_mobile/data/lab.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('المختبر مطفأ افتراضياً', () {
    expect(labEnabled(null, isParent: false), isFalse);
    expect(labEnabled(const <String, dynamic>{}, isParent: false), isFalse);
  });

  test('يظهر للطالب وحده حين تُفعَّل الميزة', () {
    expect(labEnabled({'lab': true}, isParent: false), isTrue);
    expect(labEnabled({'lab': true}, isParent: true), isFalse);
  });

  test('ينطفئ مع بوابة الطالب', () {
    expect(labEnabled({'lab': true, 'portal.student': false}, isParent: false), isFalse);
  });

  test('يفعّله المطور وحده', () {
    expect(featureKeys, contains('lab'));
    expect(developerOnlyFeatures, contains('lab'));
  });

  test('كل مفتاح له تعريفه', () {
    for (final key in featureKeys) {
      expect(features[key], isNotNull, reason: key);
    }
  });
}
