import 'package:intl/intl.dart';

final NumberFormat _money = NumberFormat.currency(locale: 'es_MX', symbol: r'$');
final DateFormat _dateTime = DateFormat('dd/MM/yyyy HH:mm');

String formatMoney(double? value) => value == null ? '—' : _money.format(value);

String formatDateTime(DateTime? value) =>
    value == null ? '—' : _dateTime.format(value.toLocal());
