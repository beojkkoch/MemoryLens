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

  const ReviewPhoto({
    required this.id,
    this.title,
    this.thumbnailUrl,
    this.category,
    this.invoice,
    this.tags = const [],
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

  /// The same photo with [from] replaced by [to], in the same place, so the
  /// chip does not move (HU-17).
  ReviewPhoto withTagRenamed(String from, String to) {
    final old = normalizeTag(from);
    return ReviewPhoto(
      id: id,
      title: title,
      thumbnailUrl: thumbnailUrl,
      category: category,
      invoice: invoice,
      tags: [for (final tag in tags) normalizeTag(tag) == old ? to : tag],
    );
  }

  @override
  String toString() => 'ReviewPhoto($id, $title, $category, $tags)';
}
