import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wander_stamp/models/postcard.dart';
import 'package:wander_stamp/widgets/wall_of_warmth.dart';

void main() {
  group('WallOfWarmth Widget Tests', () {
    testWidgets('renders nothing when no eligible messages', (tester) async {
      final postcards = [
        PublicPostcard(
          id: 'a',
          topic: 'Topic',
          lifecycle: JourneyStage.received,
          showOnWall: false,
          recipientReaction: '❤️',
          recipientMessage: 'Hello',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: WallOfWarmth(postcards: postcards)),
        ),
      );

      expect(find.text("Wall of Warmth"), findsNothing);
    });

    testWidgets('renders up to six eligible messages', (tester) async {
      final postcards = List.generate(
        7,
        (i) => PublicPostcard(
          id: 'postcard-id-$i',
          topic: 'Topic',
          lifecycle: JourneyStage.received,
          showOnWall: true,
          recipientReaction: '😊',
          recipientMessage: 'Message $i',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: WallOfWarmth(postcards: postcards)),
        ),
      );

      expect(find.text("Wall of Warmth"), findsOneWidget);
      expect(find.text("Shared reactions from recipients"), findsOneWidget);
      expect(find.textContaining("Message"), findsNWidgets(6));
      expect(find.text("Message 6"), findsNothing);
    });

    testWidgets('renders short document IDs without crashing', (tester) async {
      final postcards = [
        PublicPostcard(
          id: 'xy',
          topic: 'Topic',
          lifecycle: JourneyStage.received,
          showOnWall: true,
          recipientReaction: '😊',
          recipientMessage: 'Short ID message',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: WallOfWarmth(postcards: postcards)),
        ),
      );

      expect(find.textContaining("W-XY"), findsOneWidget);
      expect(find.text("Short ID message"), findsOneWidget);
    });
  });
}
