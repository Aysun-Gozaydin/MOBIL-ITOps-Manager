import 'package:flutter/material.dart';

import '../core/app_exception.dart';
import '../core/app_haptics.dart';
import '../core/app_icons.dart';
import '../core/app_motion.dart';
import '../core/app_theme.dart';
import '../providers/form_submit_provider.dart';
import 'app_card.dart';
import 'centered_content.dart';
import 'drawn_check.dart';

/// Kaydırılabilir form gövdesi: klavye açılınca taşmaz, geniş ekranda ortalanır (docs/05).
class FormBody extends StatelessWidget {
  const FormBody({
    super.key,
    required this.children,
    this.maxWidth = AppSizes.maxFormWidth,
  });

  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        child: CenteredContent(
          maxWidth: maxWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSizes.lg,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// Formun alanlarını tutan kart.
class FormCard extends StatelessWidget {
  const FormCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Padding(
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.lg,
        children: children,
      ),
    ),
  );
}

/// Formun içinde duran bilgi veya hata kutusu.
class MessageBox extends StatelessWidget {
  const MessageBox({super.key, required this.message, this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = isError
        ? colors.onErrorContainer
        : colors.onSecondaryContainer;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSizes.lg),
        decoration: BoxDecoration(
          color: isError ? colors.errorContainer : colors.secondaryContainer,
          borderRadius: BorderRadius.circular(AppSizes.radius),
        ),
        child: Row(
          spacing: AppSizes.sm,
          children: [
            Icon(isError ? AppIcons.error : AppIcons.info, color: foreground),
            Expanded(
              child: Text(message, style: TextStyle(color: foreground)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Formun birincil düğmesi: gönderirken kilitli ve göstergeli; uzun sürerse uyanma mesajı çıkar.
class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.form,
    required this.label,
    required this.onPressed,
  });

  final FormSubmitProvider form;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.sm,
      children: [
        FilledButton(
          onPressed: form.isSubmitting ? null : onPressed,
          child: form.isSubmitting
              ? const SizedBox.square(
                  dimension: AppSizes.xl,
                  child: CircularProgressIndicator(
                    strokeWidth: AppSizes.stroke,
                  ),
                )
              : Text(label),
        ),
        if (form.isWaking)
          const Text(
            'Sunucu uyanıyor, bu bir dakika kadar sürebilir',
            textAlign: TextAlign.center,
          ),
      ],
    );
  }
}

/// Alanları doğrular ve klavyeyi kapatır. Hata varsa ilk hatalı alanı görünür yapar: gönder düğmesi
/// uzun formun en altındadır.
Future<bool> validateForm(
  BuildContext context,
  GlobalKey<FormState> formKey,
) async {
  final invalid = formKey.currentState!.validateGranularly();
  if (invalid.isEmpty) {
    FocusScope.of(context).unfocus();
    return true;
  }
  await Scrollable.ensureVisible(
    invalid.first.context,
    alignment: 0.2,
    duration: AppMotion.of(context, AppMotion.short),
  );
  return false;
}

/// Alanın altında gösterilemeyen form hatasını SnackBar ile gösterir.
void showFormError(BuildContext context, AppException? error) {
  if (error == null || error.fieldErrors.isNotEmpty) return;
  showMessage(context, error.message);
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Başarılı kayıt: çizilen onay işareti ve hafif titreşim. Ekranı bekletmez.
void showSuccessMessage(BuildContext context, String message) {
  AppHaptics.success();
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          spacing: AppSizes.lg,
          children: [
            const DrawnCheck(),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}

/// "Geri al" düğmeli mesaj. Yalnızca gerçekten geri alınabilen işlemde kullanılır
/// (docs/modules/design-system.md iş kuralı 4).
///
/// Dönen değer, mesaj ekrandan kalkınca tamamlanır.
Future<void> showUndoMessage(
  BuildContext context,
  String message, {
  required VoidCallback onUndo,
}) {
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  return messenger
      .showSnackBar(
        SnackBar(
          content: Text(message),
          duration: AppMotion.undoWindow,
          // Düğmeli mesaj varsayılan olarak kapanmaz; süre bitince kapansın.
          persist: false,
          action: SnackBarAction(
            label: 'Geri al',
            onPressed: () {
              AppHaptics.selection();
              onUndo();
            },
          ),
        ),
      )
      .closed;
}
