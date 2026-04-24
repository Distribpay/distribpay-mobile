class SystemMessageMeta {
  final String? title;
  final String? imageUrl;
  final String? ctaLabel;
  final String? ctaAction;
  final String? ctaType;

  const SystemMessageMeta({
    this.title,
    this.imageUrl,
    this.ctaLabel,
    this.ctaAction,
    this.ctaType,
  });

  factory SystemMessageMeta.fromMap(
      Map<String, dynamic>? map, Map<String, dynamic>? root) {
    final meta = map ?? <String, dynamic>{};
    final source = root ?? <String, dynamic>{};

    String? clean(dynamic value) {
      final s = value?.toString().trim() ?? '';
      return s.isEmpty ? null : s;
    }

    return SystemMessageMeta(
      title: clean(meta['title']),
      imageUrl: clean(meta['imageUrl'] ?? source['imageUrl']),
      ctaLabel: clean(source['ctaLabel'] ?? meta['ctaLabel']),
      ctaAction: clean(source['ctaAction'] ?? meta['ctaAction']),
      ctaType: clean(source['ctaType'] ?? meta['ctaType']),
    );
  }
}
