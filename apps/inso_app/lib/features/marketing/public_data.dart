import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';

typedef PublicRow = Map<String, dynamic>;

Future<List<PublicRow>> _list(Ref ref, String path) async {
  final response = await ref.watch(apiProvider).get<List<dynamic>>(path);
  return response.data!.cast<PublicRow>();
}

final publicPlans = FutureProvider.autoDispose<List<PublicRow>>(
  (ref) => _list(ref, '/api/plans'),
);
final publicSyllabus = FutureProvider.autoDispose<List<PublicRow>>(
  (ref) => _list(ref, '/api/syllabus'),
);
final publicChangelog = FutureProvider.autoDispose<List<PublicRow>>(
  (ref) => _list(ref, '/api/changelog'),
);
final publicHealth = FutureProvider.autoDispose<PublicRow>((ref) async {
  final response = await ref
      .watch(apiProvider)
      .get<PublicRow>(
        '/api/health',
        options: Options(
          validateStatus: (status) => status == 200 || status == 503,
        ),
      );
  final health = response.data!;
  if (health['database'] is! bool) throw const FormatException('Health');
  return health;
});
