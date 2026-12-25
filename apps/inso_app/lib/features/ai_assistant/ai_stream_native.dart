import 'package:dio/dio.dart';

Stream<List<int>> aiStream(
  Dio dio,
  Map<String, Object> body,
  CancelToken cancel,
) async* {
  final response = await dio.post<ResponseBody>(
    '/api/ai/chat',
    data: body,
    cancelToken: cancel,
    options: Options(responseType: ResponseType.stream),
  );
  yield* response.data!.stream;
}
