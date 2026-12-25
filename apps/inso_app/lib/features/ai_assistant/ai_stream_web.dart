import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:dio/dio.dart';
import 'package:web/web.dart' as web;

// Dio's browser XHR adapter buffers ResponseType.stream. Fetch exposes the
// incremental ReadableStream while retaining the same cookie and cancel rules.
Stream<List<int>> aiStream(
  Dio dio,
  Map<String, Object> body,
  CancelToken cancel,
) async* {
  final abort = web.AbortController();
  unawaited(cancel.whenCancel.then((_) => abort.abort()));
  final url = Uri.base.resolve(dio.options.baseUrl).resolve('/api/ai/chat');
  final headers = web.Headers()..set('Content-Type', 'application/json');
  final response = await web.window
      .fetch(
        url.toString().toJS,
        web.RequestInit(
          method: 'POST',
          headers: headers,
          body: jsonEncode(body).toJS,
          credentials: 'include',
          signal: abort.signal,
        ),
      )
      .toDart;
  if (!response.ok) {
    final text = (await response.text().toDart).toDart;
    Object? payload;
    try {
      payload = jsonDecode(text);
    } catch (_) {
      /* non-JSON response */
    }
    final request = RequestOptions(path: url.toString());
    throw DioException.badResponse(
      statusCode: response.status,
      requestOptions: request,
      response: Response<Object?>(
        requestOptions: request,
        statusCode: response.status,
        data: payload,
      ),
    );
  }
  final reader = response.body!.getReader() as web.ReadableStreamDefaultReader;
  try {
    while (!cancel.isCancelled) {
      final part = await reader.read().toDart;
      if (part.done) break;
      yield (part.value! as JSUint8Array).toDart;
    }
  } finally {
    reader.releaseLock();
    abort.abort();
  }
}
