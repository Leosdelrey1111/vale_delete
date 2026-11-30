import 'package:equatable/equatable.dart';

class PagedResult<T> extends Equatable {
  const PagedResult({
    required this.items,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  final List<T> items;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;

  bool get hasMore => page + 1 < totalPages;

  @override
  List<Object?> get props => <Object?>[items, page, size, totalElements, totalPages];
}
