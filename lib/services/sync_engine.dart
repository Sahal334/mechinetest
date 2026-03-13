import '../repositories/category_repository.dart';
import '../repositories/transaction_repository.dart';

class SyncEngine {
  final CategoryRepository _categoryRepo;
  final TransactionRepository _transactionRepo;

  SyncEngine({
    CategoryRepository? categoryRepository,
    TransactionRepository? transactionRepository,
  }) : _categoryRepo = categoryRepository ?? CategoryRepository(),
       _transactionRepo = transactionRepository ?? TransactionRepository();

  Future<bool> sync() async {
    try {
      await _cloudPurge();

      await _cloudBackup();

      await _pullFromCloud();

      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> _cloudPurge() async {
    final deletedTransactions = await _transactionRepo.getDeletedTransactions();
    if (deletedTransactions.isNotEmpty) {
      final txIds = deletedTransactions.map((t) => t.id).toList();
      final txSuccess = await _transactionRepo.deleteFromCloud(txIds);
      if (txSuccess) {
        await _transactionRepo.hardDeleteTransactions(txIds);
      }
    }

    final deletedCategories = await _categoryRepo.getDeletedCategories();
    if (deletedCategories.isNotEmpty) {
      final catIds = deletedCategories.map((c) => c.id).toList();
      final catSuccess = await _categoryRepo.deleteFromCloud(catIds);
      if (catSuccess) {
        await _categoryRepo.hardDeleteCategories(catIds);
      }
    }
  }

  Future<void> _cloudBackup() async {
    final unsyncedCategories = await _categoryRepo.getUnsyncedCategories();
    if (unsyncedCategories.isNotEmpty) {
      final success = await _categoryRepo.syncCategoriesToCloud(
        unsyncedCategories,
      );
      if (success) {
        final ids = unsyncedCategories.map((c) => c.id).toList();
        await _categoryRepo.markCategoriesSynced(ids);
      }
    }

    final unsyncedTransactions = await _transactionRepo
        .getUnsyncedTransactions();
    if (unsyncedTransactions.isNotEmpty) {
      final success = await _transactionRepo.syncTransactionsToCloud(
        unsyncedTransactions,
      );
      if (success) {
        final ids = unsyncedTransactions.map((t) => t.id).toList();
        await _transactionRepo.markTransactionsSynced(ids);
      }
    }
  }

  Future<void> _pullFromCloud() async {
    await _categoryRepo.pullFromCloud();

    await _transactionRepo.pullFromCloud();
  }
}
