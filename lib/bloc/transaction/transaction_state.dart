import 'package:equatable/equatable.dart';
import '../../models/transaction_model.dart';

abstract class TransactionState extends Equatable {
  const TransactionState();

  @override
  List<Object?> get props => [];
}

class TransactionInitial extends TransactionState {}

class TransactionLoading extends TransactionState {}

class TransactionLoaded extends TransactionState {
  final List<TransactionModel> transactions;
  final double totalIncome;
  final double totalExpense;
  final double monthlyDebit;

  const TransactionLoaded({
    required this.transactions,
    this.totalIncome = 0.0,
    this.totalExpense = 0.0,
    this.monthlyDebit = 0.0,
  });

  @override
  List<Object?> get props => [
    transactions,
    totalIncome,
    totalExpense,
    monthlyDebit,
  ];
}

class TransactionError extends TransactionState {
  final String message;
  const TransactionError(this.message);

  @override
  List<Object?> get props => [message];
}
