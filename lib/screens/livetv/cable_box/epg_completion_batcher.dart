// 1.6.45 F5 (S3, #18): EPG fetch-completion batcher.
//
// The #18 freeze: 26 fetches completing at once each fired their own
// setState + `_programs.where()` full-list scan + data-version bump.
// The batcher queues completions that arrive between frames and
// flushes them together on the next frame, so a burst applies in ONE
// setState + ONE scan + ONE bump. A completion that arrives after a
// flush starts a new batch for the following frame. Disposing drops
// the pending batch and ignores later adds (the guide is gone).
import 'dart:async';

import 'package:flutter/scheduler.dart';

class EpgCompletionBatcher<T> {
  EpgCompletionBatcher({required this.onFlush});

  // 1.6.57 F8: the flush may be async (a chunked rebuild yields) —
  // the batcher fires it without awaiting; the guide serializes
  // flushes itself so records still apply in arrival order.
  final FutureOr<void> Function(List<T> items) onFlush;

  final List<T> _pending = [];
  bool _scheduled = false;
  bool _disposed = false;

  void add(T item) {
    if (_disposed) return;
    _pending.add(item);
    if (_scheduled) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) => _flush());
  }

  void _flush() {
    _scheduled = false;
    if (_disposed || _pending.isEmpty) return;
    final items = List<T>.of(_pending);
    _pending.clear();
    onFlush(items);
  }

  void dispose() {
    _disposed = true;
    _pending.clear();
  }
}
