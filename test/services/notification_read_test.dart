import 'package:flutter_test/flutter_test.dart';
import 'package:smart_crops/models/app_models.dart';
import 'package:smart_crops/services/smart_crops_service.dart';

AppNotification _notice(String id, {bool isRead = false}) => AppNotification(
      id: id,
      userId: 'user-1',
      title: 'Advisory $id',
      message: 'message',
      isRead: isRead,
      createdAt: DateTime(2026, 1, 1),
      severity: 'critical',
    );

void main() {
  test('marking all read updates every unread notification once', () {
    final notices = [_notice('a'), _notice('b', isRead: true), _notice('c')];

    final updated = applyNotificationReadUpdate(notices);

    expect(updated.map((notice) => notice.isRead), [true, true, true]);
    expect(updated.map((notice) => notice.id), ['a', 'b', 'c']);
    expect(updated.first.severity, 'critical');
    expect(notices.first.isRead, isFalse);
  });

  test('marking one read leaves the others untouched', () {
    final notices = [_notice('a'), _notice('b')];

    final updated = applyNotificationReadUpdate(
      notices,
      notificationId: 'b',
    );

    expect(updated.map((notice) => notice.id), ['a', 'b']);
    expect(updated.first.isRead, isFalse);
    expect(updated.last.isRead, isTrue);
  });
}
