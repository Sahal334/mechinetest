import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class CheckAuthStatus extends AuthEvent {}

class SendOtpRequested extends AuthEvent {
  final String phone;
  const SendOtpRequested(this.phone);

  @override
  List<Object?> get props => [phone];
}

class VerifyOtpRequested extends AuthEvent {
  final String phone;
  final String otp;
  const VerifyOtpRequested({required this.phone, required this.otp});

  @override
  List<Object?> get props => [phone, otp];
}

class CreateAccountRequested extends AuthEvent {
  final String phone;
  final String nickname;
  const CreateAccountRequested({required this.phone, required this.nickname});

  @override
  List<Object?> get props => [phone, nickname];
}

class LogoutRequested extends AuthEvent {}
