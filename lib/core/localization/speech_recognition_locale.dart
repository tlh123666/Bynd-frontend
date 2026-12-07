/// Match the app language to a recognizer locale without falling back to a
/// different language when the device only reports regional variants.
String? speechRecognitionLocale(String requested, Iterable<String> available) {
  String normalized(String value) => value.toLowerCase().replaceAll('_', '-');
  final target = normalized(requested);
  for (final locale in available) {
    if (normalized(locale) == target) return locale;
  }
  final language = target.split('-').first;
  for (final locale in available) {
    if (normalized(locale).split('-').first == language) return locale;
  }
  return null;
}
