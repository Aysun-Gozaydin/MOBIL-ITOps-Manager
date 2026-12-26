import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Üst başlık çubuğu olmayan sayfa. Adı ekranda yazmaz ama ekran okuyucu sayfa açılınca okur.
/// Durum çubuğunun simgelerini de temaya göre seçer; normalde bunu başlık çubuğu yapar.
class TitlelessPage extends StatelessWidget {
  const TitlelessPage({super.key, required this.name, required this.child});

  final String name;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: Theme.of(context).brightness == Brightness.light
        ? SystemUiOverlayStyle.dark
        : SystemUiOverlayStyle.light,
    child: Semantics(
      label: name,
      namesRoute: true,
      explicitChildNodes: true,
      child: SafeArea(child: child),
    ),
  );
}
