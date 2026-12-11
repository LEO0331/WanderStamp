import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:wander_stamp/views/tracking_map_view.dart';
import 'package:wander_stamp/models/postcard.dart';

class OfflineTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(TileProvider.transparentImage);
  }
}

void main() {
  group('WanderMap Widget Tests', () {
    testWidgets('uses public OpenStreetMap tiles without an API key', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: WanderMap(
            postcards: const <PublicPostcard>[],
            tileProvider: OfflineTileProvider(),
          ),
        ),
      );

      final tileLayer = tester.widget<TileLayer>(find.byType(TileLayer));
      expect(
        tileLayer.urlTemplate,
        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      );
      expect(tileLayer.urlTemplate, isNot(contains('carto')));
    });

    testWidgets('should render FlutterMap with markers', (
      WidgetTester tester,
    ) async {
      final postcards = [
        PublicPostcard(
          id: '1234',
          topic: 'Travel',
          lifecycle: JourneyStage.sent,
          lat: 25.0,
          lng: 121.0,
          sentCity: 'Taipei',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: WanderMap(
            postcards: postcards,
            tileProvider: OfflineTileProvider(),
          ),
        ),
      );

      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.byType(MarkerLayer), findsOneWidget);

      // Check marker icon
      expect(find.byIcon(Icons.location_on), findsOneWidget);
    });

    testWidgets('should show info sheet on marker tap', (
      WidgetTester tester,
    ) async {
      final postcards = [
        PublicPostcard(
          id: 'testid1234',
          topic: 'Travel',
          lifecycle: JourneyStage.sent,
          lat: 25.0,
          lng: 121.0,
          sentCity: 'Taipei',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: WanderMap(
            postcards: postcards,
            tileProvider: OfflineTileProvider(),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.location_on));
      await tester.pumpAndSettle();

      expect(find.textContaining("Sent from Taipei"), findsOneWidget);
      expect(find.text("ID: W-1234"), findsOneWidget);
    });
  });
}
