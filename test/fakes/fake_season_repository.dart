import 'package:yumdoor/core/failures.dart';
import 'package:yumdoor/domain/models/season_settings.dart';
import 'package:yumdoor/domain/repositories/season_repository.dart';

/// [SeasonRepository] for tests: the server of one user. Set [failure] to
/// make every call throw.
class FakeSeasonRepository implements SeasonRepository {
  FakeSeasonRepository([this.stored]);

  SeasonSettings? stored;
  Failure? failure;

  /// Thrown by [save] only.
  Failure? saveFailure;
  var saves = 0;

  @override
  Future<SeasonSettings?> load() async {
    if (failure case final failure?) throw failure;
    return stored;
  }

  @override
  Future<void> save(SeasonSettings settings) async {
    if (failure ?? saveFailure case final failure?) throw failure;
    saves++;
    stored = settings;
  }
}
