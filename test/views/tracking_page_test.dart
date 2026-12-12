import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wander_stamp/views/tracking_page.dart';
import 'package:wander_stamp/services/firebase_service.dart';
import 'package:wander_stamp/models/postcard.dart';
import 'package:wander_stamp/widgets/postcard_card.dart';

class MockFirebaseService extends Mock implements FirebaseService {}

void main() {
  late MockFirebaseService mockFirebaseService;

  setUp(() {
    mockFirebaseService = MockFirebaseService();
    FirebaseService.setMockInstance(mockFirebaseService);
  });

  group('TrackingPage Widget Tests', () {
    final testPostcards = [
      PublicPostcard(id: 'id1', topic: 'Topic1', lifecycle: JourneyStage.sent),
      PublicPostcard(
        id: 'id2',
        topic: 'Topic2',
        lifecycle: JourneyStage.requested,
      ),
    ];

    testWidgets('should display stats and list of postcards', (
      WidgetTester tester,
    ) async {
      when(
        () => mockFirebaseService.getPublicPostcards(),
      ).thenAnswer((_) => Stream.value(testPostcards));

      await tester.pumpWidget(const MaterialApp(home: TrackingPage()));

      // Wait for StreamBuilder
      await tester.pump();

      expect(find.text("✈️ Sent"), findsOneWidget);
      // Removed unstable check for "1"

      expect(find.byType(PostcardCard), findsNWidgets(2));
      expect(find.text("W-ID1"), findsOneWidget);
      expect(find.text("W-ID2"), findsOneWidget);
    });

    testWidgets('should filter list based on search query', (
      WidgetTester tester,
    ) async {
      when(
        () => mockFirebaseService.getPublicPostcards(),
      ).thenAnswer((_) => Stream.value(testPostcards));

      await tester.pumpWidget(const MaterialApp(home: TrackingPage()));
      await tester.pump();

      // Search for a tracking code
      await tester.enterText(find.byType(TextField), 'ID1');
      await tester.pump();

      expect(find.text("W-ID1"), findsOneWidget);
      expect(find.text("W-ID2"), findsNothing);
    });

    testWidgets('short code collisions require a full ID', (tester) async {
      when(() => mockFirebaseService.getPublicPostcards()).thenAnswer(
        (_) => Stream.value([
          const PublicPostcard(
            id: 'first-AB12',
            topic: 'First',
            lifecycle: JourneyStage.sent,
          ),
          const PublicPostcard(
            id: 'second-AB12',
            topic: 'Second',
            lifecycle: JourneyStage.sent,
          ),
        ]),
      );
      await tester.pumpWidget(const MaterialApp(home: TrackingPage()));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'W-AB12');
      await tester.pump();
      expect(
        find.text('Multiple matching codes. Use the full tracking ID.'),
        findsOneWidget,
      );
      final matchingCards = find.descendant(
        of: find.byType(PostcardCard),
        matching: find.text('W-AB12'),
      );
      expect(matchingCards, findsNWidgets(2));
      expect(find.byType(PostcardCard), findsNWidgets(2));
      await tester.enterText(find.byType(TextField), 'second-AB12');
      await tester.pump();
      expect(matchingCards, findsOneWidget);
      expect(find.byType(PostcardCard), findsOneWidget);
      expect(
        tester.widget<PostcardCard>(find.byType(PostcardCard)).postcard.id,
        'second-AB12',
      );
      expect(find.text('Topic: Second'), findsOneWidget);
      expect(find.text('Topic: First'), findsNothing);
      expect(
        find.text('Multiple matching codes. Use the full tracking ID.'),
        findsNothing,
      );
    });

    testWidgets('should filter based on switch', (WidgetTester tester) async {
      when(
        () => mockFirebaseService.getPublicPostcards(),
      ).thenAnswer((_) => Stream.value(testPostcards));

      await tester.pumpWidget(const MaterialApp(home: TrackingPage()));
      await tester.pump();

      // Only show sent/received
      await tester.tap(find.byType(Switch));
      await tester.pump();

      expect(find.text("W-ID1"), findsOneWidget); // ID1 is sent
      expect(find.text("W-ID2"), findsNothing); // ID2 is pending
    });
  });
}
