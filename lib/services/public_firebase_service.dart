import '../models/postcard.dart';
import 'firebase_service.dart';

/// Public application surface: no admin collection reads or management calls.
final class PublicFirebaseService {
  final FirebaseService _service;

  PublicFirebaseService() : _service = FirebaseService();

  Stream<List<PublicPostcard>> getPublicPostcards() =>
      _service.getPublicPostcards();

  Stream<List<PublicPostcard>> lookupPublicPostcards(String query) =>
      _service.lookupPublicPostcards(query);

  Future<Map<String, int>> getTopicStats() => _service.getTopicStats();

  Future<String> addRequest(
    String name,
    String address,
    String topic, {
    RequestKind requestType = RequestKind.self,
    String? giftFromName,
    String? giftMessage,
    String? campaign,
    String? operationId,
  }) => _service.addRequest(
    name,
    address,
    topic,
    requestType: requestType,
    giftFromName: giftFromName,
    giftMessage: giftMessage,
    campaign: campaign,
    operationId: operationId,
  );

  Future<String> confirmPostcard(String token) =>
      _service.confirmPostcard(token);

  Future<void> updateReceiptFeedback(
    String token, {
    required String reaction,
    required String message,
    required bool showOnWall,
  }) => _service.updateReceiptFeedback(
    token,
    reaction: reaction,
    message: message,
    showOnWall: showOnWall,
  );
}
