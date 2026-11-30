import 'package:hasani_pay/domain/entities/paged_result.dart';
import 'package:hasani_pay/domain/entities/payment.dart';
import 'package:hasani_pay/domain/entities/payment_request.dart';

abstract class PaymentRepository {
  /// Enviar pago con clave de idempotencia (UUID v4). Misma clave = misma respuesta.
  Future<Payment> submitPayment(PaymentRequest request, String idempotencyKey);

  Future<Payment> getPayment(int id);

  /// Solo pagos EXITOSOS del usuario autenticado, más recientes primero.
  Future<PagedResult<Payment>> getHistory({required int page, required int size});
}
