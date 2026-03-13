import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../models/transaction_model.dart';
import '../../repositories/transaction_repository.dart';
import '../../services/notification_service.dart';
import 'transaction_event.dart';
import 'transaction_state.dart';

class TransactionBloc extends Bloc<TransactionEvent, TransactionState> {
  final TransactionRepository _transactionRepo;
  final NotificationService _notificationService;
  final Uuid _uuid = const Uuid();

  TransactionBloc({
    TransactionRepository? transactionRepository,
    NotificationService? notificationService,
  }) : _transactionRepo = transactionRepository ?? TransactionRepository(),
       _notificationService = notificationService ?? NotificationService(),
       super(TransactionInitial()) {
    on<LoadTransactions>(_onLoadTransactions);
    on<LoadRecentTransactions>(_onLoadRecentTransactions);
    on<AddTransaction>(_onAddTransaction);
    on<DeleteTransaction>(_onDeleteTransaction);
  }

  Future<void> _onLoadTransactions(
    LoadTransactions event,
    Emitter<TransactionState> emit,
  ) async {
    emit(TransactionLoading());
    try {
      final transactions = await _transactionRepo.getAllTransactions();
      final totalIncome = await _transactionRepo.getTotalIncome();
      final totalExpense = await _transactionRepo.getTotalExpense();
      final monthlyDebit = await _transactionRepo.getMonthlyDebitTotal();

      emit(
        TransactionLoaded(
          transactions: transactions,
          totalIncome: totalIncome,
          totalExpense: totalExpense,
          monthlyDebit: monthlyDebit,
        ),
      );
    } catch (e) {
      emit(TransactionError(e.toString()));
    }
  }

  Future<void> _onLoadRecentTransactions(
    LoadRecentTransactions event,
    Emitter<TransactionState> emit,
  ) async {
    emit(TransactionLoading());
    try {
      final transactions = await _transactionRepo.getRecentTransactions(
        limit: 10,
      );
      final totalIncome = await _transactionRepo.getTotalIncome();
      final totalExpense = await _transactionRepo.getTotalExpense();
      final monthlyDebit = await _transactionRepo.getMonthlyDebitTotal();

      emit(
        TransactionLoaded(
          transactions: transactions,
          totalIncome: totalIncome,
          totalExpense: totalExpense,
          monthlyDebit: monthlyDebit,
        ),
      );
    } catch (e) {
      emit(TransactionError(e.toString()));
    }
  }

  Future<void> _onAddTransaction(
    AddTransaction event,
    Emitter<TransactionState> emit,
  ) async {
    try {
      final transaction = TransactionModel(
        id: _uuid.v4(),
        amount: event.amount,
        note: event.note,
        type: event.type,
        categoryId: event.categoryId,
        isSynced: false,
        isDeleted: false,
        timestamp: DateTime.now().toIso8601String(),
      );

      await _transactionRepo.insertTransaction(transaction);

      if (event.type == 'debit') {
        final monthlyDebit = await _transactionRepo.getMonthlyDebitTotal();
        final prefs = await SharedPreferences.getInstance();
        final threshold = prefs.getDouble('monthly_limit') ?? 1000.0;

        if (monthlyDebit > threshold) {
          await _notificationService.showBudgetExceededNotification(
            totalDebit: monthlyDebit,
            threshold: threshold,
          );
        }
      }

      add(LoadRecentTransactions());
    } catch (e) {
      emit(TransactionError(e.toString()));
    }
  }

  Future<void> _onDeleteTransaction(
    DeleteTransaction event,
    Emitter<TransactionState> emit,
  ) async {
    try {
      await _transactionRepo.softDeleteTransaction(event.id);

      add(LoadRecentTransactions());
    } catch (e) {
      emit(TransactionError(e.toString()));
    }
  }
}
