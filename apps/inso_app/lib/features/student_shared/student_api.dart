import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../auth/auth_controller.dart';

typedef Json = Map<String, dynamic>;
Json object(Object? value) => value is Map ? Map<String, dynamic>.from(value) : const {};
List<Json> rows(Object? value) => value is List ? value.whereType<Map>().map(object).toList() : const [];
num number(Object? value) => value is num ? value : num.tryParse('$value') ?? 0;
String text(Json value, String key) => value[key]?.toString() ?? '';

final studentApiProvider = Provider((ref) => StudentApi(ref.watch(apiProvider)));
final summaryProvider = FutureProvider.autoDispose<Json>((ref) {
  if (ref.watch(authProvider).asData?.value == null) return const {};
  return ref.watch(studentApiProvider).summary();
});

class StudentFailure implements Exception {
  const StudentFailure(this.status, {this.offline = false});
  final int? status;
  final bool offline;
}

class StudentApi {
  StudentApi(this._dio);
  final Dio _dio;
  Future<T?> _request<T>(String method, String path, {Json? query, Json? data}) async {
    try {
      final result = await _dio.request<T>('/api/$path', options: Options(method: method), queryParameters: query, data: data);
      return result.data;
    } on DioException catch (e) {
      throw StudentFailure(e.response?.statusCode, offline: e.response == null);
    }
  }
  Future<Json> _object(String method, String path, {Json? data}) async =>
      await _request<Json>(method, path, data: data) ?? (throw const StudentFailure(null));
  Future<List<Json>> _list(String path, [Json? query]) async =>
      rows(await _request<List<dynamic>>('GET', path, query: query) ?? (throw const StudentFailure(null)));
  Future<void> _delete(String path, {Json? query, Json? data}) async {
    await _request<void>('DELETE', path, query: query, data: data);
  }
  String _id(String id) => Uri.encodeComponent(id);

  Future<Json> summary() => _object('GET', 'analytics/summary');
  Future<Json> analytics() => _object('GET', 'analytics/export');
  Future<List<Json>> lessons([Json? query]) => _list('lessons', query);
  Future<Json> lesson(String slug) => _object('GET', 'lessons/${_id(slug)}');
  Future<Json> progress(String id, int progress) => _object('POST', 'lessons/${_id(id)}/progress', data: {'progress': progress});
  Future<List<Json>> problems([Json? query]) => _list('problems', query);
  Future<Json> problem(String slug) => _object('GET', 'problems/${_id(slug)}');
  Future<Json> attempt(String id, Json body) => _object('POST', 'problems/${_id(id)}/attempts', data: body);
  Future<List<Json>> mistakes() => _list('mistakes');
  Future<Json> resolve(String id, bool resolved) => _object('PATCH', 'mistakes/${_id(id)}', data: {'resolved': resolved});
  Future<List<Json>> due() => _list('review/due');
  Future<Json> rate(String id, int quality) => _object('POST', 'review/${_id(id)}/rate', data: {'quality': quality});
  Future<List<Json>> labSessions(String key) => _list('labs/sessions', {'labKey': key});
  Future<Json> saveLab(String key, String title, Json payload) => _object('POST', 'labs/sessions', data: {'labKey': key, 'title': title, 'payload': payload});
  Future<void> deleteLab(String id) => _delete('labs/sessions', query: {'id': id});
  Future<List<Json>> blueprints() => _list('exams/blueprints');
  Future<Json> startExam(Json body) => _object('POST', 'exams/sessions', data: body);
  Future<Json> exam(String id) => _object('GET', 'exams/sessions/${_id(id)}');
  Future<Json> saveExam(String id, Json body) => _object('PATCH', 'exams/sessions/${_id(id)}', data: body);
  Future<Json> submitExam(String id, Json body) => _object('POST', 'exams/sessions/${_id(id)}/submit', data: body);
  Future<List<Json>> notes() => _list('notes');
  Future<Json> saveNote(Json body, {String? id}) => id == null ? _object('POST', 'notes', data: body) : _object('PATCH', 'notes/${_id(id)}', data: body);
  Future<void> deleteNote(String id) => _delete('notes/${_id(id)}');
  Future<List<Json>> bookmarks() => _list('bookmarks');
  Future<Json> bookmark(Json body) => _object('POST', 'bookmarks', data: body);
  Future<void> deleteBookmark(String id) => _delete('bookmarks/${_id(id)}');
  Future<Json> billing() => _object('GET', 'billing/status');
  Future<Json> redeem(String code) => _object('POST', 'billing/redeem', data: {'code': code});
  Future<Json> createCohort(String name) => _object('POST', 'cohorts', data: {'name': name});
  Future<Json> joinCohort(String code, {required bool shareProgress}) => _object('POST', 'cohorts/join', data: {'inviteCode': code, 'shareProgress': shareProgress});
  Future<Json> cohort(String id) => _object('GET', 'cohorts/${_id(id)}/summary');
  Future<List<Json>> sessions() => _list('auth/sessions');
  Future<void> revoke(String id) => _delete('auth/sessions/${_id(id)}');
  Future<Json> accountExport() => _object('GET', 'auth/export');
  Future<void> deleteAccount(String password) => _delete('auth/account', data: {'password': password});
}
