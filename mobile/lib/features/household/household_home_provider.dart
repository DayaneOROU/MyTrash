import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import '../../core/state/load_state.dart';
import '../../models/report.dart';
import 'household_service.dart';

class HouseholdHomeProvider extends ChangeNotifier {
  HouseholdHomeProvider(this._service);

  final HouseholdService _service;

  LoadState state = LoadState.loading;
  Report? pending;
  String? error;
  String? actionError;
  bool busy = false;
  bool locationRequired = false;

  Future<void> load() async {
    if (state != LoadState.ready) state = LoadState.loading;
    error = null;
    actionError = null;
    locationRequired = false;
    notifyListeners();
    await _refreshStatus();
  }

  Future<bool> createReport() async {
    if (busy) return false;
    busy = true;
    actionError = null;
    locationRequired = false;
    notifyListeners();

    var succeeded = false;
    try {
      await _service.createReport();
      succeeded = true;
      await _refreshStatus();
    } on ApiException catch (e) {
      actionError = e.message;
      locationRequired =
          e.statusCode == 422 ||
          e.fieldErrors.containsKey('latitude') ||
          e.message.toLowerCase().contains('position');
      if (e.statusCode == 409 && !locationRequired) await _refreshStatus();
    } catch (_) {
      actionError = 'Une erreur inattendue est survenue.';
    }

    busy = false;
    notifyListeners();
    return succeeded;
  }

  Future<bool> cancelReport() async {
    final report = pending;
    if (busy || report == null || !report.isCancellable) return false;

    busy = true;
    actionError = null;
    notifyListeners();

    var succeeded = false;
    try {
      await _service.cancelReport(report.id);
      succeeded = true;
      await _refreshStatus();
    } on ApiException catch (e) {
      actionError = e.message;
      if (e.statusCode == 409) await _refreshStatus();
    } catch (_) {
      actionError = 'Une erreur inattendue est survenue.';
    }

    busy = false;
    notifyListeners();
    return succeeded;
  }

  Future<void> _refreshStatus() async {
    try {
      pending = await _service.status();
      error = null;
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
}
