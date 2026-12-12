import 'package:cloud_firestore/cloud_firestore.dart';

enum JourneyStage {
  requested,
  writing,
  packed,
  sent,
  received;

  String get status => switch (this) {
    sent => 'sent',
    received => 'received',
    _ => 'pending',
  };

  bool canAdvanceTo(JourneyStage target) =>
      this == target ||
      (index < sent.index &&
          target.index > index &&
          target.index <= sent.index) ||
      (this == sent && target == received);

  static JourneyStage decode(Object? status, Object? stage) {
    if (status == 'sent') return sent;
    if (status == 'received') return received;
    return switch (stage) {
      'writing' => writing,
      'packed' => packed,
      _ => requested,
    };
  }
}

enum RequestKind {
  self,
  gift;

  static RequestKind decode(Object? value) => value == 'gift' ? gift : self;
}

// Explicit compatibility decoding: malformed optional fields are discarded,
// not cast blindly. No raw document map is retained on either model.
abstract final class PostcardFields {
  static String? text(Object? value) => value is String ? value : null;

  static String? trackingCode(Object? value) =>
      value is String && RegExp(r'^[A-Z0-9]{1,4}$').hasMatch(value)
      ? value
      : null;

  static DateTime? date(Object? value) =>
      value is Timestamp ? value.toDate() : null;

  static double? coordinate(Object? value, double max) =>
      value is num && value.isFinite && value.abs() <= max
      ? value.toDouble()
      : null;

  static int? eta(Object? value) =>
      value is int && value >= 0 && value <= 365 ? value : null;

  static String? photo(Object? value) {
    if (value is! String) return null;
    final uri = Uri.tryParse(value);
    return uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty
        ? value
        : null;
  }

  static String shortId(String id, String? code) =>
      code ?? (id.length < 4 ? id : id.substring(id.length - 4)).toUpperCase();
}

final class PublicPostcard {
  final String id;
  final String? trackingCode;
  final String topic;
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

  const PublicPostcard({
    required this.id,
    this.trackingCode,
    required this.topic,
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

  factory PublicPostcard.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) => PublicPostcard.fromData(doc.id, doc.data() ?? {});

  factory PublicPostcard.fromData(String id, Map<String, Object?> data) {
    final lifecycle = JourneyStage.decode(data['status'], data['stage']);
    final lat = PostcardFields.coordinate(data['lat'], 90);
    final lng = PostcardFields.coordinate(data['lng'], 180);
    final reaction = PostcardFields.text(data['recipientReaction']);
    final message = PostcardFields.text(data['recipientMessage']);
    final consent =
        lifecycle == JourneyStage.received &&
        data['showOnWall'] == true &&
        const {'❤️', '😊', '🥹', '🌟'}.contains(reaction) &&
        (message?.trim().isNotEmpty ?? false);
    final city = PostcardFields.text(data['sentCity']);
    return PublicPostcard(
      id: id,
      trackingCode: PostcardFields.trackingCode(data['trackingCode']),
      topic: PostcardFields.text(data['topic']) ?? 'General',
      campaign: PostcardFields.text(data['campaign']),
      lifecycle: lifecycle,
      requestDate: PostcardFields.date(data['requestDate']),
      sentDate: PostcardFields.date(data['sentDate']),
      lat: lat != null && lng != null ? (lat * 4).round() / 4 : null,
      lng: lat != null && lng != null ? (lng * 4).round() / 4 : null,
      sentCity:
          city != null &&
              !RegExp(
                r'^[+-]?\d+(?:\.\d+)?\s*,\s*[+-]?\d+(?:\.\d+)?$',
              ).hasMatch(city)
          ? city
          : null,
      travelerNote: PostcardFields.text(data['travelerNote']),
      travelerPhotoUrl: PostcardFields.photo(data['travelerPhotoUrl']),
      etaDays: PostcardFields.eta(data['etaDays']),
      recipientReaction: consent ? reaction : null,
      recipientMessage: consent ? message : null,
      showOnWall: consent,
    );
  }
}
