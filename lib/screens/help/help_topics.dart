import '../../models/enums.dart';

/// Yardım'daki bir soru. Yalnızca çalışan özellikler anlatılır; her modül kendi sorusunu ekler.
class HelpTopic {
  const HelpTopic({
    required this.question,
    required this.answer,
    this.roles = _everyone,
  });

  final String question;
  final String answer;
  final Set<UserRole> roles;
}

const _everyone = {UserRole.admin, UserRole.itStaff, UserRole.employee};
const _staff = {UserRole.admin, UserRole.itStaff};

const helpTopics = [
  HelpTopic(
    question: 'Hesabım neden kilitlendi?',
    answer:
        'Parola 5 kez hatalı girilince hesap 15 dakika kilitlenir. Bu sürede '
        'doğru parola da kabul edilmez. 15 dakika sonra yeniden deneyin.',
  ),
  HelpTopic(
    question: 'Neden yeniden giriş yapmam istendi?',
    answer:
        'Güvenlik için oturum 8 saat sürer. Süre dolunca giriş ekranı açılır.',
  ),
  HelpTopic(
    question: 'Parolamı nasıl değiştiririm?',
    answer: '"Diğer" sayfasında "Parolamı değiştir" düğmesine dokunun.',
  ),
  HelpTopic(
    question: 'Uygulama neden geç açılıyor?',
    answer:
        'Sunucu bir süre kullanılmayınca uyku durumuna geçer. İlk açılışta '
        'uyanması bir dakikayı bulabilir; sonraki işlemler hızlıdır.',
  ),
  HelpTopic(
    question: 'Etiket okunmuyor, ne yapmalıyım?',
    answer:
        'Okutma ekranında demirbaş numarasını elle yazabilirsiniz. Numara '
        'cihazın etiketinde yazar.',
  ),
  HelpTopic(
    question: 'Bir cihaz listemde neden yok?',
    answer:
        'Listenizde yalnızca size zimmetli cihazlar görünür. Kullandığınız '
        'bir cihaz eksikse BT ekibine bildirin.',
    roles: {UserRole.employee},
  ),
  HelpTopic(
    question: 'Cihazın durumunu neden değiştiremiyorum?',
    answer:
        'Zimmetli, bakımda ve emekli cihazların durumu elle değiştirilemez. '
        'Zimmetli cihazda iade alınınca, bakımdaki cihazda bakım kaydı '
        'kapatılınca durum kendiliğinden değişir.',
    roles: _staff,
  ),
  HelpTopic(
    question: 'Cihazın konumunu kim değiştirir?',
    answer: 'Konumu yalnızca yönetici değiştirebilir.',
    roles: _staff,
  ),
  HelpTopic(
    question: 'Talebimin durumunu nereden izlerim?',
    answer:
        'Talepler sekmesinde talebe dokunun. Durum geçmişi, yorumlar ve çözüm '
        'açıklaması orada görünür.',
  ),
  HelpTopic(
    question: 'Çözülen veya kapatılan talep yeniden açılır mı?',
    answer:
        'Hayır. Çözülen talebe yorum yazabilirsiniz; kapatılan talebe yorum da '
        'yazılamaz. Sorun sürüyorsa yeni bir talep açın.',
  ),
  HelpTopic(
    question: 'Talep açarken önceliği neden seçemiyorum?',
    answer:
        'Önceliği, bütün talepleri birlikte gören BT ekibi belirler. Sorunun '
        'işinizi nasıl etkilediğini açıklamaya yazın.',
    roles: {UserRole.employee},
  ),
  HelpTopic(
    question: 'Talebi neden kendime atayamıyorum?',
    answer:
        'Talepler yalnızca BT personeline atanır. Yönetici talebi atar, '
        'önceliğini ve durumunu değiştirir.',
    roles: {UserRole.admin},
  ),
];

/// Rolün sorularından aranan metni içerenler.
List<HelpTopic> searchHelp(UserRole role, String query) {
  final wanted = _fold(query.trim());
  return [
    for (final topic in helpTopics)
      if (topic.roles.contains(role) &&
          _fold('${topic.question} ${topic.answer}').contains(wanted))
        topic,
  ];
}

/// Büyük-küçük harf ve Türkçe harf farkını kaldırır: "OTURUM", "sifre", "ŞİFRE".
String _fold(String text) {
  const plain = {
    'ı': 'i', 'I': 'i', 'İ': 'i', 'ş': 's', 'Ş': 's', 'ğ': 'g', 'Ğ': 'g', //
    'ü': 'u', 'Ü': 'u', 'ö': 'o', 'Ö': 'o', 'ç': 'c', 'Ç': 'c',
  };
  return text.split('').map((c) => plain[c] ?? c).join().toLowerCase();
}
