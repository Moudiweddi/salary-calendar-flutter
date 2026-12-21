class ExportResult {
  const ExportResult._(this.messageKey, [this.error = false]);

  final String messageKey;
  final bool error;

  bool get isSuccess => !error;

  static const saved = ExportResult._('Saved.');
  static const failed = ExportResult._(
    'Download failed on this browser.',
    true,
  );
  static const cancelled = ExportResult._('Download cancelled.', true);
}
