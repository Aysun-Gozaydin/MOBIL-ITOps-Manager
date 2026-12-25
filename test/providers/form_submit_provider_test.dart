import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';
import 'package:itops_mobile/providers/form_submit_provider.dart';

void main() {
  late FormSubmitProvider form;

  setUp(
    () => form = FormSubmitProvider(
      wakeNoticeAfter: const Duration(milliseconds: 30),
    ),
  );

  test('T11 gönderim sürerken ikinci çağrı yok sayılır (FR-01)', () async {
    final completer = Completer<void>();
    var calls = 0;
    Future<void> action() {
      calls++;
      return completer.future;
    }

    final first = form.submit(action);
    expect(form.isSubmitting, isTrue);
    expect(await form.submit(action), isFalse);
    completer.complete();
    expect(await first, isTrue);
    expect(calls, 1);
    expect(form.isSubmitting, isFalse);
  });

  test('uzun sürerse isWaking olur, bitince kalkar (FR-01)', () async {
    final completer = Completer<void>();
    final done = form.submit(() => completer.future);
    expect(form.isWaking, isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(form.isWaking, isTrue);
    completer.complete();
    await done;
    expect(form.isWaking, isFalse);
  });

  test('alan hataları okunur, temizlenir (NFR-03)', () async {
    const error = AppException(
      AppErrorType.validation,
      'x',
      fieldErrors: {'email': 'Geçerli bir e-posta girin'},
    );
    expect(await form.submit(() async => throw error), isFalse);
    expect(form.fieldError('email'), 'Geçerli bir e-posta girin');
    expect(form.fieldError('password'), isNull);
    form.clearError();
    expect(form.fieldError('email'), isNull);
  });

  test('beklenmeyen hata teknik ayrıntı göstermez (NFR-04)', () async {
    await form.submit(() async => throw StateError('gizli ayrıntı'));
    expect(form.error?.message, AppErrorMessages.server);
  });

  test('ekran kapandıktan sonra gelen cevap hata vermez', () async {
    final completer = Completer<void>();
    final done = form.submit(() => completer.future);
    form.dispose();
    completer.complete();
    expect(await done, isTrue);
  });
}
