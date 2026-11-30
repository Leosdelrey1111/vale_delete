import 'package:hasani_pay/domain/entities/product.dart';

abstract class CatalogRepository {
  /// Productos activos. Usa caché en memoria salvo que [forceRefresh] sea `true`.
  Future<List<Product>> getProducts({bool forceRefresh = false});
}
