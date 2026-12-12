import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:wander_stamp/models/postcard.dart';
import 'package:wander_stamp/models/private_postcard.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() {
    firestore = FakeFirebaseFirestore();
  });

  test('shared lifecycle fixtures match the server contract', () {
    final fixture =
        jsonDecode(File('contracts/postcard-lifecycle.json').readAsStringSync())
            as Map<String, dynamic>;
    for (final state in fixture['states'] as List) {
      final stage = JourneyStage.values.byName(state['stage'] as String);
      expect(stage.status, state['status']);
    }
    for (final transition in fixture['transitions'] as List) {
      final from = JourneyStage.values.byName(transition['from'] as String);
      final to = JourneyStage.values.byName(transition['to'] as String);
      expect(from.canAdvanceTo(to), transition['allowed']);
    }
    for (final legacy in fixture['legacy'] as List) {
      expect(
        JourneyStage.decode(legacy['status'], legacy['stage']).name,
        legacy['expected'],
      );
    }
    expect(
      RequestKind.values.map((kind) => kind.name),
      fixture['requestKinds'],
    );
  });

  test('public decoder drops malformed fields and unconsented feedback', () {
    final postcard = PublicPostcard.fromData('legacy-AB12', {
      'receiverName': 'private-marker',
      'address': 'private-marker',
      'receiptToken': 'private-marker',
      'status': 'pending',
      'stage': 'received',
      'trackingCode': ['AB12'],
      'topic': 12,
      'requestDate': 'bad date',
      'lat': 1,
      'lng': 200,
      'etaDays': -2,
      'travelerPhotoUrl': 'http://example.test/photo',
      'recipientReaction': '❤️',
      'recipientMessage': 'private-marker',
      'showOnWall': true,
    });
    expect(postcard.warmthId, 'W-AB12');
    expect(postcard.lifecycle, JourneyStage.requested);
    expect(postcard.topic, 'General');
    expect(postcard.requestDate, isNull);
    expect(postcard.lat, isNull);
    expect(postcard.lng, isNull);
    expect(postcard.etaDays, isNull);
    expect(postcard.travelerPhotoUrl, isNull);
    expect(postcard.recipientMessage, isNull);
    expect(postcard.showOnWall, isFalse);
  });

  test('private decoder accepts legacy records without throwing', () {
    final postcard = PrivatePostcard.fromData('legacy', {
      'status': 'received',
      'stage': 'writing',
      'receiverName': {},
      'address': 42,
      'receiptToken': List.filled(43, 'A').join(),
      'requestType': [],
      'sentDate': false,
    });
    expect(postcard.lifecycle, JourneyStage.received);
    expect(postcard.address, isEmpty);
    expect(postcard.receiptToken, isNull);
    expect(postcard.requestKind, RequestKind.self);
    expect(postcard.sentDate, isNull);
  });

  group('PrivatePostcard Model Tests', () {
    test(
      'PrivatePostcard.fromFirestore should create a valid PrivatePostcard object',
      () async {
        final now = DateTime.now();
        final timestamp = Timestamp.fromDate(now);

        final docRef = await firestore.collection('postcards').add({
          'receiverName': 'Leo',
          'address': '123 Main St',
          'topic': 'Snow',
          'status': 'sent',
          'requestType': 'gift',
          'giftFromName': 'Maya',
          'giftMessage': 'You got this!',
          'campaign': 'Spring Japan Trip',
          'stage': 'sent',
          'requestDate': timestamp,
          'sentDate': timestamp,
          'lat': 35.6895,
          'lng': 139.6917,
          'sentCity': 'Tokyo, Japan',
          'travelerNote': 'Wrote this at sunset.',
          'travelerPhotoUrl': 'https://example.com/photo.jpg',
          'etaDays': 3,
          'recipientReaction': '❤️',
          'recipientMessage': 'Loved it',
          'showOnWall': true,
        });
        final doc = await docRef.get();

        final postcard = PrivatePostcard.fromFirestore(doc);

        expect(postcard.id, doc.id);
        expect(postcard.receiverName, 'Leo');
        expect(postcard.address, '123 Main St');
        expect(postcard.topic, 'Snow');
        expect(postcard.status, 'sent');
        expect(postcard.requestKind, RequestKind.gift);
        expect(postcard.giftFromName, 'Maya');
        expect(postcard.giftMessage, 'You got this!');
        expect(postcard.campaign, 'Spring Japan Trip');
        expect(postcard.stage, 'sent');
        expect(postcard.requestDate, now);
        expect(postcard.sentDate, now);
        expect(postcard.lat, 35.6895);
        expect(postcard.lng, 139.6917);
        expect(postcard.sentCity, 'Tokyo, Japan');
        expect(postcard.travelerNote, 'Wrote this at sunset.');
        expect(postcard.travelerPhotoUrl, 'https://example.com/photo.jpg');
        expect(postcard.etaDays, 3);
        expect(postcard.recipientReaction, '❤️');
        expect(postcard.recipientMessage, 'Loved it');
        expect(postcard.showOnWall, true);
      },
    );

    test(
      'PrivatePostcard.fromFirestore should handle null values and defaults',
      () async {
        final docRef = await firestore.collection('postcards').add({});
        final doc = await docRef.get();

        final postcard = PrivatePostcard.fromFirestore(doc);

        expect(postcard.id, doc.id);
        expect(postcard.receiverName, 'Anonymous');
        expect(postcard.address, '');
        expect(postcard.topic, 'General');
        expect(postcard.status, 'pending');
        expect(postcard.requestKind, RequestKind.self);
        expect(postcard.stage, 'requested');
        expect(postcard.requestDate, isNull);
        expect(postcard.lat, isNull);
        expect(postcard.showOnWall, false);
      },
    );

    test('short IDs should be safe for short and standard document IDs', () {
      final short = PrivatePostcard(
        id: 'a1',
        receiverName: 'Leo',
        address: 'Address',
        topic: 'Topic',
        lifecycle: JourneyStage.requested,
      );
      final standard = PrivatePostcard(
        id: 'postcard-id-8a2c',
        receiverName: 'Leo',
        address: 'Address',
        topic: 'Topic',
        lifecycle: JourneyStage.requested,
      );

      expect(short.shortId, 'A1');
      expect(short.warmthId, 'W-A1');
      expect(standard.shortId, '8A2C');
      expect(standard.warmthId, 'W-8A2C');
    });
  });
}
