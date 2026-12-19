import 'dart:convert';

import 'package:fivekmrun_flutter/constants.dart' as constants;
import 'package:fivekmrun_flutter/events/event_results_page.dart';
import 'package:fivekmrun_flutter/home.dart';
import 'package:fivekmrun_flutter/offline_chart/offline_chart_details_page.dart';
import 'package:fivekmrun_flutter/offline_chart/selfie_week_results_page.dart';
import 'package:fivekmrun_flutter/state/authentication_resource.dart';
import 'package:fivekmrun_flutter/state/run_model.dart';
import 'package:fivekmrun_flutter/state/runs_resource.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../localized_app.dart';

const _userId = 4242;
const _eventId = 1234;

List<Map<String, dynamic>> _results() => [
      {
        "u_name": "Me",
        "u_surname": "Runner",
        "r_uid": _userId,
        "r_time": 1004,
        "r_finish_pos": 1,
        "u_sex": "m",
      },
    ];

Run _run({RunType type = RunType.official}) => Run(
      eventId: type == RunType.selfie ? null : _eventId,
      date: DateTime(2024, 5, 4),
      time: "16:44",
      location: "Южен Парк",
      position: 80,
      pace: "03:20",
      speed: "17.93",
      runType: type,
      distance: 5000,
      totalTime: "16:44",
      // Uploaded the Monday after the run, so it counts for the next week.
      uploadDate: type == RunType.selfie ? DateTime(2024, 5, 6) : null,
    );

/// One runner, as the selfie weekly endpoint answers.
String _selfieWeek() => jsonEncode({
      "runners": [
        {
          "u_name": "Selfie",
          "u_surname": "Runner",
          "s_uid": _userId,
          "s_time": 1004,
          "s_total_elapsed_time": 1010,
          "s_finish_pos": 1,
          "u_runs_s": 3,
          "u_sex": "m",
          "s_type": 1,
          "s_start_location": "43.2,27.9",
          "s_elevation_loss": 0,
          "s_elevation_gained": 0,
          "s_elevation_gained_total": 0,
          "s_map": "abc",
          "s_distance": 5000,
          "s_total_distance": 5000,
          "s_start_date": "2024-05-04 09:00:00",
          "s_strava_link": null,
        },
      ],
    });

/// URLs requested during the current test.
final List<Uri> requests = [];

/// A 200 response labelled as JSON, which is how the server labels its error
/// pages too.
http.Response _jsonResponse(String body, {int status = 200}) =>
    http.Response.bytes(utf8.encode(body), status,
        headers: {"content-type": "application/json; charset=utf-8"});

/// Answers every HTTP request made inside [body] with the fake results, or with
/// [answer] if given.
Future<void> withFakeResults(Future<void> Function() body,
    {http.Response Function()? answer}) {
  requests.clear();
  return http.runWithClient(
    body,
    () => MockClient((request) async {
      requests.add(request.url);
      if (answer != null) return answer();
      final selfie =
          request.url.toString().startsWith(constants.offlineChartEndpointUrl);
      return _jsonResponse(selfie ? _selfieWeek() : jsonEncode(_results()));
    }),
  );
}

