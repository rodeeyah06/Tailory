import 'package:flutter/material.dart';
import '../models/order_model.dart';
import '../../../shared/services/supabase_service.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<OrderModel> _orders = [];
  List<OrderModel> _filtered = [];
  String _activeFilter = 'all';
  bool _loading = true;

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkBlush = Color(0xFFFBEAF0);
  static const _pinkSoft = Color(0xFFF4C0D1);

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => _loading = true);
    try {
      final data = await SupabaseService.instance.getOrders();
      print('DEBUG: Orders from Supabase: ${data.length}');
      final orders = data.map((m) => OrderModel.fromMap(m)).toList();
      setState(() {
        _orders = orders;
        _applyFilter(_activeFilter);
        _loading = false;
      });
    } catch (e) {
      print('DEBUG: Orders error: $e');
      setState(() => _loading = false);
    }
  }

  void _applyFilter(String filter) {
    setState(() {
      _activeFilter = filter;
      if (filter == 'all') {
        _filtered = _orders;
      } else {
        _filtered = _orders
            .where((o) => o.status == filter)
            .toList();
      }
    });
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pending': return const Color(0xFFED93B1);
      case 'in_progress': return const Color(0xFFEFD27B);
      case 'done': return const Color(0xFF7BC47F);
      default: return const Color(0xFFED93B1);
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'pending': return 'Pending';
      case 'in_progress': return 'In Progress';
      case 'done': return 'Done';
      default: return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _black,
      body: Column(
        children: [
          // Dark header
          Container(
            color: _black,
            padding: const EdgeInsets.fromLTRB(20, 52, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Orders',
                  style: TextStyle(
                    fontFamily: 'PlayfairDisplay',
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    fontStyle: FontStyle.italic,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_orders.length} total orders',
                  style: const TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 13,
                    color: Color(0xFF9A7F8A),
                  ),
                ),
                const SizedBox(height: 16),

                // Filter pills
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterPill(
                        label: 'All',
                        active: _activeFilter == 'all',
                        onTap: () => _applyFilter('all'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'Pending',
                        active: _activeFilter == 'pending',
                        onTap: () => _applyFilter('pending'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'In Progress',
                        active: _activeFilter == 'in_progress',
                        onTap: () => _applyFilter('in_progress'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'Done',
                        active: _activeFilter == 'done',
                        onTap: () => _applyFilter('done'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Orders list
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: _cream,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
              ),
              child: _loading
                  ? const Center(
                  child: CircularProgressIndicator(
                      color: Color(0xFFD4537E)))
                  : _filtered.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                color: _pink,
                onRefresh: _loadOrders,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                      16, 20, 16, 100),
                  itemCount: _filtered.length,
                  itemBuilder: (context, index) {
                    final order = _filtered[index];
                    return GestureDetector(
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                OrderDetailScreen(
                                    order: order),
                          ),
                        );
                        _loadOrders();
                      },
                      child: Container(
                        margin: const EdgeInsets.only(
                            bottom: 10),
                        padding:
                        const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                          BorderRadius.circular(14),
                          border: Border.all(
                              color: _pinkSoft),
                        ),
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment:
                              MainAxisAlignment
                                  .spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    order.outfitName,
                                    style: const TextStyle(
                                      fontFamily:
                                      'PlayfairDisplay',
                                      fontSize: 16,
                                      fontWeight:
                                      FontWeight.w700,
                                      color: Color(
                                          0xFF1A1015),
                                    ),
                                  ),
                                ),
                                if (order.price != null)
                                  Text(
                                    '₦${order.price!.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontFamily:
                                      'PlayfairDisplay',
                                      fontSize: 15,
                                      color: Color(
                                          0xFFD4537E),
                                    ),
                                  ),
                              ],
                            ),
                            if (order.fabricType != null)
                              ...[
                                const SizedBox(height: 4),
                                Text(
                                  order.fabricType!,
                                  style: const TextStyle(
                                    fontFamily: 'DMSans',
                                    fontSize: 12,
                                    color:
                                    Color(0xFF9A7F8A),
                                  ),
                                ),
                              ],
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment:
                              MainAxisAlignment
                                  .spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons
                                          .calendar_today_outlined,
                                      size: 12,
                                      color: Color(
                                          0xFFB090A0),
                                    ),
                                    const SizedBox(
                                        width: 4),
                                    Text(
                                      order.dueDate != null
                                          ? '${order.dueDate!.day}/${order.dueDate!.month}/${order.dueDate!.year}'
                                          : 'No due date',
                                      style:
                                      const TextStyle(
                                        fontFamily:
                                        'DMSans',
                                        fontSize: 11,
                                        color: Color(
                                            0xFFB090A0),
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets
                                      .symmetric(
                                      horizontal: 10,
                                      vertical: 4),
                                  decoration:
                                  BoxDecoration(
                                    color: _statusColor(
                                        order.status)
                                        .withOpacity(0.15),
                                    borderRadius:
                                    BorderRadius
                                        .circular(20),
                                  ),
                                  child: Text(
                                    _statusLabel(
                                        order.status),
                                    style: TextStyle(
                                      fontFamily: 'DMSans',
                                      fontSize: 11,
                                      fontWeight:
                                      FontWeight.w600,
                                      color: _statusColor(
                                          order.status),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 56,
              color: _pink.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            const Text(
              'No orders yet',
              style: TextStyle(
                fontFamily: 'PlayfairDisplay',
                fontSize: 20,
                fontStyle: FontStyle.italic,
                color: Color(0xFFB090A0),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Add orders from a client profile',
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 13,
                color: Color(0xFFC0A0B0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  static const _pink = Color(0xFFD4537E);

  const _FilterPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? _pink : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? _pink : const Color(0xFF4A2E40),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'DMSans',
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: active ? Colors.white : const Color(0xFF9A7F8A),
          ),
        ),
      ),
    );
  }
}