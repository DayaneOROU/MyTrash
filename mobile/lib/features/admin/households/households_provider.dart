import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/state/load_state.dart';
import '../../../models/household.dart';
import '../../../models/page_meta.dart';
import 'households_service.dart';

class HouseholdsProvider extends ChangeNotifier {
  HouseholdsProvider(this._service);

  final HouseholdsService _service;

  LoadState state = LoadState.loading;
  List<Household> households = [];
  PageMeta? meta;
  String? error;
  bool isLoadingMore = false;

  LoadState detailState = LoadState.loading;
  Household? detail;
  String? detailError;
  int? detailStatusCode;

  String _search = '';
  int _requestId = 0;
  int _detailRequestId = 0;

  Future<void> load({String? search}) async {
    if (search != null) _search = search.trim();
    final requestId = ++_requestId;
    if (households.isEmpty) state = LoadState.loading;
    error = null;
    isLoadingMore = false;
    notifyListeners();

    try {
      final result = await _service.list(page: 1, search: _search);
      if (requestId != _requestId) return;
      households = result.items;
      meta = result.meta;
      state = LoadState.ready;
    } on ApiException catch (e) {
      if (requestId != _requestId) return;
      error = e.message;
      state = LoadState.error;
    } catch (_) {
      if (requestId != _requestId) return;
      error = 'Une erreur inattendue est survenue.';
      state = LoadState.error;
    }
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (state != LoadState.ready ||
        isLoadingMore ||
        !(meta?.hasNextPage ?? false)) {
      return;
    }

    final requestId = _requestId;
    final nextPage = meta!.currentPage + 1;
    isLoadingMore = true;
    error = null;
    notifyListeners();

    try {
      final result = await _service.list(page: nextPage, search: _search);
      if (requestId != _requestId) return;
      households = [...households, ...result.items];
      meta = result.meta;
    } on ApiException catch (e) {
      if (requestId != _requestId) return;
      error = e.message;
    } catch (_) {
      if (requestId != _requestId) return;
      error = 'Une erreur inattendue est survenue.';
    } finally {
      if (requestId == _requestId) {
        isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadDetail(int id) async {
    final requestId = ++_detailRequestId;
    detailState = LoadState.loading;
    detailError = null;
    detailStatusCode = null;
    detail = null;
    notifyListeners();

    try {
      final loaded = await _service.detail(id);
      if (requestId != _detailRequestId) return;
      detail = loaded;
      detailState = LoadState.ready;
    } on ApiException catch (e) {
      if (requestId != _detailRequestId) return;
      detailError = e.message;
      detailStatusCode = e.statusCode;
      detailState = LoadState.error;
    } catch (_) {
      if (requestId != _detailRequestId) return;
      detailError = 'Une erreur inattendue est survenue.';
      detailState = LoadState.error;
    }
    notifyListeners();
  }
}
