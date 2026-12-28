import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/models/enums.dart';
import 'package:itops_mobile/screens/help/help_topics.dart';

import '../../fakes/pump_app.dart';
import '../../fakes/sample_user.dart';
import '../../fakes/screen_helpers.dart';

/// docs/modules/design-system.md "32. Yardım" tablosundan elle yazıldı.
const _common = [
  'Hesabım neden kilitlendi?',
  'Neden yeniden giriş yapmam istendi?',
  'Parolamı nasıl değiştiririm?',
  'Koyu temayı nasıl açarım?',
  'Adım, unvanım veya birimim yanlış, nasıl düzeltilir?',
  'Uygulama neden geç açılıyor?',
  'Etiket okunmuyor, ne yapmalıyım?',
];
const _delivery = 'Teslim onayı ne işe yarar?';
const _assigning = [
  'Bir cihazı neden zimmetleyemiyorum?',
  'Bakımdaki cihazı neden devredemiyorum?',
];
const _maintenance = [
  'Bakımı neden tamamlayamıyorum?',
  'Tamamlanan bakımın maliyetini nasıl düzeltirim?',
  'Bakımı iptal edince cihaz neden Müsait oldu?',
  'Geciken bakım ile süresi geçen bakım neden farklı?',
];
const _tickets = [
  'Talebimin durumunu nereden izlerim?',
  'Çözülen veya kapatılan talep yeniden açılır mı?',
];
const _reminder = 'Sildiğim hatırlatma neden yeniden geldi?';
const _staff = [
  'Cihazın durumunu neden değiştiremiyorum?',
  'Cihazın konumunu kim değiştirir?',
];
// Adım 13: user-role-management.md ve administration.md "Yardım".
const _accounts = [
  'Başvuruyu yanlışlıkla reddettim, ne yapmalıyım?',
  'Kapalı hesabı neden açamıyorum?',
  'Kendi rolümü neden değiştiremiyorum?',
  'Parolasını unutan birine nasıl yardım ederim?',
];
const _categoryType = 'Kategorinin türünü neden değiştiremiyorum?';
const _expected = {
  'ADMIN': [
    ..._common,
    ..._staff,
    _delivery,
    ..._assigning,
    ..._maintenance,
    'Maliyet raporuna hangi tutarlar girer?',
    ..._tickets,
    _reminder,
    'Talebi neden kendime atayamıyorum?',
    ..._accounts,
    _categoryType,
    'Departmanı neden pasife alamıyorum?',
    'Denetim kaydında hangi işlemler görünmez?',
  ],
  'IT_STAFF': [
    ..._common,
    ..._staff,
    _delivery,
    ..._assigning,
    ..._maintenance,
    ..._tickets,
    _reminder,
    _categoryType,
  ],
  'EMPLOYEE': [
    ..._common,
    'Bir cihaz listemde neden yok?',
    _delivery,
    'Bana ait olmayan bir cihaz üzerimde görünüyor, ne yapmalıyım?',
    ..._tickets,
    'Talep açarken önceliği neden seçemiyorum?',
    'Bildirimdeki cihaz neden açılmıyor?',
  ],
};

/// T13: Yardım (FR-69, AC-25). Zimmet soruları: assignments.md T18.
void main() {
  Future<AppHarness> openHelp(
    WidgetTester tester, {
    String role = 'EMPLOYEE',
    Size size = const Size(400, 900),
    double textScale = 1,
  }) async {
    setScreen(tester, size, textScale: textScale);
    final app = AppHarness(token: 't');
    app.repo.onFetchMe = () async => sampleUser(role: role);
    await app.pump(tester);
    await tapAndSettle(tester, find.text('Diğer'));
    await tapAndSettle(tester, find.text('Yardım'));
    return app;
  }

  _expected.forEach((role, questions) {
    testWidgets('$role yalnızca kendi sorularını görür', (tester) async {
      final app = await openHelp(tester, role: role);
      final sent = app.requests.length;
      final tiles = tester.widgetList<ExpansionTile>(
        find.byType(ExpansionTile),
      );
      expect([for (final t in tiles) (t.title as Text).data], questions);

      await tapAndSettle(tester, find.text(questions.first));
      expect(find.textContaining('15 dakika kilitlenir'), findsOneWidget);
      expect(app.requests, hasLength(sent), reason: 'istek göndermez');
    });
  });

  testWidgets('arama, sonuç yok ve temizleme', (tester) async {
    await openHelp(tester);
    await tester.enterText(find.byType(TextField), 'etıket');
    await tester.pumpAndSettle();
    expect(find.byType(ExpansionTile), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'konumunu kim');
    await tester.pumpAndSettle();
    expect(find.text('Bu konuda bir soru yok'), findsOneWidget);
    await tapAndSettle(tester, find.text('Aramayı temizle'));
    expect(
      find.byType(ExpansionTile),
      findsNWidgets(_expected["EMPLOYEE"]!.length),
    );
  });

  test('arama Türkçe harf ve büyük-küçük harf farkına bakmaz', () {
    for (final query in ['KİLİTLENDİ', 'kilitlendi', ' Kılıtlendı ']) {
      expect(
        searchHelp(UserRole.employee, query).single.question,
        'Hesabım neden kilitlendi?',
      );
    }
  });

  for (final size in checkedSizes) {
    testWidgets('T16 ${size.width.toInt()} dp, %130 yazı: taşma yok', (
      tester,
    ) async {
      await openHelp(tester, size: size, textScale: 1.3);
      await tapAndSettle(tester, find.byType(ExpansionTile).first);
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
