import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_exception.dart';
import '../../core/app_icons.dart';
import '../../core/app_menu.dart';
import '../../core/app_motion.dart';
import '../../core/app_theme.dart';
import '../../core/permissions.dart';
import '../../core/validators.dart';
import '../../models/enums.dart';
import '../../models/ticket.dart';
import '../../providers/auth_provider.dart';
import '../../providers/form_submit_provider.dart';
import '../../repositories/asset_repository.dart';
import '../../repositories/ticket_repository.dart';
import '../../widgets/asset_picker_sheet.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/form_widgets.dart';
import '../../widgets/section_card.dart';

/// Ekran 13: Yeni talep (FR-30).
class TicketFormScreen extends StatelessWidget {
  const TicketFormScreen({super.key, this.assetId});

  /// Cihaz detayındaki "Sorun bildir" ile gelindiyse o cihaz seçili açılır.
  final int? assetId;

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    // Çıkış anında, giriş ekranı açılmadan önceki kısa an.
    if (role == null) return const Scaffold();
    return ChangeNotifierProvider(
      create: (_) => FormSubmitProvider(),
      child: _TicketForm(role: role, assetId: assetId),
    );
  }
}

/// Seçilen cihazın formda gösterilen kısmı.
typedef _PickedAsset = ({int id, String label});

class _TicketForm extends StatefulWidget {
  const _TicketForm({required this.role, required this.assetId});

  final UserRole role;
  final int? assetId;

  @override
  State<_TicketForm> createState() => _TicketFormState();
}

class _TicketFormState extends State<_TicketForm> {
  static const _maxTitle = 200;
  static const _maxDescription = 5000;

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  TicketType _type = TicketType.incident;
  TicketCategory _category = TicketCategory.other;
  TicketPriority _priority = TicketPriority.medium;
  _PickedAsset? _asset;
  bool _isDirty = false;

  bool get _choosesPriority => can(widget.role, AppAction.ticketChoosePriority);

  @override
  void initState() {
    super.initState();
    _loadAsset();
  }

