/// المختبر الافتراضي: تجارب علوم تفاعلية تعمل بلا نت — ميزة `lab` يفعّلها المطور لكل مدرسة.
///
/// المختبر موقعٌ مبنيّ داخل التطبيق (`android/app/src/main/assets/lab`) تعرضه
/// `LabActivity.kt` بملء الشاشة. تحديثه: `Docs/lab.md`.
library;

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'features.dart';

const _channel = MethodChannel('center/lab');

/// الجهاز نفسه لا `defaultTargetPlatform`: الاختبارات تعدّ نفسها أندرويد.
bool get labSupported => !kIsWeb && Platform.isAndroid;

/// تظهر بطاقة المختبر: الميزة مفعّلة لمدرسة الطالب، والداخل طالب لا ولي أمره.
bool labEnabled(Object? rawFeatures, {required bool isParent}) =>
    !isParent && resolveFeatures(rawFeatures)['lab'] == true;

/// يفتح المختبر. الرقم والاسم الأول لبنفوش وحده، ولا يغادران الجهاز.
Future<bool> openLab({required String studentId, required String studentName}) async {
  try {
    return await _channel.invokeMethod<bool>('open', {
          'student': studentId,
          'name': studentName.trim().split(RegExp(r'\s+')).first,
        }) ==
        true;
  } catch (_) {
    return false;
  }
}
