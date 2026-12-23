import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/state/load_state.dart';
import '../../../models/admin_user.dart';
import 'collectors_service.dart';

class CollectorsProvider extends ChangeNotifier {
  CollectorsProvider(this._service);
  final CollectorsService _service;

  LoadState state = LoadState.loading;
  List<AdminUser> items = [];
  bool? isActive;
  bool hasNextPage = false;
  bool loadingMore = false;
  String? error;

  String _search = '';
  int _page = 1;
  int _request = 0;
  Timer? _debounce;
  bool _disposed = false;

  void search(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _search = value.trim();
      load();
    });
  }

  void filter(bool? value) {
    isActive = value;
    load();
  }

  Future<void> load({bool showLoading = true}) {
    if (showLoading) state = LoadState.loading;
    return _fetch(1);
  }

  Future<void> loadMore() async {
    if (loadingMore) return;
    loadingMore = true;
    await _fetch(_page + 1);
  }

  Future<void> _fetch(int page) async {
    final request = ++_request;
    if (page == 1) loadingMore = false;
    error = null;
    _notify();
    try {
      final result = await _service.list(
        page: page,
        search: _search,
        isActive: isActive,
      );
      if (request != _request) return;
      items = page == 1 ? result.items : [...items, ...result.items];
      hasNextPage = result.meta.hasNextPage;
      _page = page;
      state = LoadState.ready;
    } on ApiException catch (e) {
      if (request != _request) return;
      _fail(e.message);
    } catch (_) {
      if (request != _request) return;
      _fail('Une erreur inattendue est survenue.');
    }
    loadingMore = false;
    _notify();
  }

  void _fail(String message) {
    error = message;
    if (state == LoadState.loading) state = LoadState.error;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