  /// Cihaz gelmezse alan boş kalır; talep cihazsız da açılabilir.
  Future<void> _loadAsset() async {
    final id = widget.assetId;
    if (id == null) return;
    try {
      final asset = await context.read<AssetRepository>().fetchAsset(id);
      if (!mounted || _asset != null) return;
      setState(() {
        _asset = (id: id, label: '${asset.title} (${asset.assetTag})');
        // Cihazdan bildirilen sorun çoğunlukla donanımdır; kullanıcı değiştirebilir.
        if (!_isDirty) _category = TicketCategory.hardware;
      });
    } on AppException {
      // Kullanıcı isterse listeden seçer.
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void _change([VoidCallback? update]) {
    context.read<FormSubmitProvider>().clearError();
    setState(() {
      update?.call();
      _isDirty = true;
    });
  }

  Future<void> _pickAsset() async {
    final picked = await showAssetPicker(
      context,
      repository: context.read<AssetRepository>(),
      inAllAssets: can(widget.role, AppAction.assetListAll),
    );
    if (picked == null || !mounted) return;
    _change(
      () => _asset = (
        id: picked.id,
        label: '${picked.title} (${picked.assetTag})',
      ),
    );
  }

  Future<void> _submit() async {
    final invalid = _formKey.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      // Düğme en alttadır: ilk hatalı alan görünür yapılır.
      await Scrollable.ensureVisible(
        invalid.first.context,
        alignment: 0.2,
        duration: AppMotion.of(context, AppMotion.short),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final form = context.read<FormSubmitProvider>();
    final repository = context.read<TicketRepository>();
    TicketDetail? created;
    final succeeded = await form.submit(() async {
      created = await repository.createTicket(
        TicketInput(
          title: _title.text,
          description: _description.text,
          type: _type,
          category: _category,
          // Çalışanda alan hiç gitmez, yoksa backend reddeder (iş kuralı 11).
          priority: _choosesPriority ? _priority : null,
          assetId: _asset?.id,
        ),
      );
    });
    if (!mounted || !succeeded) return;
    final ticket = created!.ticket;
    showSuccessMessage(context, 'Talebiniz oluşturuldu: #${ticket.id}');
    // Formun yerine açılır: geri tuşu forma değil, gelinen ekrana döner.
    context.pushReplacement(
      '${AppSection.tickets.route}/${ticket.id}',
      extra: ticket.category.name,
    );
  }

  Future<void> _confirmLeave() async {
    final leave = await showConfirmDialog(
      context,
      title: 'Değişiklikler kaybolacak',
      message: 'Göndermeden çıkarsanız yazdıklarınız silinir.',
      confirmLabel: 'Çık',
      isDestructive: true,
    );
    if (leave && mounted) context.pop();
  }

  /// Alanın altında gösterilmeyen hata. Talebin tekil alanı yoktur: cevabı gelmeyen istek
  /// kaydedilmiş olabilir, ikinci gönderim ikinci talebi açar (docs "Zaman aşımı ve çift kayıt").
  String? _formError(AppException? error) {
    if (error == null ||
        error.type == AppErrorType.sessionExpired ||
        error.fieldErrors.isNotEmpty) {
      return null;
    }
    return error.type == AppErrorType.network
        ? '${error.message} Talep oluşmuş olabilir; yeniden göndermeden önce '
              'listeyi kontrol edin.'
        : error.message;
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<FormSubmitProvider>();
    final formError = _formError(form.error);
    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !form.isSubmitting) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Yeni talep')),
        body: Form(
          key: _formKey,
          child: FormBody(
            children: [
              _section('Sorun', AppIcons.chatBubble, [
                SegmentedButton<TicketType>(
                  showSelectedIcon: false,
                  segments: [
                    for (final type in TicketType.values)
                      ButtonSegment(value: type, label: Text(type.label)),
                  ],
                  selected: {_type},
                  onSelectionChanged: (value) =>
                      _change(() => _type = value.single),
                ),
                TextFormField(
                  controller: _title,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _change(),
                  validator: (v) =>
                      Validators.required(v, 'Başlık zorunludur') ??
                      Validators.maxLength(
                        v,
                        _maxTitle,
                        'Başlık en fazla $_maxTitle karakter',
                      ),
                  decoration: InputDecoration(
                    labelText: 'Başlık *',
                    errorText: form.fieldError('title'),
                  ),
                ),
                TextFormField(
                  controller: _description,
                  minLines: 4,
                  maxLines: 8,
                  onChanged: (_) => _change(),
                  validator: (v) => Validators.maxLength(
                    v,
                    _maxDescription,
                    'Açıklama en fazla $_maxDescription karakter',
                  ),
                  decoration: InputDecoration(
                    labelText: 'Açıklama',
                    alignLabelWithHint: true,
                    helperText: 'Ne zaman başladı, ne denediniz?',
                    errorText: form.fieldError('description'),
                  ),
                ),
              ]),
              _section('Sınıflandırma', AppIcons.category, [
                _choices(
                  'Kategori',
                  TicketCategory.values,
                  _category,
                  (category) => _category = category,
                  iconOf: (category) => category.icon,
                ),
                if (_choosesPriority)
                  _choices(
                    'Öncelik',
                    TicketPriority.values,
                    _priority,
                    (priority) => _priority = priority,
                  )
                else
                  Text(
                    'Önceliği BT ekibi belirler.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ]),
              _section('Cihaz', AppIcons.devices, [_assetField()]),
              if (formError != null)
                MessageBox(message: formError, isError: true),
              SubmitButton(
                form: form,
                label: 'Talebi gönder',
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _assetField() {
    final asset = _asset;
    if (asset == null) {
      return OutlinedButton.icon(
        onPressed: _pickAsset,
        icon: const Icon(AppIcons.add),
        label: const Text('Cihaz seç (isteğe bağlı)'),
      );
    }
    return Row(
      spacing: AppSizes.sm,
      children: [
        Expanded(child: Text(asset.label)),
        IconButton(
          tooltip: 'Cihazı kaldır',
          onPressed: () => _change(() => _asset = null),
          icon: const Icon(AppIcons.close),
        ),
      ],
    );
  }

  Widget _choices<T extends LabeledEnum>(
    String title,
    List<T> options,
    T selected,
    ValueChanged<T> select, {
    IconData Function(T)? iconOf,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSizes.sm,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleSmall),
      Wrap(
        spacing: AppSizes.sm,
        children: [
          for (final option in options)
            ChoiceChip(
              // Seçili olanda ikonun yerini onay işareti alır; ikisi üst üste binmez.
              avatar: iconOf == null || option == selected
                  ? null
                  : Icon(iconOf(option)),
              label: Text(option.label),
              selected: option == selected,
              onSelected: (_) => _change(() => select(option)),
            ),
        ],
      ),
    ],
  );

  static Widget _section(String title, IconData icon, List<Widget> children) =>
      SectionCard(
        title: title,
        icon: icon,
        module: AppModule.tickets,
        spacing: AppSizes.lg,
        children: children,
      );
}
