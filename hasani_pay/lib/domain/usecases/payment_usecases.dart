import 'package:hasani_pay/core/errors/failures.dart';
import 'package:hasani_pay/domain/entities/paged_result.dart';
import 'package:hasani_pay/domain/entities/payment.dart';
import 'package:hasani_pay/domain/entities/payment_request.dart';
import 'package:hasani_pay/domain/repositories/payment_repository.dart';

final RegExp _uuidV4 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  caseSensitive: false,
);

class SubmitPaymentUseCase {
  const SubmitPaymentUseCase(this._repository);
  final PaymentRepository _repository;

  Future<Payment> call(PaymentRequest request, String idempotencyKey) {
    if (!_uuidV4.hasMatch(idempotencyKey)) {
      throw const ValidationFailure('Clave de idempotencia inválida.');
    }
    if (request.precio < 0.01) {
      throw const ValidationFailure('El monto debe ser mayor a cero.');
    }
    return _repository.submitPayment(request, idempotencyKey);
  }
}

class GetPaymentUseCase {
  const GetPaymentUseCase(this._repository);
  final PaymentRepository _repository;

  Future<Payment> call(int id) => _repository.getPayment(id);
}

class GetHistoryUseCase {
  const GetHistoryUseCase(this._repository);
  final PaymentRepository _repository;

  Future<PagedResult<Payment>> call({required int page, int size = 20}) {
    final safePage = page < 0 ? 0 : page;
    final safeSize = size.clamp(1, 100);
    return _repository.getHistory(page: safePage, size: safeSize);
  }
}
