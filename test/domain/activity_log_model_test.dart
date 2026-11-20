import 'package:flutter_test/flutter_test.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/activityLogModel.dart';
import 'package:ratnesh_gold_app/domain/entities/admin/syncLogModel.dart';

void main() {
  group('ActivityLogModel', () {
    test('parses a complete row', () {
      final log = ActivityLogModel.fromJson({
        'id': 'log_1',
        'occurredAt': '2026-11-14T10:30:00.000Z',
        'category': 'AUTH',
        'action': 'LOGIN_SUCCESS',
        'status': 'SUCCESS',
        'actorId': 'usr_1',
        'actorName': 'Parth Shah',
        'actorRole': 'ADMIN',
        'actorPhone': '+919879879870',
        'subjectId': 'usr_2',
        'subjectName': 'Ravi Patel',
        'subjectPhone': '+918097137041',
        'channel': 'ADMIN_WEB',
        'summary': 'Parth Shah logged in from admin web',
        'changes': {
          'status': {'from': 'PENDING', 'to': 'APPROVED'},
        },
        'metadata': {'reason': 'Verified by owner'},
        'ip': '103.21.58.10',
        'userAgent': 'Chrome',
        'requestId': 'req_9',
      });

      expect(log.id, 'log_1');
      expect(log.actorName, 'Parth Shah');
      expect(log.status, 'SUCCESS');
      expect(log.isSuccess, isTrue);
      expect(log.changes, hasLength(1));
      expect(log.changes.first.field, 'status');
      expect(log.changes.first.from, 'PENDING');
      expect(log.changes.first.to, 'APPROVED');
      expect(log.reason, 'Verified by owner');
      expect(log.displayAction, 'Login Success');
      expect(log.filterUserId, 'usr_2');
    });

    test('tolerates missing and null fields', () {
      final log = ActivityLogModel.fromJson({
        'id': null,
        'occurredAt': null,
        'changes': null,
        'metadata': null,
        'actorName': null,
      });

      expect(log.id, '');
      expect(log.occurredAt.millisecondsSinceEpoch, 0);
      expect(log.changes, isEmpty);
      expect(log.metadata, isNull);
      expect(log.reason, isNull);
      expect(log.displayActorName, 'Unknown user');
      expect(log.filterUserId, '');
    });

    test('prefers the party name over the person name', () {
      final log = ActivityLogModel.fromJson({
        'id': 'log_3',
        'occurredAt': '2026-11-14T10:30:00.000Z',
        'actorId': 'usr_1',
        'actorName': 'Priya Sharma',
        'actorPartyName': 'Shree Arham Jewellers',
        'subjectId': 'usr_1',
        'subjectName': 'Priya Sharma',
        'subjectPartyName': 'Shree Arham Jewellers',
      });

      expect(log.partyLabel, 'Shree Arham Jewellers');
      expect(log.displayActorName, 'Priya Sharma');
      expect(log.subjectPartyLabel, 'Shree Arham Jewellers');
      expect(log.displaySubjectName, 'Shree Arham Jewellers');
    });

    test('hides the party label when it matches the person name', () {
      final log = ActivityLogModel.fromJson({
        'id': 'log_4',
        'occurredAt': '2026-11-14T10:30:00.000Z',
        'actorName': 'Shree Arham Jewellers',
        'actorPartyName': 'Shree Arham Jewellers',
      });

      expect(log.partyLabel, isNull);
      expect(log.subjectPartyLabel, isNull);
    });

    test('converts occurredAt to IST', () {
      final log = ActivityLogModel.fromJson({
        'id': 'log_2',
        'occurredAt': '2026-11-14T10:30:00.000Z',
        'actorName': 'Parth',
        'actorId': 'usr_1',
      });

      expect(log.occurredAtIst.hour, 16);
      expect(log.occurredAtIst.minute, 0);
      expect(log.filterUserId, 'usr_1');
    });
  });

  group('SyncLogPage', () {
    test('parses files, summary and watermark', () {
      final page = SyncLogPage.fromJson({
        'date': '2026-11-14',
        'files': [
          {
            'name': 'alphaDataSync-14_Nov_2026_Complete_log.zip',
            'date': '2026-11-14',
            'size': 4096,
            'modifiedAt': '2026-11-14T20:00:00.000Z',
            'status': 'COMPLETE',
            'startedAt': '2026-11-14T19:00:00.000Z',
            'hasError': false,
            'summary': {
              'created': 10,
              'updated': 4,
              'deletedTags': 1,
              'imageFailed': 0,
            },
          },
        ],
        'syncState': {
          'lastSyncDate': '2026-11-14T19:00:00.000Z',
          'lastDeleteSyncDate': '2026-11-13T19:00:00.000Z',
          'status': 'IDLE',
          'updatedAt': '2026-11-14T19:05:00.000Z',
        },
      });

      expect(page.date, '2026-11-14');
      expect(page.files, hasLength(1));
      expect(page.files.first.displayStatus, 'Success');
      expect(page.files.first.isFailure, isFalse);
      expect(page.files.first.displaySize, '4.0 KB');
      expect(page.files.first.summaryValue('created'), '10');
      expect(page.files.first.summaryValue('imageFailed'), '0');
      expect(page.files.first.summaryValue('missing'), isNull);
      expect(page.syncState?.status, 'IDLE');
      expect(page.syncState?.lastSyncDate, isNotNull);
    });

    test('handles an empty payload and error runs', () {
      final page = SyncLogPage.fromJson({'files': null, 'syncState': null});
      expect(page.files, isEmpty);
      expect(page.syncState, isNull);

      final file = SyncLogFile.fromJson({
        'name': 'run.log',
        'size': null,
        'hasError': true,
        'status': 'RUNNING',
        'summary': null,
      });
      expect(file.size, 0);
      expect(file.displaySize, '—');
      expect(file.displayStatus, 'Failed');
      expect(file.isFailure, isTrue);
      expect(file.summaryValue('created'), isNull);
    });
  });

  group('SyncLogContent', () {
    test('parses content and truncation flag', () {
      final content = SyncLogContent.fromJson({
        'name': 'run.log',
        'totalLinesRead': 120,
        'truncated': true,
        'content': 'line 1\nline 2',
      });

      expect(content.name, 'run.log');
      expect(content.totalLinesRead, 120);
      expect(content.truncated, isTrue);
      expect(content.content, contains('line 2'));
    });
  });
}
