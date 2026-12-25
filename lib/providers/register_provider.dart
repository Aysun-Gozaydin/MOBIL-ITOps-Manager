import '../repositories/auth_repository.dart';
import 'form_submit_provider.dart';

/// Kayıt ekranının durumu: gönderim + başvuru sonrası backend cümlesi (FR-02, FR-03).
class RegisterProvider extends FormSubmitProvider {
  RegisterProvider(this._repo);

  final AuthRepository _repo;

  String? _confirmation;

  /// Başvuru gönderildiyse gösterilecek cümle; gönderilmediyse null.
  String? get confirmation => _confirmation;

  Future<bool> register({required String email, required String password}) =>
      submit(() async {
        _confirmation = await _repo.register(email: email, password: password);
      });
}
