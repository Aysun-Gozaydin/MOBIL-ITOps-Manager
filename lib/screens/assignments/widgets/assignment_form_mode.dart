import '../../../models/assignment.dart';

/// Formun üç kipi ve sabit metinleri.
enum AssignmentFormMode {
  assign(
    title: 'Yeni zimmet',
    button: 'Zimmetle',
    warning: 'Çalışana bildirim gider ve teslim onayı beklenir.',
  ),
  giveBack(
    title: 'Cihaz iadesi',
    button: 'İade al',
    warning: 'İade edilen kayıt bir daha değiştirilemez.',
  ),
  transfer(
    title: 'Cihaz devri',
    button: 'Devret',
    warning: 'Eski zimmet kapanır, yeni sahibinden teslim onayı beklenir.',
  );

  const AssignmentFormMode({
    required this.title,
    required this.button,
    required this.warning,
  });

  final String title;
  final String button;
  final String warning;

  /// [saved] sunucunun döndürdüğü kayıttır. İadede cihazın durumu isteğe göre değil cevaba göre
  /// yazılır: backend "Arızalı" isteğini atlayabilir (iş kuralı 6).
  String successMessage(Assignment saved) => switch (this) {
    assign => 'Zimmet oluşturuldu: ${saved.assetTag}',
    giveBack => 'İade alındı. Cihaz: ${saved.assetStatus.label}',
    transfer => 'Cihaz devredildi',
  };
}

/// İade ve devir formunun, kendisini açan ekrana döndürdüğü sonuç. Vazgeçilirse null döner.
class AssignmentFormResult {
  /// İade edilen kayıt ya da devirde yeni sahibinin **yeni** zimmeti.
  const AssignmentFormResult.saved(Assignment this.assignment);

  /// Kayıt bu sırada değişmiş; açan ekran kendini yeniler.
  const AssignmentFormResult.outdated() : assignment = null;

  final Assignment? assignment;
}