/// Shows the real Runs tab with [run]'s details page open.
Future<void> openRunDetails(WidgetTester tester, Run run,
    {Locale locale = const Locale('bg'),
    Size screen = const Size(412, 915)}) async {
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final authRes = AuthenticationResource();
  await authRes.authenticateWithUserId(_userId);
  final navigatorKey = GlobalKey<NavigatorState>();

  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: authRes),
      // Not loading, so the runs list doesn't show an endless spinner.
      ChangeNotifierProvider(create: (_) => RunsResource()..loading = false),
    ],
    child: localizedApp(
      TabNavigator(navigatorKey: navigatorKey, routes: runsTabRoutes),
      locale: locale,
    ),
  ));
  navigatorKey.currentState!.pushNamed("/run-details", arguments: run);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets("the button opens the run's event results", (tester) async {
    await withFakeResults(() async {
      await openRunDetails(tester, _run());

      await tester.tap(find.text("Пълно класиране"));
      await tester.pumpAndSettle();

      expect(find.byType(EventResultsPage), findsOneWidget);
      // The details page also loads these results for its gauge.
      expect(requests.toSet(),
          {Uri.parse("${constants.resultEventsUrl}$_eventId")});
    });
  });

  testWidgets('back from the results returns to the run details',
      (tester) async {
    await withFakeResults(() async {
      await openRunDetails(tester, _run());

      await tester.tap(find.text("Пълно класиране"));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();

      expect(find.byType(EventResultsPage), findsNothing);
      expect(find.text("Пълно класиране"), findsOneWidget);
    });
  });

  testWidgets('the button can be reached in landscape', (tester) async {
    await withFakeResults(() async {
      await openRunDetails(tester, _run(), screen: const Size(915, 412));

      await tester.ensureVisible(find.text("Пълно класиране"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Пълно класиране"));
      await tester.pumpAndSettle();

      expect(find.byType(EventResultsPage), findsOneWidget);
    });
  });

  testWidgets('the button is labelled in English', (tester) async {
    await withFakeResults(() async {
      await openRunDetails(tester, _run(), locale: const Locale('en'));

      expect(find.text("Full results"), findsOneWidget);
    });
  });

  testWidgets('a selfie run opens the results of the week it was uploaded in',
      (tester) async {
    await withFakeResults(() async {
      await openRunDetails(tester, _run(type: RunType.selfie));

      await tester.tap(find.text("Пълно класиране"));
      await tester.pumpAndSettle();

      expect(find.text("Selfie Runner"), findsOneWidget);
      // Week 19 is the upload's, the run itself was in week 18.
      expect(requests,
          [Uri.parse("${constants.offlineChartEndpointUrl}2024/19")]);
    });
  });

  testWidgets('back from the selfie results returns to the run details',
      (tester) async {
    await withFakeResults(() async {
      await openRunDetails(tester, _run(type: RunType.selfie));

      await tester.tap(find.text("Пълно класиране"));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();

      expect(find.byType(SelfieWeekResultsPage), findsNothing);
      expect(find.text("Пълно класиране"), findsOneWidget);
    });
  });

  testWidgets('a selfie result with a map opens its details', (tester) async {
    await withFakeResults(() async {
      await openRunDetails(tester, _run(type: RunType.selfie));
      await tester.tap(find.text("Пълно класиране"));
      await tester.pumpAndSettle();

      await tester.tap(find.text("Selfie Runner"));
      // Not pumpAndSettle: the map never loads in tests, so it keeps spinning.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      tester.takeException(); // the map image request fails in tests

      expect(find.byType(OfflineChartDetailsPage), findsOneWidget);
    });
  });

  final failures = <String, http.Response Function()>{
    "there is no connection": () => throw http.ClientException("offline"),
    "the server fails": () => _jsonResponse("{}", status: 500),
    // What the server sends for a week with no uploads.
    "the response is unreadable": () =>
        _jsonResponse("<br />\n<b>Notice</b>: ..."),
  };
  for (final failure in failures.entries) {
    testWidgets('the selfie results show an error when ${failure.key}',
        (tester) async {
      await withFakeResults(answer: failure.value, () async {
        await openRunDetails(tester, _run(type: RunType.selfie));

        await tester.tap(find.text("Пълно класиране"));
        await tester.pumpAndSettle();

        expect(find.text("Резултатите не можаха да се заредят"),
            findsOneWidget);
        expect(find.text("Опитай отново"), findsOneWidget);
        expect(find.text("Няма резултати"), findsNothing);
      });
    });
  }

  testWidgets('retrying loads the selfie results', (tester) async {
    var offline = true;
    await withFakeResults(answer: () {
      if (offline) throw http.ClientException("offline");
      return _jsonResponse(_selfieWeek());
    }, () async {
      await openRunDetails(tester, _run(type: RunType.selfie));
      await tester.tap(find.text("Пълно класиране"));
      await tester.pumpAndSettle();

      offline = false;
      await tester.tap(find.text("Опитай отново"));
      await tester.pumpAndSettle();

      expect(find.text("Selfie Runner"), findsOneWidget);
      expect(find.text("Опитай отново"), findsNothing);
      expect(requests, hasLength(2));
    });
  });

  testWidgets('an empty week shows that there are no results', (tester) async {
    await withFakeResults(answer: () => _jsonResponse('{"runners": []}'),
        () async {
      await openRunDetails(tester, _run(type: RunType.selfie));

      await tester.tap(find.text("Пълно класиране"));
      await tester.pumpAndSettle();

      expect(find.text("Няма резултати"), findsOneWidget);
      expect(find.text("Опитай отново"), findsNothing);
    });
  });

  testWidgets('there is no button for a selfie run without an upload date',
      (tester) async {
    await withFakeResults(() async {
      await openRunDetails(
          tester,
          Run(
            date: DateTime(2024, 5, 4),
            time: "16:44",
            pace: "03:20",
            speed: "17.93",
            runType: RunType.selfie,
            distance: 5000,
            totalTime: "16:44",
          ));

      expect(find.text("Пълно класиране"), findsNothing);
    });
  });

  testWidgets("an XL run opens its results from the XL endpoint",
      (tester) async {
    await withFakeResults(() async {
      await openRunDetails(tester, _run(type: RunType.xl));

      await tester.tap(find.text("Пълно класиране"));
      await tester.pumpAndSettle();

      expect(find.byType(EventResultsPage), findsOneWidget);
      expect(requests.toSet(),
          {Uri.parse("${constants.xlResultEventsUrl}$_eventId")});
    });
  });
}
