import 'package:flutter/foundation.dart';

import '../../core/location/device_location.dart';
import '../../core/network/api_exception.dart';
import '../../core/state/load_state.dart';
import '../../models/page_meta.dart';
import '../../models/report_collector_view.dart';
import 'collector_service.dart';

class CollectorReportsProvider extends ChangeNotifier {
  CollectorReportsProvider(this._service);
  final CollectorService _service;

  LoadState state = LoadState.loading;
  List<ReportCollectorView> items = [];
  PageMeta? meta;
  String? error;
  bool loadingMore = false;

  int _page = 1;
  int _request = 0;
  ({double latitude, double longitude})? _position;

  Future<void> load() async {
    final request = ++_request;
    loadingMore = false;
    error = null;
    if (state == LoadState.error) {
      state = LoadState.loading;
      notifyListeners();
    }
    try {
      try {
        _position = await currentPosition();
      } catch (_) {
        _position = null;
      }
      final result = await _service.reports(1, position: _position);
      if (request != _request) return;
      items = result.items;
      meta = result.meta;
      _page = 1;
      state = LoadState.ready;
    } on ApiException catch (e) {
      if (request != _request) return;
      error = e.message;
      state = LoadState.error;
    } catch (_) {
      if (request != _request) return;
      error = 'Une erreur inattendue est survenue.';
      state = LoadState.error;
    }
    notifyListeners();
  }

  Future<String?> loadMore() async {
    if (loadingMore || !(meta?.hasNextPage ?? false)) return null;
    final request = _request;
    loadingMore = true;
    notifyListeners();
    String? failure;
    try {
      final result = await _service.reports(_page + 1, position: _position);
      if (request != _request) return null;
      items = [...items, ...result.items];
      meta = result.meta;
      _page++;
    } on ApiException catch (e) {
      failure = e.message;
    } catch (_) {
      failure = 'Une erreur inattendue est survenue.';
    }
    if (request != _request) return null;
    loadingMore = false;
    notifyListeners();
    return failure;
  }
}
