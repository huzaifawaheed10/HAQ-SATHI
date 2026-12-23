/// [rows] in the order that [request] asks for, as the data API gives them.
/// Without an order they come as they are stored.
List<Map<String, dynamic>> inRequestedOrder(
  Uri request,
  List<Map<String, dynamic>> rows,
) {
  final order = request.queryParameters['order'];
  if (order == null) return rows;
  final [column, direction, ...] = order.split('.');
  final sorted = [...rows]
    ..sort((a, b) => (a[column] as String).compareTo(b[column] as String));
  return direction == 'desc' ? sorted.reversed.toList() : sorted;
}
