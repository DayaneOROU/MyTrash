import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import '../../core/state/load_state.dart';
import '../../models/page_meta.dart';
import '../../models/report.dart';
import 'household_service.dart';

class HouseholdHistoryProvider extends ChangeNotifier {
  HouseholdHistoryProvider(this._service);

  final HouseholdService _service;

  LoadState state = LoadState.loading;
  List<Report> reports = [];
  PageMeta? meta;
  String? error;
  String? paginationError;
  bool loadingMore = false;

  Future<void> load() async {
    state = LoadState.loading;
    error = null;
    paginationError = null;
    reports = [];
    meta = null;
    notifyListeners();

    try {
      final result = await _service.history(1);
      reports = result.items;
      meta = result.meta;
      state = LoadState.ready;
    } on ApiException catch (e) {
      error = e.message;
      state = LoadState.error;
    } catch (_) {
      error = 'Une erreur inattendue est survenue.';
      state = LoadState.error;
    }
    notifyListeners();
  }

  Future<void> loadMore() async {
    final currentMeta = meta;
    if (loadingMore ||
        state != LoadState.ready ||
        currentMeta == null ||
        !currentMeta.hasNextPage) {
      return;
    }

    loadingMore = true;
    paginationError = null;
    notifyListeners();
    try {
      final result = await _service.history(currentMeta.currentPage + 1);
      reports = [...reports, ...result.items];
      meta = result.meta;
    } on ApiException catch (e) {
      paginationError = e.message;
    } catch (_) {
      paginationError = 'Une erreur inattendue est survenue.';
    }
    loadingMore = false;
    notifyListeners();
  }
}
