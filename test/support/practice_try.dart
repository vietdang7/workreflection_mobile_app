import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Kể một dòng rồi chọn "Có ích" trên tấm "Ghi nhận lần thử".
Future<void> fillPracticeTry(
  WidgetTester tester, {
  String note = 'Mình hỏi lại phạm vi',
}) async {
  await tester.enterText(find.byKey(const Key('wr_practice_try_field')), note);
  await tester.pump();
  await tester.tap(find.byKey(const Key('wr_practice_try_0')));
}
