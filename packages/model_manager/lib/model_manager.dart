class ModelSpec {
  const ModelSpec(this.name, this.fileBytes);
  final String name;
  final int fileBytes;

  /// Estimate: weights plus 20%, plus 512 MiB for context and runtime.
  int get estimatedRamBytes => fileBytes * 6 ~/ 5 + 512 * 1024 * 1024;
}

/// Largest model that fits while leaving [reserveBytes] free, or null.
ModelSpec? recommend(
  Iterable<ModelSpec> models,
  int availableRamBytes, {
  int reserveBytes = 1024 * 1024 * 1024,
}) {
  ModelSpec? best;
  for (final m in models) {
    if (m.estimatedRamBytes > availableRamBytes - reserveBytes) continue;
    if (best == null || m.fileBytes > best.fileBytes) best = m;
  }
  return best;
}
