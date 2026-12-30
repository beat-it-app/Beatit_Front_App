/// 신고 대상 종류. 서버 ModerationTargetType 값과 1:1로 대응한다.
enum ReportTargetType {
  chatMessage('CHAT_MESSAGE'),
  notice('NOTICE'),
  poll('POLL'),
  schedule('SCHEDULE'),
  postComment('POST_COMMENT'),
  archive('ARCHIVE'),
  archiveComment('ARCHIVE_COMMENT');

  const ReportTargetType(this.apiValue);

  final String apiValue;
}
