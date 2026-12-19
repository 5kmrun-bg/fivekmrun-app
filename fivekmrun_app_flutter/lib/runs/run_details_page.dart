import 'package:fivekmrun_flutter/common/milestone_gauge.dart';
import 'package:fivekmrun_flutter/state/event_model.dart';
import 'package:fivekmrun_flutter/state/result_model.dart';
import 'package:fivekmrun_flutter/state/results_resource.dart';
import 'package:fivekmrun_flutter/state/run_model.dart';
import 'package:flutter/material.dart';
import 'package:fivekmrun_flutter/l10n/app_localizations.dart';

class RunDetailsPage extends StatelessWidget {
  const RunDetailsPage({super.key});

  /// The event to show full results for, or null if the run has none. The
  /// results page only reads the id, and uses the XL results for an [XLEvent].
  Event? _eventFor(Run run) {
    final id = run.eventId;
    if (id == null) return null;
    if (run.runType == RunType.xl) {
      return XLEvent(
        id: id,
        title: "",
        date: run.date!,
        time: "",
        imageUrl: "",
        location: "",
        detailsUrl: "",
        distances: const [],
        registrationLinks: const [],
      );
    }
    return Event(
      id: id,
      title: "",
      date: run.date!,
      time: "",
      imageUrl: "",
      location: "",
      detailsUrl: "",
    );
  }

  Widget buildPositionGauge(Run run) {
    // XL runs are scored against the xlrun results endpoint, not the regular
    // 5kmrun one this gauge queries — showing it here would either fetch the
    // wrong event's results or fail outright, so skip it like selfie runs
    // until XL has its own results integration.
    if (run.runType != RunType.official) return const SizedBox.shrink();

    ResultsResource results = ResultsResource();
    return FutureBuilder<List<Result>>(
        future: results.getAll(run.eventId!),
        builder: (BuildContext context, AsyncSnapshot<List<Result>> snapshot) {
          switch (snapshot.connectionState) {
            case ConnectionState.none:
            case ConnectionState.active:
            case ConnectionState.waiting:
              return const AspectRatio(
                aspectRatio: 1,
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            case ConnectionState.done:
              if (snapshot.hasError) {
                return MilestoneGauge(run.position!, 400,
                    Theme.of(context).colorScheme.secondary);
              } else {
                return MilestoneGauge(run.position!, snapshot.data?.length ?? 0,
                    Theme.of(context).colorScheme.secondary);
              }
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    final Run run = ModalRoute.of(context)?.settings.arguments as Run;
    final theme = Theme.of(context);
    // Selfie runs have no event, their results are the week of the upload.
    final bool isSelfie = run.runType == RunType.selfie;
    final Object? resultsArguments = isSelfie ? run.uploadDate : _eventFor(run);

    return Scaffold(
      appBar: AppBar(title: Text(run.displayDate)),
      // Scrollable so the button stays reachable on short screens.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                const Expanded(flex: 2, child: SizedBox()),
                Expanded(
                    flex: 3,
                    child: Stack(
                      children: <Widget>[
                        buildPositionGauge(run),
                        Positioned(
                          bottom: 6,
                          left: 0,
                          right: 0,
                          child: Text(
                            AppLocalizations.of(context)!
                                .run_details_page_position,
                            style: theme.textTheme.titleLarge,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    )),
                const Expanded(flex: 2, child: SizedBox()),
              ],
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: <Widget>[
                Column(
                  children: <Widget>[
                    CircleWidget(
                        run.pace!, AppLocalizations.of(context)!.min_km),
                    const SizedBox(height: 10),
                    Text(
                      AppLocalizations.of(context)!.run_details_page_pace,
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
                Column(
                  children: <Widget>[
                    CircleWidget(run.time!, AppLocalizations.of(context)!.min),
                    const SizedBox(height: 10),
                    Text(
                      AppLocalizations.of(context)!.run_details_page_time,
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
                Column(
                  children: <Widget>[
                    CircleWidget(
                        run.speed!, AppLocalizations.of(context)!.km_per_h),
                    const SizedBox(height: 10),
                    Text(
                      AppLocalizations.of(context)!.run_details_page_speed,
                      style: theme.textTheme.titleSmall,
                    )
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: <Widget>[
                IconText(
                  icon: Icons.calendar_today,
                  text: run.displayDate,
                ),
                IconText(
                  icon: Icons.pin_drop,
                  text: (run.runType == RunType.selfie)
                      ? "Selfie"
                      : run.location!,
                ),
              ],
            ),
            if (run.runType == RunType.selfie)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: <Widget>[
                  IconText(
                      icon: Icons.watch,
                      text: "${run.totalTime!} ${AppLocalizations.of(context)!.min}"),
                  IconText(
                      icon: Icons.straighten,
                      text: "${(run.distance! / 1000).toStringAsFixed(2)} ${AppLocalizations.of(context)!.km}"),
                ],
              ),
            const SizedBox(height: 20),
            if (resultsArguments != null)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.leaderboard),
                  label: Text(AppLocalizations.of(context)!
                      .run_details_page_full_results),
                  onPressed: () => Navigator.of(context).pushNamed(
                      isSelfie ? "/selfie-week-results" : "/event-results",
                      arguments: resultsArguments),
                ),
              ),
            // if (!run.isSelfie)
            //   CompareTime(
            //     text: "Предишно бягане: ",
            //     time: run.differenceFromPrevious,
            //   ),
            // if (!run.isSelfie) SizedBox(height: 10),
            // if (!run.isSelfie)
            //   CompareTime(
            //     text: "Най-добро бягане: ",
            //     time: run.differenceFromBest,
            //   ),
          ],
        ),
      ),
    );
  }
}

class CircleWidget extends StatelessWidget {
  final String value;
  final String measurement;

  const CircleWidget(this.value, this.measurement, {super.key});

  @override
  Widget build(BuildContext context) {
    final textStyle =
        Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.black);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: Column(
        children: <Widget>[
          Text(value, style: textStyle),
          Text(measurement, style: textStyle)
        ],
      ),
    );
  }
}

class IconText extends StatelessWidget {
  final IconData icon;
  final String text;
  const IconText({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Icon(
          icon,
          color: theme.colorScheme.secondary,
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            text,
            style: theme.textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}

class CompareTime extends StatelessWidget {
  final int time;
  final String text;
  const CompareTime({super.key, required this.time, required this.text});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final color = time < 0
        ? const Color.fromRGBO(0, 173, 25, 1)
        : const Color.fromRGBO(250, 32, 87, 1);

    final numberStyle = textTheme.titleSmall?.copyWith(color: color);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(
          text,
          style: textTheme.titleSmall,
        ),
        Text(
          Run.timeInSecondsToString(time, sign: true),
          style: numberStyle,
        ),
      ],
    );
  }
}

class RunDetail extends StatelessWidget {
  final String value;
  final String label;
  const RunDetail({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(
          label,
          style: textTheme.titleSmall,
        ),
        Text(
          value,
          style: textTheme.titleSmall,
        ),
      ],
    );
  }
}
