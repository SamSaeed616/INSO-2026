import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../student_shared/student_api.dart';

export '../student_shared/student_api.dart' show Json, object, rows, text;

enum AdminResource {
  syllabus,
  lessons,
  problems,
  exams,
  media,
  tickets,
  users,
  plans,
  coupons,
  changelog,
  cohorts,
  audit,
  revisions,
  runs,
  usage;

  String get path => switch (this) {
    runs => 'import/runs',
    usage => 'ai/usage',
    _ => name,
  };
}

final adminApiProvider = Provider((ref) => AdminApi(ref.watch(apiProvider)));

class AdminApi {
  AdminApi(this.dio);
  final Dio dio;
  String _path(String path, [String? id]) => '/api/admin/$path${id == null ? '' : '/${Uri.encodeComponent(id)}'}';
  Future<List<Json>> list(AdminResource resource, [Json? query]) async =>
      rows((await dio.get<Object?>(_path(resource.path), queryParameters: query)).data);
  Future<Json> detail(AdminResource resource, String id) => _get(_path(resource.path, id));
  Future<Json> overview() => _get(_path('overview'));
  Future<Json> settings({required bool ai}) => _get(_path(ai ? 'ai/settings' : 'site/settings'));
  Future<Json> _get(String path) async => object((await dio.get<Object?>(path)).data);
  Future<void> save(AdminResource resource, Json data, {String? id}) async {
    if (id == null) {
      await dio.post<void>(_path(resource.path), data: data);
    } else {
      await dio.patch<void>(_path(resource.path, id), data: data);
    }
  }

  Future<void> saveSettings(Json data, {required bool ai}) async => dio.patch<void>(_path(ai ? 'ai/settings' : 'site/settings'), data: data);
  Future<void> remove(AdminResource resource, String id) async => dio.delete<void>(_path(resource.path, id));
  Future<void> publish(AdminResource resource, String id) async {
    if (resource != AdminResource.lessons && resource != AdminResource.problems) throw ArgumentError.value(resource);
    await dio.post<void>('${_path(resource.path, id)}/publish');
  }

  Future<void> restore(String id) async => dio.post<void>('${_path('revisions', id)}/restore');
  Future<void> reply(String id, String body) async => dio.post<void>('${_path('tickets', id)}/reply', data: {'body': body});
  FormData _file(String name, Uint8List bytes, {DioMediaType? mime}) =>
      FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: name, contentType: mime)});
  Future<void> media(String name, Uint8List bytes, String mime) async =>
      dio.post<void>(_path('media'), data: _file(name, bytes, mime: DioMediaType.parse(mime)));
  Future<Json> uploadPack(String name, Uint8List bytes, {required bool dryRun, required bool publish}) async {
    final result = await dio.post<Object?>(
      _path('import'),
      data: _file(name, bytes),
      queryParameters: {'dryRun': '$dryRun', 'publish': '$publish'},
      options: Options(receiveTimeout: const Duration(minutes: 3), validateStatus: (s) => s == 200 || s == 422),
    );
    return object(result.data);
  }
}
