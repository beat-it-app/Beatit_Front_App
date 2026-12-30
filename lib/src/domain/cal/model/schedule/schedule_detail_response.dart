import 'package:freezed_annotation/freezed_annotation.dart';

part 'schedule_detail_response.freezed.dart';
part 'schedule_detail_response.g.dart';

@freezed
abstract class ScheduleDetailResponse with _$ScheduleDetailResponse {
  const factory ScheduleDetailResponse({
    required bool success,
    required int status,
    required String message,
    required ScheduleDetailData data,
  }) = _ScheduleDetailResponse;

  factory ScheduleDetailResponse.fromJson(Map<String, dynamic> json) =>
      _$ScheduleDetailResponseFromJson(json);
}

@freezed
abstract class ScheduleDetailData with _$ScheduleDetailData {
  const factory ScheduleDetailData({
    required int scheduleId,
    required int teamId,
    required int userId,
    int? locationId,
    required String title,
    String? content,
    required DateTime startsAt,
    required DateTime endsAt,
    required DateTime createdAt,
    required DateTime updatedAt,
    @Default(<ScheduleDetailParticipant>[]) List<ScheduleDetailParticipant> participants,
    @Default(<ScheduleDetailFile>[]) List<ScheduleDetailFile> files,

    /// 현재 백엔드는 musics를 반환합니다. 구버전 응답과도 호환되도록
    /// 필드가 누락되면 빈 목록을 사용합니다.
    @Default(<ScheduleDetailMusic>[]) List<ScheduleDetailMusic> musics,
  }) = _ScheduleDetailData;

  factory ScheduleDetailData.fromJson(Map<String, dynamic> json) =>
      _$ScheduleDetailDataFromJson(json);
}

@freezed
abstract class ScheduleDetailParticipant with _$ScheduleDetailParticipant {
  const factory ScheduleDetailParticipant({
    required int scheduleParticipantId,
    required int userId,
    @Default('알 수 없음') String name,
    String? profileImageUrl,
    @Default('') String userPublicId,
  }) = _ScheduleDetailParticipant;

  factory ScheduleDetailParticipant.fromJson(Map<String, dynamic> json) =>
      _$ScheduleDetailParticipantFromJson(json);
}

@freezed
abstract class ScheduleDetailFile with _$ScheduleDetailFile {
  const factory ScheduleDetailFile({
    required int fileId,
    required String originalFileName,
    required String cdnUrl,
  }) = _ScheduleDetailFile;

  factory ScheduleDetailFile.fromJson(Map<String, dynamic> json) =>
      _$ScheduleDetailFileFromJson(json);
}

@freezed
abstract class ScheduleDetailMusic with _$ScheduleDetailMusic {
  const factory ScheduleDetailMusic({
    @JsonKey(name: 'scheduleMusicId') required int musicId,
    String? musicTitle,
    String? musicArtist,
    String? musicPreviewUrl,
  }) = _ScheduleDetailMusic;

  factory ScheduleDetailMusic.fromJson(Map<String, dynamic> json) =>
      _$ScheduleDetailMusicFromJson(json);
}
