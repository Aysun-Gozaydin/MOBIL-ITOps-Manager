import '../../core/text_search.dart';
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
    answer:
        '"Diğer" sayfasından Profil\'i açın ve "Parolamı değiştir" düğmesine '
        'dokunun.',
  ),
  HelpTopic(
    question: 'Koyu temayı nasıl açarım?',
    answer:
        '"Diğer" sayfasından Ayarlar\'ı açın ve "Koyu"yu seçin. "Sistem" '
        'seçiliyken uygulama telefonunuzun ayarını izler.',
  ),
  HelpTopic(
    question: 'Adım, unvanım veya birimim yanlış, nasıl düzeltilir?',
    answer:
        'Bu bilgileri yalnızca yönetici değiştirir; yöneticinize bildirin. '
        'Telefon numaranızı Profil ekranından kendiniz güncelleyebilirsiniz.',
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
    question: 'Teslim onayı ne işe yarar?',
    answer:
        'Cihazı gerçekten aldığınızı kayda geçirir. Zimmetin detayında '
        '"Teslim aldım" düğmesine dokunun. Onayı yalnızca cihazı alan kişi '
        'verir ve onay geri alınamaz.',
  ),
  HelpTopic(
    question: 'Bana ait olmayan bir cihaz üzerimde görünüyor, ne yapmalıyım?',
    answer:
        'Teslim onayı vermeyin ve bir talep açın. BT ekibi zimmeti düzeltir.',
    roles: {UserRole.employee},
  ),
  HelpTopic(
    question: 'Bir cihazı neden zimmetleyemiyorum?',
    answer:
        'Yalnızca "Müsait" cihaz zimmetlenir. Bir departmanın ortak '
        'kullandığı cihaz kişiye zimmetlenemez; listede pasif görünür.',
    roles: _staff,
  ),
  HelpTopic(
    question: 'Bakımdaki cihazı neden devredemiyorum?',
    answer:
        'Devir yalnızca "Zimmetli" cihazda yapılır. Bakım bitince cihaz '
        'yeniden "Zimmetli" olur ve devredilebilir. İade her zaman '
        'alınabilir.',
    roles: _staff,
  ),
  HelpTopic(
    question: 'Bakımı neden tamamlayamıyorum?',
    answer:
        'Planlanmış bakım doğrudan tamamlanamaz, önce başlatın. Tamamlanan '
        'veya iptal edilen bakım ise bir daha değişmez.',
    roles: _staff,
  ),
  HelpTopic(
    question: 'Tamamlanan bakımın maliyetini nasıl düzeltirim?',
    answer:
        'Tamamlanan veya iptal edilen bakım değiştirilemez. Maliyeti ve diğer '
        'bilgileri tamamlamadan önce girin.',
    roles: _staff,
  ),
  HelpTopic(
    question: 'Bakımı iptal edince cihaz neden Müsait oldu?',
    answer:
        'Süren bakım iptal edilince cihaz bakımdan çıkar: zimmetliyse '
        '"Zimmetli", değilse "Müsait" olur. Cihaz hâlâ bozuksa durumunu '
        '"Arızalı" yapın.',
    roles: _staff,
  ),
  HelpTopic(
    question: 'Geciken bakım ile süresi geçen bakım neden farklı?',
    answer:
        '"Geciken", planlanmış ama tarihi geçmiş bakımdır. "Süresi geçti", '
        'kategorisinin bakım aralığı dolmuş cihazdır; henüz planı olmayabilir.',
    roles: _staff,
  ),
  HelpTopic(
    question: 'Maliyet raporuna hangi tutarlar girer?',
    answer:
        'Tamamlanmış ve garanti kapsamında olmayan bakımlar ile ücretli servis '
        'kayıtları. Emekli cihazlar da sayılır.',
    roles: {UserRole.admin},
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
    question: 'Bildirimdeki cihaz neden açılmıyor?',
    answer:
        'Cihaz artık size zimmetli değildir. Cihazı iade ettiğinizde eski '
        'bildirimi listenizde kalır, ama ayrıntısını göremezsiniz.',
    roles: {UserRole.employee},
  ),
  HelpTopic(
    question: 'Sildiğim hatırlatma neden yeniden geldi?',
    answer:
        'Bakım yapılmadıysa veya garanti hâlâ bitmek üzereyse hatırlatma '
        'yeniden oluşturulur.',
    roles: _staff,
  ),
  HelpTopic(
    question: 'Talebi neden kendime atayamıyorum?',
    answer:
        'Talepler yalnızca BT personeline atanır. Yönetici talebi atar, '
        'önceliğini ve durumunu değiştirir.',
    roles: {UserRole.admin},
  ),
  HelpTopic(
    question: 'Başvuruyu yanlışlıkla reddettim, ne yapmalıyım?',
    answer:
        'Kullanıcılar listesinde "Reddedildi" durumundaki hesabı bulun ve '
        '"Hesabı aç" düğmesine dokunun. Kişi yeniden başvurmadan giriş '
        'yapabilir.',
    roles: {UserRole.admin},
  ),
  HelpTopic(
    question: 'Kapalı hesabı neden açamıyorum?',
    answer:
        'Çalışan kaydı pasif olan kişinin hesabı açılamaz. Hesabın detayında '
        'nedeni yazar.',
    roles: {UserRole.admin},
  ),
  HelpTopic(
    question: 'Kendi rolümü neden değiştiremiyorum?',
    answer:
        'Kendi rolünüzü değiştiremez ve kendi hesabınızı kapatamazsınız. Bunu '
        'başka bir yönetici yapabilir.',
    roles: {UserRole.admin},
  ),
  HelpTopic(
    question: 'Parolasını unutan birine nasıl yardım ederim?',
    answer:
        'Uygulamada parola sıfırlama yoktur. Kişi parolasını hatırlıyor ama '
        'hesabı kilitlendiyse 15 dakika sonra yeniden deneyebilir.',
    roles: {UserRole.admin},
  ),
  HelpTopic(
    question: 'Kategorinin türünü neden değiştiremiyorum?',
    answer:
        'Cihazı olan kategorinin teknik özellik türü değişmez; emekli '
        'cihazlar da sayılır. Farklı bir tür için yeni kategori ekleyin.',
    roles: _staff,
  ),
  HelpTopic(
    question: 'Departmanı neden pasife alamıyorum?',
    answer:
        'Aktif çalışanı olan departman pasife alınamaz. Kaç çalışanı olduğu '
        'departmanın sayfasında yazar.',
    roles: {UserRole.admin},
  ),
  HelpTopic(
    question: 'Denetim kaydında hangi işlemler görünmez?',
    answer:
        'Departman, çalışan ve parola değişiklikleri ile kayıt başvuruları '
        'denetim kaydına yazılmaz.',
    roles: {UserRole.admin},
  ),
];

/// Rolün sorularından aranan metni içerenler.
List<HelpTopic> searchHelp(UserRole role, String query) {
  final wanted = foldForSearch(query.trim());
  return [
    for (final topic in helpTopics)
      if (topic.roles.contains(role) &&
          foldForSearch('${topic.question} ${topic.answer}').contains(wanted))
        topic,
  ];
}
