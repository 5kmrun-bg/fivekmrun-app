import 'package:fivekmrun_flutter/common/results_list.dart';
import 'package:fivekmrun_flutter/l10n/app_localizations.dart';
import 'package:fivekmrun_flutter/state/offline_results_resource.dart';
import 'package:fivekmrun_flutter/state/result_model.dart';
import 'package:flutter/material.dart';

/// Selfie results for the week of the date passed as the route argument.
class SelfieWeekResultsPage extends StatefulWidget {
  const SelfieWeekResultsPage({super.key});

  @override
  State<SelfieWeekResultsPage> createState() => _SelfieWeekResultsPageState();
}

class _SelfieWeekResultsPageState extends State<SelfieWeekResultsPage> {
  // Late, so it loads once and not on every rebuild.
  late final Future<List<Result>?> _results = OfflineResultsResource()
      .getWeekResults(ModalRoute.of(context)!.settings.arguments as DateTime);

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(texts.events_results_page_results)),
      body: FutureBuilder<List<Result>?>(
        future: _results,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          // No data also covers a failed load: for some weeks the server
          // answers with an error page that can't be parsed.
          final results = snapshot.data;
          if (results == null || results.isEmpty) {
            return Center(child: Text(texts.results_list_no_results));
          }

          return ResultsList(results: results);
        },
      ),
    );
  }
}
