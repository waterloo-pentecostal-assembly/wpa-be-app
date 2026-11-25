import '../../domain/bible_series/interfaces.dart';
import '../../domain/common/exceptions.dart';

/// The Bible version of the series running now (the newest visible active
/// series), or `null` when none is running or it can't be loaded (the error
/// is reported). Featured content passages are read in it when the user hasn't
/// chosen a version.
Future<String?> currentSeriesBibleId(IBibleSeriesRepository repository) async {
  try {
    final series = await repository.getBibleSeries(limit: 1, isActive: true);
    return series.isEmpty ? null : series.first.scriptureBibleId;
  } catch (e, stackTrace) {
    reportError(e, stackTrace);
    return null;
  }
}
