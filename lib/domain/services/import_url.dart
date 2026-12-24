/// Why an address can't be imported from.
enum ImportUrlProblem {
  /// Not a web address (`http` or `https`).
  invalid,

  /// A link Tandoor's importer handles without asking: a shared Tandoor
  /// recipe is saved right away, a YouTube link creates a keyword. Nothing
  /// may be saved before the user does.
  unsupported,
}

/// The web address typed or pasted as [input], or what is wrong with it.
({Uri? url, ImportUrlProblem? problem}) parseImportUrl(String input) {
  final text = input.trim();
  final url = text.contains(RegExp(r'\s')) ? null : Uri.tryParse(text);
  if (url == null ||
      !(url.isScheme('https') || url.isScheme('http')) ||
      url.host.isEmpty) {
    return (url: null, problem: ImportUrlProblem.invalid);
  }
  final host = url.host.toLowerCase();
  // Wider than what Tandoor checks (docs/TANDOOR_API.md#recipe-import).
  final video = [
    'youtube.com',
    'youtu.be',
  ].any((site) => host == site || host.endsWith('.$site'));
  final shared = _sharedRecipe.hasMatch(_decoded(url.toString()));
  return video || shared
      ? (url: null, problem: ImportUrlProblem.unsupported)
      : (url: url, problem: null);
}

/// [link] without percent-encoding, or as it is if that isn't UTF-8
/// (`K%E4se`).
String _decoded(String link) {
  try {
    return Uri.decodeFull(link);
  } on FormatException {
    return link;
  } on ArgumentError {
    return link;
  }
}

/// `…/recipe/12/?share=<uuid>` and `…/view/recipe/12/<uuid>`.
final _sharedRecipe = RegExp(
  r'/recipe/\d+/?(?:\?(?:.*&)?share=)?[0-9a-f]{8}-[0-9a-f]{4}-',
  caseSensitive: false,
);
