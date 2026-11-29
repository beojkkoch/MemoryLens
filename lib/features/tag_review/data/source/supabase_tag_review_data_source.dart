import 'package:memorylens/features/error_handling/data/mapper/exception_mapper.dart';
import 'package:memorylens/features/error_handling/domain/entities/app_exception.dart';
import 'package:memorylens/features/photo_analysis/domain/entities/invoice_details.dart';
import 'package:memorylens/features/tag_review/domain/entities/review_photo.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The only file that reads the photos waiting for the review of their tags:
/// analyzed (estado_analisis = 'listo') and not reviewed yet (revisada_en in
/// null).
class SupabaseTagReviewDataSource {
  static const bucket = 'fotos';

  /// How long the links to the thumbnails work. Opening the review again
  /// signs new ones.
  static const signedUrlLifetime = Duration(hours: 1);

  static const _columns =
      'id, titulo, url_imagen, ruta_miniatura, tipo_compra, monto, moneda, '
      'categoria(nombre), foto_etiqueta(etiqueta(nombre))';

  final SupabaseClient _client = Supabase.instance.client;

  /// The row level security only lets each person see their own photos, so
  /// no filter by user is needed.
  Future<int> countPending() async {
    try {
      final response = await _client
          .from('foto')
          .select('id')
          .eq('estado_analisis', 'listo')
          .isFilter('revisada_en', null)
          .count(CountOption.exact);
      return response.count;
    } catch (e, stack) {
      Error.throwWithStackTrace(ExceptionMapper.map(e), stack);
    }
  }

  /// One page of the photos waiting for review, the newest analyzed first,
  /// with their category and tags embedded and signed links to their
  /// thumbnails.
  Future<List<ReviewPhoto>> pending({
    required int offset,
    required int limit,
  }) async {
    try {
      final rows = await _client
          .from('foto')
          .select(_columns)
          .eq('estado_analisis', 'listo')
          .isFilter('revisada_en', null)
          .order('analizada_en', ascending: false, nullsFirst: false)
          .order('id')
          .range(offset, offset + limit - 1);
      final links = await _sign(rows);
      return [
        for (final row in rows)
          photoFrom(row, thumbnailUrl: links[thumbnailPath(row)]),
      ];
    } catch (e, stack) {
      Error.throwWithStackTrace(ExceptionMapper.map(e), stack);
    }
  }

  /// cambiar_etiqueta_foto checks the tag again and replaces it only on this
  /// photo, since the catalog of tags is shared (HU-17).
  Future<String> renameTag(String photoId, String from, String to) async {
    try {
      final saved = await _client.rpc(
        'cambiar_etiqueta_foto',
        params: paramsFor(photoId, from, to),
      );
      return saved as String;
    } on PostgrestException catch (e, stack) {
      // Another device may have added the same tag meanwhile.
      if (e.code == _uniqueViolation) {
        Error.throwWithStackTrace(
          AppException(ReviewPhoto.duplicateTagMessage, cause: e),
          stack,
        );
      }
      Error.throwWithStackTrace(ExceptionMapper.map(e), stack);
    } catch (e, stack) {
      Error.throwWithStackTrace(ExceptionMapper.map(e), stack);
    }
  }

  /// Postgres code for a repeated value.
  static const _uniqueViolation = '23505';

  static Map<String, dynamic> paramsFor(
    String photoId,
    String from,
    String to,
  ) {
    return {'p_foto_id': photoId, 'p_anterior': from, 'p_nueva': to};
  }

  /// Signs every thumbnail of a page in one call. A file that cannot be
  /// signed gets no link.
  Future<Map<String, String>> _sign(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return const {};
    final paths = {for (final row in rows) thumbnailPath(row)};
    final results = await _client.storage
        .from(bucket)
        .createSignedUrlsResult(paths.toList(), signedUrlLifetime.inSeconds);
    return {
      for (final result in results.whereType<SignedUrlSuccess>())
        result.path: result.signedUrl,
    };
  }

  /// Every import saves a thumbnail; the image itself stands in if one is
  /// missing.
  static String thumbnailPath(Map<String, dynamic> row) {
    return (row['ruta_miniatura'] ?? row['url_imagen']) as String;
  }

  /// Reads a row of foto with its category and tags embedded. The tags go in
  /// alphabetical order, because the table keeps none.
  static ReviewPhoto photoFrom(
    Map<String, dynamic> row, {
    String? thumbnailUrl,
  }) {
    final category = row['categoria'];
    final categoryName = category is Map ? _text(category['nombre']) : null;
    final amount = row['monto'];
    final tags = <String>{
      for (final link in (row['foto_etiqueta'] as List? ?? const []))
        if (link is Map && link['etiqueta'] is Map)
          ?_text((link['etiqueta'] as Map)['nombre']),
    }.toList()..sort();
    return ReviewPhoto(
      id: row['id'] as String,
      title: _text(row['titulo']),
      thumbnailUrl: thumbnailUrl,
      category: categoryName,
      invoice: InvoiceDetails.fromPhoto(
        category: categoryName,
        purchaseType: _text(row['tipo_compra']),
        amount: amount is num ? amount : null,
        currency: _text(row['moneda']),
      ),
      tags: tags,
    );
  }

  static String? _text(Object? value) {
    final text = value is String ? value.trim() : null;
    return text == null || text.isEmpty ? null : text;
  }
}
