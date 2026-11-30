import 'package:hasani_pay/domain/entities/product.dart';
import 'package:hasani_pay/domain/repositories/catalog_repository.dart';

class GetProductsUseCase {
  const GetProductsUseCase(this._repository);
  final CatalogRepository _repository;

  /// Solo productos activos.
  Future<List<Product>> call({bool forceRefresh = false}) async {
    final all = await _repository.getProducts(forceRefresh: forceRefresh);
    return all.where((Product p) => p.activo).toList(growable: false);
  }
}
