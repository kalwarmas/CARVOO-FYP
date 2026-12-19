import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carvoo/widgets/live_tracking/ride_status_panel.dart';

Map<String, dynamic> _ride() => {
      '_id': 'r1',
      'riderEmail': 'driver@maju.edu.pk',
      'pickupLocation': 'Gulshan-e-Iqbal, Karachi',
      'destination': 'Clifton, Karachi',
      'departureTime': 'Today at 6:30 PM',
      'status': 'accepted',
      'totalSeats': 4,
      'routePreference': 'flexible',
      'passengers': ['p1@maju.edu.pk', 'p2@maju.edu.pk'],
      'boardedPassengers': [],
      'droppedPassengers': [],
      'arrivedAt': [],
      'riderDetails': {
        'p1@maju.edu.pk': {'riderName': 'Hamza', 'seats': 1, 'pickupLocation': 'Gulistan-e-Jauhar, Karachi', 'destination': 'DHA Phase 5, Karachi'},
        'p2@maju.edu.pk': {'riderName': 'Sara', 'seats': 1, 'pickupLocation': 'Malir, Karachi', 'destination': 'PECHS, Karachi'},
      },
    };

Widget _panel({required bool isDriver, required bool fullScreen, String me = 'p1@maju.edu.pk', Future<void> Function()? onRefresh}) {
  final ride = _ride();
  final panel = RideStatusPanel(
          fullScreen: fullScreen,
          isDriver: isDriver,
          isAccepted: true,
          isStarted: !fullScreen,
          iHaveBoarded: false,
          iAmArrived: false,
          iAmDropped: false,
          canEnd: false,
          otherUserName: 'Hamza',
          statusText: isDriver ? 'Ready to Start' : 'Waiting for driver',
          currentlyOccupied: 0,
          totalCap: 4,
          rideData: ride,
          activePassengers: ride['passengers'] as List,
          myName: 'Me',
          myEmail: isDriver ? 'driver@maju.edu.pk' : me,
          rideId: 'r1',
          processingActionId: null,
          onBoardRide: () {},
          onStartRide: () {},
          onEndRide: () {},
          onDropOffPassenger: (_) {},
          onConfirmKickPassenger: (_) {},
          onDriverArriveForPassenger: (_) {},
        );
  return MaterialApp(
    home: Scaffold(
      body: onRefresh != null
          ? RefreshIndicator(onRefresh: onRefresh, child: panel)
          : Stack(children: [panel]),
    ),
  );
}

void main() {
  testWidgets('driver pre-start panel is full screen with Start and passengers', (tester) async {
    await tester.pumpWidget(_panel(isDriver: true, fullScreen: true));
    expect(find.byType(DraggableScrollableSheet), findsNothing);
    expect(find.text('Start'), findsOneWidget);
    expect(find.textContaining('Live location is off'), findsOneWidget);
    expect(find.text('Hamza'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Chat'), 250);
    expect(find.text('Chat'), findsOneWidget);
  });

  testWidgets('passenger pre-start panel shows only their own pickup and drop', (tester) async {
    await tester.pumpWidget(_panel(isDriver: false, fullScreen: true));
    expect(find.byType(DraggableScrollableSheet), findsNothing);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('YOUR PICKUP'), findsOneWidget);
    expect(find.text('Gulistan-e-Jauhar, Karachi'), findsOneWidget);
    expect(find.text('Malir, Karachi'), findsNothing);
    expect(find.text('1 other rider'), findsOneWidget);
  });

  testWidgets('after start the panel is a draggable sheet over the map', (tester) async {
    await tester.pumpWidget(_panel(isDriver: true, fullScreen: false));
    expect(find.byType(DraggableScrollableSheet), findsOneWidget);
    final credit = find.text('OpenStreetMap');
    final list = find.byType(ListView).first;
    void checkGap() {
      expect(tester.getTopLeft(list).dy - tester.getBottomRight(credit).dy, closeTo(4, 0.1));
    }
    checkGap();
    await tester.drag(list, const Offset(0, -100));
    await tester.pumpAndSettle();
    checkGap();
    expect(find.textContaining('Live location is off'), findsNothing);
  });

  for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('pull-to-refresh on the full-screen panel completes and springs back ($kind)', (tester) async {
      int refreshes = 0;
      await tester.pumpWidget(_panel(
        isDriver: false,
        fullScreen: true,
        onRefresh: () async { refreshes++; },
      ));
      final header = find.text('Hamza');
      final before = tester.getTopLeft(header);

      await tester.fling(find.byType(ListView), const Offset(0, 400), 1200, deviceKind: kind);
      await tester.pumpAndSettle();

      expect(refreshes, 1);
      expect(find.byType(RefreshProgressIndicator), findsNothing);
      expect(tester.getTopLeft(header), before); // no stuck gap above the panel
    });
  }
}
