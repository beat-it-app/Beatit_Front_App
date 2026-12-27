import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:beatit_front_app/src/core/network/dio_provider.dart';

class BlockApiException implements Exception {
  const BlockApiException({required this.message, this.code, this.statusCode});

  final String message;
  final String? code;
  final int? statusCode;

  @override
  String toString() => message;
}

class BlockedUserModel {
  const BlockedUserModel({
    required this.userPublicId,
    required this.name,
    this.profileImageUrl,
    this.blockedAt,
  });

  final String userPublicId;
  final String name;
  final String? profileImageUrl;
  final String? blockedAt;

  factory BlockedUserModel.fromJson(Map json) {
    final map = Map<String, dynamic>.from(json);
    return BlockedUserModel(
      userPublicId: map['userPublicId']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      profileImageUrl: map['profileImageUrl'] as String?,
      blockedAt: map['blockedAt'] as String?,
    );
  }
}

class BlockApi {
  BlockApi(this._dio);

  final Dio _dio;

  /// 사용자 차단: POST /blocks/{blockedUserPublicId}
  Future<String> blockUser(String blockedUserPublicId) async {
    final targetId = blockedUserPublicId.trim();
    if (targetId.isEmpty) {
      throw const BlockApiException(message: '차단할 사용자 정보가 없습니다.');
    }

    try {
      final response = await _dio.post('/blocks/$targetId');
      return _parseActionMessage(
        response: response,
        defaultMessage: '차단되었습니다.',
        invalidFormatMessage: '차단 응답 형식이 올바르지 않습니다.',
      );
    } on DioException catch (error) {
      throw _mapDioException(error);
    } catch (error) {
      if (error is BlockApiException) rethrow;
      throw const BlockApiException(message: '차단 처리 중 오류가 발생했습니다.');
    }
  }

  /// 사용자 차단 해제: DELETE /blocks/{blockedUserPublicId}
  Future<String> unblockUser(String blockedUserPublicId) async {
    final targetId = blockedUserPublicId.trim();
    if (targetId.isEmpty) {
      throw const BlockApiException(message: '차단을 해제할 사용자 정보가 없습니다.');
    }

    try {
      final response = await _dio.delete('/blocks/$targetId');
      return _parseActionMessage(
        response: response,
        defaultMessage: '차단이 해제되었습니다.',
        invalidFormatMessage: '차단 해제 응답 형식이 올바르지 않습니다.',
      );
    } on DioException catch (error) {
      throw _mapDioException(error);
    } catch (error) {
      if (error is BlockApiException) rethrow;
      throw const BlockApiException(message: '차단 해제 중 오류가 발생했습니다.');
    }
  }

  /// 차단 목록 조회: GET /blocks
  Future<List<BlockedUserModel>> getBlockedUsers() async {
    try {
      final response = await _dio.get('/blocks');
      final statusCode = response.statusCode;
      final body = response.data;

      if (body is! Map) {
        throw BlockApiException(
          message: '차단 목록 응답 형식이 올바르지 않습니다.',
          statusCode: statusCode,
        );
      }

      final map = Map<String, dynamic>.from(body);
      final success = map['success'] == true;
      if (!success && statusCode != 200) {
        throw BlockApiException(
          message: map['message']?.toString() ?? '차단 목록을 불러오지 못했습니다.',
          code: map['code']?.toString() ?? map['status']?.toString(),
          statusCode: statusCode,
        );
      }

      final rawList = map['data'];
      if (rawList is! List) return const [];

      final users = <BlockedUserModel>[];
      for (final item in rawList) {
        if (item is Map) {
          users.add(BlockedUserModel.fromJson(item));
        }
      }
      return users;
    } on DioException catch (error) {
      throw _mapDioException(error);
    } catch (error) {
      if (error is BlockApiException) rethrow;
      throw const BlockApiException(message: '차단 목록 조회 중 오류가 발생했습니다.');
    }
  }

  String _parseActionMessage({
    required Response response,
    required String defaultMessage,
    required String invalidFormatMessage,
  }) {
    final statusCode = response.statusCode;
    final body = response.data;

    if (body == null) {
      if (statusCode == 200 || statusCode == 201) {
        return defaultMessage;
      }
      throw BlockApiException(
        message: '서버 응답이 비어 있습니다.',
        statusCode: statusCode,
      );
    }

    if (body is! Map) {
      if (statusCode == 200 || statusCode == 201) {
        return defaultMessage;
      }
      throw BlockApiException(
        message: invalidFormatMessage,
        statusCode: statusCode,
      );
    }

    final map = Map<String, dynamic>.from(body);
    final success = map['success'] == true;
    final message = map['message']?.toString().trim();
    final resolvedMessage = (message == null || message.isEmpty)
        ? defaultMessage
        : message;

    if (!success && statusCode != 200 && statusCode != 201) {
      throw BlockApiException(
        message: resolvedMessage,
        code: map['code']?.toString() ?? map['status']?.toString(),
        statusCode: statusCode,
      );
    }

    return resolvedMessage;
  }

  BlockApiException _mapDioException(DioException error) {
    final raw = error.response?.data;
    if (raw is Map) {
      final data = Map<String, dynamic>.from(raw);
      return BlockApiException(
        message: data['message']?.toString() ?? '요청 처리에 실패했습니다.',
        code: data['code']?.toString() ?? data['status']?.toString(),
        statusCode: error.response?.statusCode,
      );
    }
    return BlockApiException(
      message: '서버와 통신할 수 없습니다.',
      statusCode: error.response?.statusCode,
    );
  }
}

final blockApiProvider = Provider<BlockApi>((ref) {
  final dio = ref.watch(dioProvider);
  return BlockApi(dio);
});
