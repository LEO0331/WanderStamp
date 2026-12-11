import 'package:cloud_firestore/cloud_firestore.dart';

import 'postcard.dart';

final class PrivatePostcard {
  final String id;
  final String? trackingCode;
  final String? receiptToken;
  final String receiverName;
  final String address;
  final String topic;
  final RequestKind requestKind;
  final String? giftFromName;
  final String? giftMessage;
  final String? campaign;
  final JourneyStage lifecycle;
  final DateTime? requestDate;
  final DateTime? sentDate;
  final double? lat;
  final double? lng;
  final String? sentCity;
  final String? travelerNote;
  final String? travelerPhotoUrl;
  final int? etaDays;
  final String? recipientReaction;
  final String? recipientMessage;
  final bool showOnWall;

  const PrivatePostcard({
    required this.id,
    this.trackingCode,
    this.receiptToken,
    required this.receiverName,
    required this.address,
    required this.topic,
    this.requestKind = RequestKind.self,
    this.giftFromName,
    this.giftMessage,
    this.campaign,
    required this.lifecycle,
    this.requestDate,
    this.sentDate,
    this.lat,
    this.lng,
    this.sentCity,
    this.travelerNote,
    this.travelerPhotoUrl,
    this.etaDays,
    this.recipientReaction,
    this.recipientMessage,
    this.showOnWall = false,
  });

  String get status => lifecycle.status;
  String get stage => lifecycle.name;
  String get shortId => PostcardFields.shortId(id, trackingCode);
  String get warmthId => 'W-$shortId';

  factory PrivatePostcard.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) => PrivatePostcard.fromData(doc.id, doc.data() ?? {});

  factory PrivatePostcard.fromData(String id, Map<String, Object?> data) {
    final lifecycle = JourneyStage.decode(data['status'], data['stage']);
    final token = PostcardFields.text(data['receiptToken']);
    return PrivatePostcard(
      id: id,
      trackingCode: PostcardFields.trackingCode(data['trackingCode']),
      receiptToken:
          lifecycle != JourneyStage.received &&
              token != null &&
              RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(token)
          ? token
          : null,
      receiverName: PostcardFields.text(data['receiverName']) ?? 'Anonymous',
      address: PostcardFields.text(data['address']) ?? '',
      topic: PostcardFields.text(data['topic']) ?? 'General',
      requestKind: RequestKind.decode(data['requestType']),
      giftFromName: PostcardFields.text(data['giftFromName']),
      giftMessage: PostcardFields.text(data['giftMessage']),
      campaign: PostcardFields.text(data['campaign']),
      lifecycle: lifecycle,
      requestDate: PostcardFields.date(data['requestDate']),
      sentDate: PostcardFields.date(data['sentDate']),
      lat: PostcardFields.coordinate(data['lat'], 90),
      lng: PostcardFields.coordinate(data['lng'], 180),
      sentCity: PostcardFields.text(data['sentCity']),
      travelerNote: PostcardFields.text(data['travelerNote']),
      travelerPhotoUrl: PostcardFields.photo(data['travelerPhotoUrl']),
      etaDays: PostcardFields.eta(data['etaDays']),
      recipientReaction: PostcardFields.text(data['recipientReaction']),
      recipientMessage: PostcardFields.text(data['recipientMessage']),
      showOnWall: data['showOnWall'] == true,
    );
  }
}
