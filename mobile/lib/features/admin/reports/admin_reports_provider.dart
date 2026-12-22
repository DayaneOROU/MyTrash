import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/state/load_state.dart';
import '../../../models/page_meta.dart';
import '../../../models/report_admin_view.dart';
import '../../../models/report_status.dart';
import 'admin_reports_service.dart';

class AdminReportsProvider extends ChangeNotifier {
  AdminReportsProvider(this._service);

  final AdminReportsService _service;

  LoadState state = LoadState.loading;
  List<ReportAdminView> reports = [];
  PageMeta? meta;
  ReportStatus? status;
  DateTime? from;
  DateTime? to;
  String? error;
  bool isLoadingMore = false;

  int _requestId = 0;

  Future<void> load() async {
    final requestId = ++_requestId;
    state = LoadState.loading;
    error = null;
    reports = [];
    meta = null;
    isLoadingMore = false;
    notifyListeners();

    try {
      final result = await _service.list(
        page: 1,
        status: status,
        from: from,
        to: to,
      );
      if (requestId != _requestId) return;
      reports = result.items;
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

  Future<void> setStatus(ReportStatus? value) async {
    if (status == value) return;
    status = value;
    await load();
  }

  Future<void> setPeriod(DateTime? start, DateTime? end) async {
    from = start == null ? null : DateTime(start.year, start.month, start.day);
    to = end == null ? null : DateTime(end.year, end.month, end.day);
    await load();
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
      final result = await _service.list(
        page: nextPage,
        status: status,
        from: from,
        to: to,
      );
      if (requestId != _requestId) return;
      reports = [...reports, ...result.items];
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
}
