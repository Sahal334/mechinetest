import 'package:flutter_bloc/flutter_bloc.dart';
import '../../repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;

  Map<String, dynamic> _sendOtpResponse = {};

  AuthBloc({AuthRepository? authRepository})
    : _authRepository = authRepository ?? AuthRepository(),
      super(AuthInitial()) {
    on<CheckAuthStatus>(_onCheckAuthStatus);
    on<SendOtpRequested>(_onSendOtpRequested);
    on<VerifyOtpRequested>(_onVerifyOtpRequested);
    on<CreateAccountRequested>(_onCreateAccountRequested);
    on<LogoutRequested>(_onLogoutRequested);
  }

  Future<void> _onCheckAuthStatus(
    CheckAuthStatus event,
    Emitter<AuthState> emit,
  ) async {
    final isLoggedIn = await _authRepository.isLoggedIn();
    if (isLoggedIn) {
      final nickname = await _authRepository.getNickname() ?? '';
      emit(Authenticated(nickname: nickname));
    } else {
      emit(Unauthenticated());
    }
  }

  Future<void> _onSendOtpRequested(
    SendOtpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final result = await _authRepository.sendOtp(event.phone);
      await _authRepository.savePhone(event.phone);

      _sendOtpResponse = result;

      emit(
        OtpSent(
          userExists: result['user_exists'] as bool,
          otp: result['otp'].toString(),
          phone: event.phone,
        ),
      );
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onVerifyOtpRequested(
    VerifyOtpRequested event,
    Emitter<AuthState> emit,
  ) async {
    final previousState = state;
    bool userExists = false;
    String expectedOtp = '';

    if (previousState is OtpSent) {
      userExists = previousState.userExists;
      expectedOtp = previousState.otp;
    }

    emit(AuthLoading());

    if (event.otp != expectedOtp) {
      emit(const AuthError('Invalid OTP. Please try again.'));
      return;
    }

    try {
      if (userExists) {
        final token = _sendOtpResponse['token']?.toString() ?? '';
        final nickname = _sendOtpResponse['nickname']?.toString() ?? '';
        if (token.isNotEmpty) {
          await _authRepository.saveToken(token);
        }
        if (nickname.isNotEmpty) {
          await _authRepository.saveNickname(nickname);
        }
        emit(Authenticated(nickname: nickname));
      } else {
        emit(NicknameRequired(phone: event.phone));
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onCreateAccountRequested(
    CreateAccountRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final result = await _authRepository.createAccount(
        event.phone,
        event.nickname,
      );
      final token = result['token']?.toString() ?? '';
      await _authRepository.saveToken(token);
      await _authRepository.saveNickname(event.nickname);
      emit(Authenticated(nickname: event.nickname));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepository.logout();
    emit(Unauthenticated());
  }
}
