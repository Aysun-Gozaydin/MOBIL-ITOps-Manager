import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/app_exception.dart';
import '../../../core/app_theme.dart';
import '../../../core/validators.dart';
import '../../../widgets/app_sheet.dart';
import '../../../widgets/form_widgets.dart';

/// Panelin metinleri; çözme ve kapatma aynı paneli kullanır.
class TicketNoteTexts {
  const TicketNoteTexts({
    required this.title,
    required this.warning,
    required this.label,
    required this.emptyError,
    required this.button,
    this.isDestructive = false,
  });

  final String title;

  /// Geri alınamayan sonucu söyler; panel onay yerine geçer (NFR-08).
  final String warning;
  final String label;
  final String emptyError;
  final String button;
  final bool isDestructive;
}

/// Kapanan panelin sonucu. [error] doluysa işlem yapılamadı ve talep yenilenmeli.
class SheetResult {
  const SheetResult([this.error]);

  final AppException? error;
}

/// Açıklama yazılıp [submit] ile gönderilen panel (FR-36). Vazgeçilirse null döner.
/// Ağ hatasında açık kalır, yazılan kaybolmaz.
Future<SheetResult?> showTicketNoteSheet(
  BuildContext context, {
  required TicketNoteTexts texts,
  required int maxLength,
  required Future<AppException?> Function(String note) submit,
}) => showAppSheet<SheetResult>(
  context: context,
  title: texts.title,
  builder: (_) => _NoteForm(texts: texts, maxLength: maxLength, submit: submit),
);

class _NoteForm extends StatefulWidget {
  const _NoteForm({
    required this.texts,
    required this.maxLength,
    required this.submit,
  });

  final TicketNoteTexts texts;
  final int maxLength;
  final Future<AppException?> Function(String note) submit;

  @override
  State<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<_NoteForm> {
  final _note = TextEditingController();
  String? _fieldError;
  AppException? _error;
  bool _isSending = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final fieldError =
        Validators.required(_note.text, widget.texts.emptyError) ??
        Validators.maxLength(
          _note.text,
          widget.maxLength,
          'Açıklama en fazla ${widget.maxLength} karakter',
        );
    setState(() {
      _fieldError = fieldError;
      _error = null;
      _isSending = fieldError == null;
    });
    if (fieldError != null) return;
    final error = await widget.submit(_note.text);
    if (!mounted) return;
    // Bağlantı hatası düzelince aynı metin yeniden gönderilebilir; diğerlerinde talep değişmiştir.
    if (error == null || error.type != AppErrorType.network) {
      Navigator.pop(context, SheetResult(error));
      return;
    }
    setState(() {
      _error = error;
      _isSending = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final texts = widget.texts;
    // Gönderirken kapanırsa sonuç gösterilemezdi.
    return PopScope(
      canPop: !_isSending,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.lg,
        children: [
          MessageBox(message: texts.warning),
          TextField(
            controller: _note,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            readOnly: _isSending,
            maxLength: widget.maxLength,
            // Sınır aşılınca kesmek yerine alanın altında söylenir.
            maxLengthEnforcement: MaxLengthEnforcement.none,
            onChanged: (_) {
              if (_fieldError != null) setState(() => _fieldError = null);
            },
            decoration: InputDecoration(
              labelText: '${texts.label} *',
              alignLabelWithHint: true,
              errorText: _fieldError,
            ),
          ),
          if (_error != null)
            MessageBox(message: _error!.message, isError: true),
          FilledButton(
            style: texts.isDestructive
                ? FilledButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  )
                : null,
            onPressed: _isSending ? null : _send,
            child: Text(_isSending ? 'Gönderiliyor...' : texts.button),
          ),
        ],
      ),
    );
  }
}
