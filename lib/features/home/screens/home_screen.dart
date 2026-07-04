import 'package:flutter/material.dart';
import '../../clients/screens/client_screen.dart';
import '../../clients/screens/add_client_screen.dart';
import '../../clients/models/client_model.dart';
import '../../orders/screens/order_screen.dart';
import '../../../shared/services/supabase_service.dart';
import '../../clients/screens/whatsapp_import_screen.dart';
import '../../more/screens/settings_screen.dart';
import '../../metrics/screens/metrics_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final _clientsKey = GlobalKey<_ClientsTabState>();

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);

  void switchToClients() {
    setState(() => _currentIndex = 1);
    Future.delayed(const Duration(milliseconds: 300), () {
      _clientsKey.currentState?.openAddClient();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const _HomeTab(),
      _ClientsTab(key: _clientsKey),
      const OrdersScreen(),
      const MetricsScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      backgroundColor: _black,
      body: _currentIndex == 0
          ? const _HomeTab()
          : _currentIndex == 1
          ? _ClientsTab(key: _clientsKey)
          : _currentIndex == 2
          ? const OrdersScreen()
          : _currentIndex == 3
          ? const MetricsScreen()
          : const SettingsScreen(),
      floatingActionButton:
      (_currentIndex == 0 || _currentIndex == 1)
          ? Padding(
        padding: const EdgeInsets.only(bottom: 70),
        child: FloatingActionButton(
          heroTag: 'main_fab',
          onPressed: () async {
            if (_currentIndex == 1) {
              await _clientsKey.currentState
                  ?.openAddClient();
            }
          },
          backgroundColor: _pink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.add_rounded,
              color: Colors.white),
        ),
      )
          : null,
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      color: _black,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: const Color(0xFF241820),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF3A2030)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(0, Icons.grid_view_rounded, 'Home'),
            _buildNavItem(
                1, Icons.people_outline_rounded, 'Clients'),
            _buildNavItem(
                2, Icons.assignment_outlined, 'Orders'),
            _buildNavItem(
                3, Icons.bar_chart_rounded, 'Metrics'),
            _buildNavItem(
                4, Icons.more_horiz_rounded, 'More'),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
      int index, IconData icon, String label) {
    final isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
            horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? _pink.withOpacity(0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 22,
                color: isActive
                    ? _pink
                    : const Color(0xFF6B5060)),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: isActive
                    ? _pink
                    : const Color(0xFF6B5060),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── CLIENTS TAB ─────────────────────────────────────────────────────────────
class _ClientsTab extends StatefulWidget {
  const _ClientsTab({super.key});

  @override
  State<_ClientsTab> createState() => _ClientsTabState();
}

class _ClientsTabState extends State<_ClientsTab> {
  List<ClientModel> _clients = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadClients();
  }

  Future<void> _loadClients() async {
    setState(() => _loading = true);
    try {
      final data =
      await SupabaseService.instance.getClients();
      setState(() {
        _clients = data
            .map((m) =>
            ClientModel.fromMap(m, m['id'] ?? ''))
            .toList();
        _loading = false;
      });
    } catch (e) {
      print('DEBUG: Error loading clients: $e');
      setState(() => _loading = false);
    }
  }

  Future<void> openAddClient() async {
    final newClient = await Navigator.push<ClientModel>(
      context,
      MaterialPageRoute(
          builder: (_) => const AddClientScreen()),
    );
    if (newClient != null && mounted) {
      setState(() {
        _clients.insert(0, newClient);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFF1A1015),
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFFD4537E),
          ),
        ),
      );
    }
    return ClientsScreen(
      clients: _clients,
      onClientUpdated: (updated) {
        setState(() {
          final index =
          _clients.indexWhere((c) => c.id == updated.id);
          if (index != -1) _clients[index] = updated;
        });
      },
    );
  }
}

// ─── HOME TAB ────────────────────────────────────────────────────────────────
class _HomeTab extends StatefulWidget {
  const _HomeTab();

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  int _clientCount = 0;
  int _activeOrderCount = 0;
  int _dueSoonCount = 0;
  bool _loading = true;

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _pinkSoft = Color(0xFFF4C0D1);
  static const _pinkBlush = Color(0xFFFBEAF0);
  static const _cream = Color(0xFFFDF8F2);

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  List<Map<String, dynamic>> _dueSoonOrders = [];
  List<Map<String, dynamic>> _recentOrders = [];

