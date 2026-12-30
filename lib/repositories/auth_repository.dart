import '../models/register_response_model.dart';
import '../models/verify_email_response_model.dart';
import '../services/auth_api_service.dart';
import 'auth_session_repository.dart';

class AuthRepository {
  final AuthApiService _authApiService;
  final AuthSessionRepository _sessionRepository;

  AuthRepository({
    required AuthApiService authApiService,
    required AuthSessionRepository sessionRepository,
  }) : _authApiService = authApiService,
       _sessionRepository = sessionRepository;

  Future<void> bootstrapSession() async {
    await _sessionRepository.loadSession();
  }

  bool get isAuthenticated => _sessionRepository.isAuthenticated;
  String? get userId => _sessionRepository.userId;
  String? get email => _sessionRepository.email;
  String? get name => _sessionRepository.name;

  Future<RegisterResponseModel> register({
    required String email,
    String? name,
  }) async {
    return _authApiService.register(email: email, name: name);
  }

  Future<void> completeRegistration({
    required String completionToken,
    required String password,
  }) async {
    final auth = await _authApiService.completeRegistration(
      completionToken: completionToken,
      password: password,
    );
    await _sessionRepository.setSession(auth);
  }

  Future<VerifyEmailResponseModel> verifyEmail(String token) async {
    return _authApiService.verifyEmail(token);
  }

  Future<VerifyEmailResponseModel> verifyEmailCode({
    required String email,
    required String code,
  }) {
    return _authApiService.verifyEmailCode(email: email, code: code);
  }

  Future<VerifyEmailResponseModel> resendVerification(String email) async {
    return _authApiService.resendVerification(email);
  }

  Future<void> login({required String email, required String password}) async {
    final auth = await _authApiService.login(email: email, password: password);
    await _sessionRepository.setSession(auth);
  }

  Future<void> logout() async {
    await _sessionRepository.clearSession();
  }

  Future<String?> getAccessToken() => _sessionRepository.getToken();

  Future<void> handleUnauthorized() => _sessionRepository.clearSession();
}
