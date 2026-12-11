import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';
import 'package:wander_stamp/main.dart';
import 'package:wander_stamp/models/postcard.dart';
import 'package:wander_stamp/providers/auth_provider.dart';
import 'package:wander_stamp/services/firebase_service.dart';

class MockFirebaseService extends Mock implements FirebaseService {}

class MockAuthProvider extends Mock implements AuthProvider {}

void main() {
  registerFallbackValue(RequestKind.self);
  const receiptToken = 'Abcdefghijklmnopqrstuvwxyz0123456789_-AbCde';
  PatrolBinding.ensureInitialized(NativeAutomatorConfig());

  late MockFirebaseService mockFirebaseService;
  late MockAuthProvider mockAuthProvider;

  final postcards = <PublicPostcard>[
    PublicPostcard(
      id: 'test-postcard-1-8A2C',
      topic: 'Comfort (溫暖與安慰)',
      lifecycle: JourneyStage.requested,
      requestDate: DateTime(2026, 4, 1),
    ),
    PublicPostcard(
      id: 'test-postcard-2-9B7D',
      topic: 'Travel Story (旅行故事)',
      lifecycle: JourneyStage.sent,
      sentDate: DateTime(2026, 4, 2),
      lat: 35.6764,
      lng: 139.65,
      sentCity: 'Tokyo',
    ),
    PublicPostcard(
      id: 'request-id-1234',
      topic: 'Inspiration (勇氣與啟發)',
      lifecycle: JourneyStage.requested,
      requestDate: DateTime(2026, 4, 3),
    ),
  ];

  setUp(() {
    mockFirebaseService = MockFirebaseService();
    mockAuthProvider = MockAuthProvider();
    FirebaseService.setMockInstance(mockFirebaseService);

    when(() => mockAuthProvider.user).thenReturn(null);
    when(
      () => mockFirebaseService.getTopicStats(),
    ).thenAnswer((_) async => {'Comfort (溫暖與安慰)': 1});
    when(
      () => mockFirebaseService.getPublicPostcards(),
    ).thenAnswer((_) => Stream.value(postcards));
    when(
      () => mockFirebaseService.lookupPublicPostcards(any()),
    ).thenAnswer((_) => Stream.value(postcards));
    when(
      () => mockFirebaseService.addRequest(
        any(),
        any(),
        any(),
        requestType: any(named: 'requestType'),
        giftFromName: any(named: 'giftFromName'),
        giftMessage: any(named: 'giftMessage'),
        campaign: any(named: 'campaign'),
        operationId: any(named: 'operationId'),
      ),
    ).thenAnswer((_) async => 'request-id-1234');
    when(
      () => mockFirebaseService.confirmPostcard(receiptToken),
    ).thenAnswer((_) async => 'test-feedback-token');
    when(
      () => mockFirebaseService.updateReceiptFeedback(
        any(),
        reaction: any(named: 'reaction'),
        message: any(named: 'message'),
        showOnWall: any(named: 'showOnWall'),
      ),
    ).thenAnswer((_) async {});
  });

  Widget buildApp() {
    return ChangeNotifierProvider<AuthProvider>.value(
      value: mockAuthProvider,
      child: const WanderStampApp(),
    );
  }

  patrolTest('e2e: tracking and receipt confirmation (mobile patrol)', (
    $,
  ) async {
    await $.pumpWidgetAndSettle(buildApp());

    expect(find.text('How WanderStamp works'), findsOneWidget);

    await $('Track').tap();
    await $.pumpAndSettle();

    expect(find.text('✈️ Sent'), findsOneWidget);
    expect(find.text('W-8A2C'), findsOneWidget);

    await $(find.byTooltip('Switch to Map')).tap();
    await $.pumpAndSettle();
    expect(find.byTooltip('Switch to List'), findsOneWidget);

    await $('Received').tap();
    await $.pumpAndSettle();
    expect(find.text('Did you receive a postcard?'), findsOneWidget);

    await $(TextField).first.enterText(receiptToken);
    await $('Confirm Arrival ❤️').tap();
    await $.pumpAndSettle();

    expect(find.text('You made my day!'), findsOneWidget);
    verify(() => mockFirebaseService.confirmPostcard(receiptToken)).called(1);
  });

  patrolTest('e2e: request success opens tracking (mobile patrol)', ($) async {
    await $.pumpWidgetAndSettle(buildApp());

    await $(TextField).first.enterText('Charlie');
    await $(DropdownButtonFormField<String>).first.tap();
    await $.pumpAndSettle();
    await $('Inspiration (勇氣與啟發)').last.tap();
    await $.pumpAndSettle();

    await $('Continue to Address').scrollTo();
    await $('Continue to Address').tap();
    await $.pumpAndSettle();

    await $(TextField).first.enterText('Berlin, Germany');
    await $('Send Warmth Request').scrollTo();
    await $('Send Warmth Request').tap();
    await $.pump(const Duration(milliseconds: 900));

    expect(find.text('Warmth Requested!'), findsOneWidget);
    expect(find.text('W-1234'), findsOneWidget);
    verify(
      () => mockFirebaseService.addRequest(
        'Charlie',
        'Berlin, Germany',
        'Inspiration (勇氣與啟發)',
        requestType: RequestKind.self,
        giftFromName: null,
        giftMessage: null,
        campaign: null,
        operationId: any(named: 'operationId'),
      ),
    ).called(1);

    await $('Open Tracking').tap();
    await $.pump(const Duration(milliseconds: 600));
    expect(find.text('W-1234'), findsOneWidget);
  });
}