  Future<void> _loadStats() async {
    try {
      final clients =
      await SupabaseService.instance.getClients();
      final orders =
      await SupabaseService.instance.getOrders();
      final now = DateTime.now();

      final active = orders
          .where((o) => o['status'] != 'done')
          .length;

      final dueSoon = orders.where((o) {
        if (o['status'] == 'done' ||
            o['due_date'] == null) return false;
        final due = DateTime.tryParse(o['due_date']);
        if (due == null) return false;
        return due.difference(now).inDays <= 7;
      }).toList();

      final sortedOrders = List<Map<String, dynamic>>.from(orders);
      sortedOrders.sort((a, b) {
        final aDate = a['created_at'] ?? '';
        final bDate = b['created_at'] ?? '';
        return bDate.compareTo(aDate);
      });

      setState(() {
        _clientCount = clients.length;
        _activeOrderCount = active;
        _dueSoonCount = dueSoon.length;
        _dueSoonOrders = dueSoon;
        _recentOrders = sortedOrders.take(3).toList();
        _loading = false;
      });

    } catch (e) {
      setState(() => _loading = false);
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final businessName =
        SupabaseService.instance.businessName ??
            'Your Business';

    return RefreshIndicator(
      color: _pink,
      onRefresh: _loadStats,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            // ── 1. DARK HEADER ──
            Container(
              color: _black,
              width: double.infinity,
              padding: const EdgeInsets.only(
                  top: 52,
                  left: 20,
                  right: 20,
                  bottom: 32),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_greeting()} ✦',
                            style: const TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 12,
                              color: Color(0xFF9A7F8A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            businessName,
                            style: const TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontSize: 24,
                              fontWeight: FontWeight.w400,
                              fontStyle: FontStyle.italic,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2C1F28),
                          borderRadius:
                          BorderRadius.circular(10),
                          border: Border.all(
                              color: const Color(
                                  0xFF4A2E40)),
                        ),
                        child: const Icon(
                          Icons.settings_outlined,
                          color: Color(0xFFED93B1),
                          size: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _StatCard(
                        number: '$_clientCount',
                        label: 'Clients',
                        icon: Icons.people_outline_rounded,
                        color: const Color(0xFFED93B1),
                      ),
                      const SizedBox(width: 8),
                      _StatCard(
                        number: '$_activeOrderCount',
                        label: 'Active Orders',
                        icon: Icons.receipt_long_outlined,
                        color: const Color(0xFF7BA7ED),
                      ),
                      const SizedBox(width: 8),
                      _StatCard(
                        number: '$_dueSoonCount',
                        label: 'Due Soon',
                        icon: Icons.schedule_rounded,
                        color: _dueSoonCount > 0
                            ? Colors.red.shade300
                            : const Color(0xFF9A7F8A),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── 2. CREAM — Quick Actions ──
            Transform.translate(
              offset: const Offset(0, -24),
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: _cream,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(
                    20, 24, 20, 32),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _pinkSoft,
                          borderRadius:
                          BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Quick Actions',
                      style: TextStyle(
                        fontFamily: 'PlayfairDisplay',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: _black,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                            child: _QuickActionBtn(
                              title: '+ New Client',
                              subtitle: 'Add client',
                              icon: Icons.person_add_outlined,
                              color: _pink,
                              onTap: () {
                                final homeState = context
                                    .findAncestorStateOfType<_HomeScreenState>();
                                homeState?.switchToClients();
                              },
                            )),
                        const SizedBox(width: 8),
                        Expanded(
                            child: _QuickActionBtn(
                              title: 'WhatsApp',
                              subtitle: 'AI import',
                              icon: Icons.chat_outlined,
                              color: const Color(0xFF25D366),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const WhatsAppImportScreen(),
                                  ),
                                );
                              },
                            )),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                            child: _QuickActionBtn(
                              title: 'All Clients',
                              subtitle: 'Browse & search',
                              icon: Icons.people_outline_rounded,
                              color: const Color(0xFF3C4589),
                              onTap: () {
                                final homeState = context
                                    .findAncestorStateOfType<_HomeScreenState>();
                                homeState?.setState(() => homeState._currentIndex = 1);
                              },
                            )),
                        const SizedBox(width: 8),
                        Expanded(
                            child: _QuickActionBtn(
                              title: 'All Orders',
                              subtitle: 'Track statuses',
                              icon: Icons.receipt_long_outlined,
                              color: const Color(0xFF085041),
                              onTap: () {
                                final homeState = context
                                    .findAncestorStateOfType<_HomeScreenState>();
                                homeState?.setState(() => homeState._currentIndex = 2);
                              },
                            )),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── 3. BLUSH — Recent Orders ──
    // ── 4. DARK — Due This Week ──
    Transform.translate(
    offset: const Offset(0, -48),
    child: Container(
    width: double.infinity,
    decoration: const BoxDecoration(
    color: _black,
    borderRadius: BorderRadius.only(
    topLeft: Radius.circular(28),
    topRight: Radius.circular(28),
    ),
    ),
    padding: const EdgeInsets.fromLTRB(
    20, 24, 20, 100),
    child: Column(
    crossAxisAlignment:
    CrossAxisAlignment.start,
    children: [
    Center(
    child: Container(
    width: 36,
    height: 4,
    decoration: BoxDecoration(
    color: const Color(0xFF3A2030),
    borderRadius:
    BorderRadius.circular(2),
    ),
    ),
    ),
    const SizedBox(height: 16),
    Row(
    children: [
    Icon(
    Icons.schedule_rounded,
    color: Colors.red.shade300,
    size: 16,
    ),
    const SizedBox(width: 6),
    const Text(
    'Due This Week',
    style: TextStyle(
    fontFamily: 'PlayfairDisplay',
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    ),
    ),
    ],
    ),
    const SizedBox(height: 14),
    if (_loading)
    const Center(
    child: CircularProgressIndicator(
    color: _pink,
    strokeWidth: 2,
    ),
    )
    else if (_dueSoonOrders.isEmpty)
    Center(
    child: Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
    children: [
    Icon(
    Icons.check_circle_outline,
    size: 36,
    color: const Color(0xFF9A7F8A)
        .withOpacity(0.5),
    ),
    const SizedBox(height: 8),
    const Text(
    'No orders due this week',
    style: TextStyle(
    fontFamily: 'DMSans',
    fontSize: 13,
    color: Color(0xFF9A7F8A),
    fontStyle: FontStyle.italic,
    ),
    ),
    ],
    ),
    ),
    )
    else
    Column(
    children: _dueSoonOrders.map((order) {
    final dueDate = DateTime.tryParse(
    order['due_date'] ?? '');
    final daysLeft = dueDate != null
    ? dueDate
        .difference(DateTime.now())
        .inDays
        : 0;
    final isOverdue = daysLeft < 0;
    final price = order['price'];

    return GestureDetector(
    onTap: () {
      final homeState = context
          .findAncestorStateOfType<_HomeScreenState>();
    },
    child: Container(
    margin: const EdgeInsets.only(
    bottom: 10),
    decoration: BoxDecoration(
    color: const Color(0xFF2C1F28),
    borderRadius:
    BorderRadius.circular(14),
    border: Border(
    left: BorderSide(
    color: isOverdue
    ? Colors.red.shade400
        : _pink,
    width: 4,
    ),
    ),
    ),
    child: Padding(
    padding:
    const EdgeInsets.all(14),
    child: Row(
    children: [
    Container(
    width: 48,
    height: 48,
    decoration: BoxDecoration(
    color: isOverdue
    ? Colors.red.shade900
        .withOpacity(0.5)
        : _pink.withOpacity(
    0.15),
    borderRadius:
    BorderRadius.circular(
    10),
    ),
    child: Column(
    mainAxisAlignment:
    MainAxisAlignment
        .center,
    children: [
    Text(
    '$daysLeft',
    style: TextStyle(
    fontFamily:
    'PlayfairDisplay',
    fontSize: 18,
    fontWeight:
    FontWeight.w700,
    color: isOverdue
    ? Colors
        .red.shade300
        : _pink,
    ),
    ),
    Text(
    'days',
    style: TextStyle(
    fontFamily: 'DMSans',
    fontSize: 8,
    color: isOverdue
    ? Colors
        .red.shade300
        : const Color(
    0xFF9A7F8A),
    ),
    ),
    ],
    ),
    ),
    const SizedBox(width: 12),
    Expanded(
    child: Column(
    crossAxisAlignment:
    CrossAxisAlignment
        .start,
    children: [
    Text(
    order['outfit_name'] ??
    '',
    style: const TextStyle(
    fontFamily: 'DMSans',
    fontSize: 14,
    fontWeight:
    FontWeight.w600,
    color: Colors.white,
    ),
    ),
    const SizedBox(height: 2),
    Text(
    dueDate != null
    ? 'Due ${dueDate.day}/${dueDate.month}/${dueDate.year}'
        : '',
    style: const TextStyle(
    fontFamily: 'DMSans',
    fontSize: 11,
    color:
    Color(0xFF9A7F8A),
    ),
    ),
    ],
    ),
    ),
    if (price != null)
    Text(
    '₦${double.tryParse(price.toString())?.toStringAsFixed(0) ?? price}',
    style: const TextStyle(
    fontFamily:
    'PlayfairDisplay',
    fontSize: 15,
    color: Color(0xFFF4C0D1),
    ),
    ),
    ],
    ),
    ),
    ),
    );
    }).toList(),
    ),
    ],
    ),
    ),
    ),
            // Recent Orders
            Transform.translate(
              offset: const Offset(0, -60),
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: _pinkBlush,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(
                    20, 24, 20, 100),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _pinkSoft,
                          borderRadius:
                          BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recent Orders',
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _black,
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            final homeState = context
                                .findAncestorStateOfType<_HomeScreenState>();
                            homeState?.setState(
                                    () => homeState._currentIndex = 2);
                          },
                          child: const Text(
                            'See all',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 11,
                              color: _pink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_loading)
                      const Center(
                        child: CircularProgressIndicator(
                          color: _pink,
                          strokeWidth: 2,
                        ),
                      )
                    else if (_recentOrders.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 36,
                                color: _pink.withOpacity(0.3),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'No orders yet',
                                style: TextStyle(
                                  fontFamily: 'PlayfairDisplay',
                                  fontSize: 14,
                                  color: Color(0xFFB090A0),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Column(
                        children: _recentOrders.map((order) {
                          final price = order['price'];
                          final status = order['status'] ?? 'pending';

                          Color statusColor;
                          switch (status) {
                            case 'pending':
                              statusColor = const Color(0xFFED93B1);
                              break;
                            case 'in_progress':
                              statusColor = const Color(0xFFEFD27B);
                              break;
                            case 'done':
                              statusColor = const Color(0xFF7BC47F);
                              break;
                            default:
                              statusColor = const Color(0xFFED93B1);
                          }

                          return GestureDetector(
                            onTap: () {
                              final homeState = context
                                  .findAncestorStateOfType<
                              _HomeScreenState>();
                              homeState?.setState(
                                      () => homeState._currentIndex = 2);
                            },
                            child: Container(
                              margin:
                              const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius:
                                BorderRadius.circular(14),
                                border: Border.all(
                                    color: _pinkSoft),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          order['outfit_name'] ?? '',
                                          style: const TextStyle(
                                            fontFamily:
                                            'PlayfairDisplay',
                                            fontSize: 14,
                                            fontWeight:
                                            FontWeight.w700,
                                            color: _black,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          order['client_name'] ?? '',
                                          style: const TextStyle(
                                            fontFamily: 'DMSans',
                                            fontSize: 11,
                                            color: Color(0xFF9A7F8A),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets
                                        .symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: statusColor
                                          .withOpacity(0.15),
                                      borderRadius:
                                      BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      status == 'in_progress'
                                          ? 'In Progress'
                                          : status[0].toUpperCase() +
                                          status.substring(1),
                                      style: TextStyle(
                                        fontFamily: 'DMSans',
                                        fontSize: 9,
                                        fontWeight: FontWeight.w600,
                                        color: statusColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (price != null)
                                    Text(
                                      '₦${double.tryParse(price.toString())?.toStringAsFixed(0) ?? price}',
                                      style: const TextStyle(
                                        fontFamily: 'PlayfairDisplay',
                                        fontSize: 14,
                                        color: _pink,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
            ),
    ],
    ),
    ),
    );
  }
}

// ─── STAT CARD ───────────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String number;
  final String label;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.number,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
            vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border:
          Border.all(color: color.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(number,
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontSize: 18,
                      color: color,
                    )),
                Text(label,
                    style: const TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 8,
                      color: Color(0xFF9A7F8A),
                    )),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── QUICK ACTION BUTTON ─────────────────────────────────────────────────────
class _QuickActionBtn extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionBtn({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  static const _black = Color(0xFF1A1015);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border:
          Border.all(color: color.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: _black,
                      )),
                  Text(subtitle,
                      style: const TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 9,
                        color: Color(0xFFB090A0),
                      )),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: color, size: 14),
          ],
        ),
      ),
    );
  }
}

// ─── PLACEHOLDER TAB ─────────────────────────────────────────────────────────
class _PlaceholderTab extends StatelessWidget {
  final String label;
  const _PlaceholderTab({required this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'PlayfairDisplay',
          fontSize: 28,
          fontStyle: FontStyle.italic,
          color: Color(0xFFD4537E),
        ),
      ),
    );
  }
}