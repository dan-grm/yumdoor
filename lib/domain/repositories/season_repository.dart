import '../../core/failures.dart';
import '../models/season_settings.dart';

/// Where the current user's [SeasonSettings] are kept on the server, so all
/// their devices share them. Methods throw a [Failure].
abstract interface class SeasonRepository {
  /// The stored settings, `null` if the user never changed any.
  Future<SeasonSettings?> load();

  /// Stores [settings], replacing the stored ones.
  Future<void> save(SeasonSettings settings);
}
