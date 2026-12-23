import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import '../../core/state/load_state.dart';
import '../../models/page_meta.dart';
import '../../models/sector_change_request.dart';
import '../../models/sector_ref.dart';
import 'collector_service.dart';

class SectorChangeProvider extends ChangeNotifier {
  SectorChangeProvider(this._service);
  final CollectorService _service;

  LoadState state = LoadState.loading;
  List<SectorRef> sectors = [];
  List<SectorChangeRequest> requests = [];
  PageMeta? meta;
  String? error;
  bool sending = false;
  bool loadingMore = false;

  int _page = 1;

  bool get hasPending => requests.any((r) => r.isPending);

  Future<void> load() async {
    state = LoadState.loading;
    error = null;
    notifyListeners();
    try {
      final loadedSectors = await _service.sectors();
      final result = await _service.sectorRequests(1);
      sectors = loadedSectors;
      requests = result.items;
      meta = result.meta;
      _page = 1;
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

  Future<String?> loadMore() async {
    if (loadingMore || !(meta?.hasNextPage ?? false)) return null;
    loadingMore = true;
    notifyListeners();
    String? failure;
    try {
      final result = await _service.sectorRequests(_page + 1);
      requests = [...requests, ...result.items];
      meta = result.meta;
      _page++;
    } on ApiException catch (e) {
      failure = e.message;
    } catch (_) {
      failure = 'Une erreur inattendue est survenue.';
    }
    loadingMore = false;
    notifyListeners();
    return failure;
  }

  Future<String> send(int toSectorId, String reason) async {
    if (sending) return '';
    sending = true;
    notifyListeners();
    String message;
    var reload = false;
    try {
      await _service.requestSectorChange(toSectorId, reason: reason.trim());
      message = 'Demande envoyée';
      reload = true;
    } on ApiException catch (e) {
      message = e.message;
      reload = e.statusCode == 409;
    } catch (_) {
      message = 'Une erreur inattendue est survenue.';
    }
    sending = false;
    if (reload) {
      await load();
    } else {
      notifyListeners();
    }
    return message;
  }
}
