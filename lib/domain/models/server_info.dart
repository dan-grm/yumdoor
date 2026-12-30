import 'package:freezed_annotation/freezed_annotation.dart';

part 'server_info.freezed.dart';

/// What a Tandoor server says about itself before login.
@freezed
abstract class ServerInfo with _$ServerInfo {
  const factory ServerInfo({
    /// The Tandoor version, e.g. `2.7.12`.
    required String version,
  }) = _ServerInfo;

  const ServerInfo._();

  /// The major version, or `null` if [version] doesn't start with a number.
  int? get majorVersion => int.tryParse(version.split('.').first);

  /// The minor version, or `null` if [version] has none.
  int? get minorVersion => switch (version.split('.')) {
    [_, final minor, ...] => int.tryParse(minor),
    _ => null,
  };

  /// Yumdoor supports the Tandoor 2.x line from 2.7 on, which changed how
  /// apps log in.
  bool get isSupported => majorVersion == 2 && (minorVersion ?? 0) >= 7;
}
