import 'package:memorylens/features/photo_analysis/domain/entities/invoice_details.dart';

/// A photo the AI just analyzed, with what the person checks in the review
/// of its tags (HU-16).
class ReviewPhoto {
  final String id;

  /// Written by the AI (HU-08).
  final String? title;

  /// Signed URL of the thumbnail in the private fotos bucket. Null when the
  /// file could not be signed, and the card shows a gray box.
  final String? thumbnailUrl;

  /// The name of the category, as in the categoria table.
  final String? category;

  /// Purchase type and total, only for an invoice with legible data (HU-09).
  final InvoiceDetails? invoice;

  /// The tags of the photo, in the order they are shown.
  final List<String> tags;

  /// When the AI analyzed it, as the account says (HU-19).
  final DateTime? analyzedAt;

  const ReviewPhoto({
    required this.id,
    this.title,
    this.thumbnailUrl,
    this.category,
    this.invoice,
    this.tags = const [],
    this.analyzedAt,
  });

  /// The first chip, with what the AI found about the photo as a whole: the
  /// category, and for an invoice also its purchase type and total, like
  /// «Factura · Cafetería · $23.10» (CA4). Null with no category.
  String? get summary {
    final invoice = this.invoice;
    if (invoice != null) return invoice.label();
    final category = this.category?.trim();
    return category == null || category.isEmpty ? null : category;
  }

  /// The tags shown after [summary]. The purchase type is also saved as a
  /// tag, so it can be searched (HU-09, CA4); it is left out here because
  /// the summary already shows it.
  List<String> get otherTags {
    final purchaseType = invoice?.purchaseType?.trim().toLowerCase();
    return [
      for (final tag in tags)
        if (tag.trim().toLowerCase() != purchaseType) tag,
    ];
  }

  /// Why a tag the photo already has is not taken (HU-18, CA3).
  static const duplicateTagMessage = 'Esa etiqueta ya está en la foto';

  /// Why a change of a tag that another device took away is dropped.
  static const missingTagMessage = 'Esa etiqueta ya no está en la foto';

  /// Why a tag is not added to a photo that is at the limit (HU-18, CA4).
  static const tooManyTagsMessage =
      'Esta foto ya tiene 10 etiquetas, el máximo';

  /// Most tags a photo shows (HU-18, CA4). agregar_etiqueta_foto checks it
  /// too.
  static const maxTags = 10;

  /// Longest tag the catalog takes (etiqueta_nombre_largo).
  static const maxTagLength = 50;

  /// A tag as the account keeps it: lowercase, with no spaces at the ends
  /// and single spaces between words, like guardar_analisis_foto writes it.
  static String normalizeTag(String text) {
    return text.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  }

  /// Whether the photo already has [tag], ignoring case and spaces.
  bool hasTag(String tag) {
    final wanted = normalizeTag(tag);
    return tags.any((existing) => normalizeTag(existing) == wanted);
  }

  /// Whether one more tag fits. The purchase type of an invoice does not
  /// count, because it shows in the chip of the invoice (HU-18, CA4).
  bool get canAddTag => otherTags.length < maxTags;

  /// The same photo with [from] replaced by [to], in the same place, so the
  /// chip does not move (HU-17).
  ReviewPhoto withTagRenamed(String from, String to) {
    final old = normalizeTag(from);
    return _withTags([
      for (final tag in tags) normalizeTag(tag) == old ? to : tag,
    ]);
  }

  /// The same photo with [tag] after the others (HU-18, CA2).
  ReviewPhoto withTagAdded(String tag) {
    return _withTags([...tags, tag]);
  }

  /// The same photo without [tag] (HU-18, CA5). It can be left with none
  /// (CA7).
  ReviewPhoto withTagRemoved(String tag) {
    final removed = normalizeTag(tag);
    return _withTags([
      for (final existing in tags)
        if (normalizeTag(existing) != removed) existing,
    ]);
  }

  /// The same photo with [tag] back at [index] of [tags], where it was
  /// before it was removed (HU-18, CA6).
  ReviewPhoto withTagRestored(String tag, int index) {
    if (hasTag(tag)) return this;
    final restored = [...tags];
    restored.insert(index.clamp(0, restored.length), tag);
    return _withTags(restored);
  }

  /// Where [tag] is in [tags], or -1.
  int indexOfTag(String tag) {
    final wanted = normalizeTag(tag);
    return tags.indexWhere((existing) => normalizeTag(existing) == wanted);
  }

  /// The same photo with the tags of [other].
  ReviewPhoto withTagsOf(ReviewPhoto other) => _withTags(other.tags);

  ReviewPhoto _withTags(List<String> tags) {
    return ReviewPhoto(
      id: id,
      title: title,
      thumbnailUrl: thumbnailUrl,
      category: category,
      invoice: invoice,
      tags: tags,
      analyzedAt: analyzedAt,
    );
  }

  @override
  String toString() => 'ReviewPhoto($id, $title, $category, $tags)';
}
