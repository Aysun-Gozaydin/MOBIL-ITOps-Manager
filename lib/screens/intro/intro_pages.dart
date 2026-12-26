import '../../core/app_colors.dart';
import '../../widgets/app_illustration.dart';

/// Tanıtımın bir sayfası. Metinler arayüz metnidir; örnek kayıt veya sayı içermez (R09).
class IntroPage {
  const IntroPage({
    required this.title,
    required this.body,
    required this.illustration,
    this.module = AppModule.general,
  });

  final String title;
  final String body;
  final IllustrationKind illustration;
  final AppModule module;
}

const introPages = [
  IntroPage(
    title: 'Cihazlarınız elinizin altında',
    body:
        'Üzerinize kayıtlı cihazları görün, etiketini okutup ayrıntısına '
        'ulaşın.',
    illustration: IllustrationKind.introAssets,
    module: AppModule.assets,
  ),
  IntroPage(
    title: 'Sorun mu var? Talep açın',
    body: 'Destek talebi oluşturun, durumunu ve yanıtları buradan izleyin.',
    illustration: IllustrationKind.introTickets,
    module: AppModule.tickets,
  ),
  IntroPage(
    title: 'Rolünüze göre çalışır',
    body:
        'Çalışan, BT personeli ve yönetici yalnızca kendi işine ait bölümleri '
        'görür.',
    illustration: IllustrationKind.introRoles,
  ),
];
