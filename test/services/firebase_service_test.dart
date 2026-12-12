import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wander_stamp/services/firebase_service.dart';
import 'package:wander_stamp/models/postcard.dart';
import 'package:wander_stamp/models/private_postcard.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FirebaseService service;
  late List<(String, Map<String, Object?>)> calls;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    calls = [];
    service = FirebaseService.forTest(
      firestore: firestore,
      call: (name, data) async {
        calls.add((name, data));
        return switch (name) {
          'submitPostcard' => {'publicId': 'public-8A2C'},
          'confirmPostcard' => {'feedbackToken': 'feedback-token'},
          _ => null,
        };
      },
    );
  });

  test('public tracker and topic stats read only public documents', () async {
    final timestamp = Timestamp.fromDate(DateTime.utc(2026, 1, 1));
    await firestore.collection('postcards').doc('private-ID').set({
      'receiverName': 'Test Recipient',
      'address': 'synthetic',
      'receiptToken': List.filled(43, 'A').join(),
      'topic': 'Private topic',
      'requestDate': timestamp,
    });
    await firestore.collection('postcardTracking').doc('public-ID').set({
      'trackingCode': '8A2C',
      'topic': 'Comfort',
      'requestDate': timestamp,
    });

    final tracking = (await service.getPublicPostcards().first).single;
    expect(tracking.id, 'public-ID');
    expect(tracking.warmthId, 'W-8A2C');
    expect(tracking, isA<PublicPostcard>());
    expect(tracking, isNot(isA<PrivatePostcard>()));
    expect(await service.getTopicStats(), {'Comfort': 1});

    final admin = (await service.getAdminPostcards().first).single;
    expect(admin.id, 'private-ID');
    expect(admin.address, 'synthetic');
    expect(admin.receiptToken, List.filled(43, 'A').join());
  });

  test('public read budget and exact old-ID lookup', () async {
    final collection = firestore.collection('postcardTracking');
    for (var i = 0; i < 105; i++) {
      await collection.doc('public-record-$i').set({
        'trackingCode': 'AB12',
        'topic': 'Comfort',
        'requestDate': Timestamp.fromDate(DateTime.utc(2026, 1, 1, 0, i)),
      });
    }
    final recent = await service.getPublicPostcards().first;
    expect(recent.length, 100);
    expect(recent.any((card) => card.id == 'public-record-0'), isFalse);
    expect(await service.getTopicStats(), {'Comfort': 100});
    final old = await service.lookupPublicPostcards('public-record-0').first;
    expect(old.single.id, 'public-record-0');
    final collisions = await service.lookupPublicPostcards('W-AB12').first;
    expect(collisions.length, 20);
    expect(await service.lookupPublicPostcards('bad/path').first, isEmpty);
  });

  test('submission uses the callable and returns only the public ID', () async {
    final id = await service.addRequest(
      'Test Recipient',
      'synthetic',
      'Comfort',
      requestType: RequestKind.gift,
      giftFromName: 'Test Sender',
      giftMessage: 'Test message',
      campaign: 'Spring Japan Trip',
      operationId: 'synthetic-operation',
    );

    expect(id, 'public-8A2C');
    expect(calls.map((call) => [call.$1, call.$2]).toList(), [
      [
        'submitPostcard',
        {
          'name': 'Test Recipient',
          'address': 'synthetic',
          'topic': 'Comfort',
          'requestType': 'gift',
          'giftFromName': 'Test Sender',
          'giftMessage': 'Test message',
          'campaign': 'Spring Japan Trip',
          'operationId': 'synthetic-operation',
        },
      ],
    ]);
    expect((await firestore.collection('postcards').get()).docs, isEmpty);
  });

  test('receipt confirmation and feedback use separate credentials', () async {
    final feedbackToken = await service.confirmPostcard('receipt-token');
    await service.updateReceiptFeedback(
      feedbackToken,
      reaction: '❤️',
      message: 'Thank you',
      showOnWall: false,
    );

    expect(calls.map((call) => [call.$1, call.$2]).toList(), [
      [
        'confirmPostcard',
        {'token': 'receipt-token', 'recover': true},
      ],
      [
        'submitPostcardFeedback',
        {
          'token': 'feedback-token',
          'reaction': '❤️',
          'message': 'Thank you',
          'showOnWall': false,
          'recover': true,
        },
      ],
    ]);
  });

  test('admin changes use the authenticated management callable', () async {
    await service.updateJourneyProgress('private-ID');
    await service.updateJourneyProgress(
      'private-ID',
      stage: 'writing',
      travelerNote: '',
      etaDays: 4,
    );
    await service.updateStatusWithLocation(
      'private-ID',
      'sent',
      lat: 1.25,
      lng: 4.5,
    );
    await service.updateStatus('private-ID', 'received');
    await service.deletePostcard('private-ID');

    expect(calls.map((call) => [call.$1, call.$2]).toList(), [
      [
        'managePostcard',
        {
          'id': 'private-ID',
          'action': 'progress',
          'stage': 'writing',
          'travelerNote': '',
          'etaDays': 4,
        },
      ],
      [
        'managePostcard',
        {
          'id': 'private-ID',
          'action': 'status',
          'status': 'sent',
          'lat': 1.25,
          'lng': 4.5,
        },
      ],
      [
        'managePostcard',
        {'id': 'private-ID', 'action': 'status', 'status': 'received'},
      ],
      [
        'managePostcard',
        {'id': 'private-ID', 'action': 'delete'},
      ],
    ]);
  });
}
