import "dart:async";

/// Fetches a value for a typeID; `null` when unavailable.
typedef PriceFetcher<T> = Future<T?> Function(int typeId);

class _PriceRequest<T> {
  _PriceRequest({required this.typeId});

  final int typeId;
  final Completer<T?> completer = Completer<T?>();
  int consumers = 0;
}

/// Fixed pool of workers draining a queue of price requests.
///
/// - In-flight requests are deduplicated by typeId: a second request for a
///   type already queued or in flight returns the same future.
/// - At most `workerCount` fetches run concurrently (default 4), shielding
///   the fragile upstream API from request bursts when a fit opens.
/// - Individual failures resolve to `null`; they never fail other requests.
class PriceWorkerPool<T> {
  PriceWorkerPool({required PriceFetcher<T> fetcher, int workerCount = defaultWorkerCount})
    // ignore: prefer_initializing_formals
    : _fetcher = fetcher,
      // ignore: prefer_initializing_formals
      _workerCount = workerCount;

  static const defaultWorkerCount = 4;

  final PriceFetcher<T> _fetcher;
  final int _workerCount;
  // Insertion order preserves FIFO while allowing removal of abandoned work.
  final Set<_PriceRequest<T>> _queue = {};
  final Map<int, _PriceRequest<T>> _pending = {};
  var _activeWorkers = 0;

  /// [onDispose] registers this consumer's release callback. Without it, the
  /// consumer keeps the request alive until completion.
  Future<T?> request({required int typeId, void Function(void Function())? onDispose}) {
    final request = _pending.putIfAbsent(typeId, () {
      final entry = _PriceRequest<T>(typeId: typeId);
      _queue.add(entry);
      return entry;
    });

    request.consumers++;
    var released = false;
    onDispose?.call(() {
      if (released) return;
      released = true;
      request.consumers--;
      if (request.consumers == 0 && _queue.remove(request)) {
        _pending.remove(typeId);
        request.completer.complete(null);
      }
    });
    _pump();
    return request.completer.future;
  }

  void _pump() {
    while (_activeWorkers < _workerCount && _queue.isNotEmpty) {
      final request = _queue.first;
      _queue.remove(request);
      _activeWorkers++;
      unawaited(_work(request));
    }
  }

  Future<void> _work(_PriceRequest<T> request) async {
    try {
      final price = await _fetcher(request.typeId);
      request.completer.complete(price);
    } on Object {
      request.completer.complete(null);
    } finally {
      _pending.remove(request.typeId);
      _activeWorkers--;
      _pump();
    }
  }
}
