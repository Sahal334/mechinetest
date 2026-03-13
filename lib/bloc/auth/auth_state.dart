import 'package:equatable/equatable.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class OtpSent extends AuthState {
  final bool userExists;
  final String otp;
  final String phone;

  const OtpSent({
    required this.userExists,
    required this.otp,
    required this.phone,
  });

  @override
  List<Object?> get props => [userExists, otp, phone];
}

class NicknameRequired extends AuthState {
  final String phone;
  const NicknameRequired({required this.phone});

  @override
  List<Object?> get props => [phone];
}

class Authenticated extends AuthState {
  final String nickname;
  const Authenticated({required this.nickname});

  @override
  List<Object?> get props => [nickname];
}

class Unauthenticated extends AuthState {}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}
