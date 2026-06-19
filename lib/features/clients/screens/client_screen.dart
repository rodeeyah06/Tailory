import 'package:flutter/material.dart';
import '../models/client_model.dart';
import 'client_profile_screen.dart';

class ClientsScreen extends StatefulWidget {
  final List<ClientModel> clients;
  final Function(ClientModel) onClientUpdated;

  const ClientsScreen({
    super.key,
    required this.clients,
    required this.onClientUpdated,
  });

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _pinkSoft = Color(0xFFF4C0D1);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkBlush = Color(0xFFFBEAF0);

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ClientModel> get _displayList {
    if (_query.isEmpty) return widget.clients;
    return widget.clients
        .where((c) =>
    c.name.toLowerCase().contains(_query) ||
        c.phone.contains(_query))
        .toList();
  }

  final List<Color> _avatarColors = const [
    Color(0xFFFBEAF0),
    Color(0xFFF1EFE8),
    Color(0xFFEEF1FB),
    Color(0xFFE8F5EE),
  ];

  final List<Color> _avatarTextColors = const [
    Color(0xFFD4537E),
    Color(0xFF5F5E5A),
    Color(0xFF3C4589),
    Color(0xFF0F6E56),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _black,
      body: Column(
        children: [
          // ── Dark header ──
          Container(
            color: _black,
            padding: const EdgeInsets.fromLTRB(20, 52, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Clients',
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      fontStyle: FontStyle.italic,
                      color: Colors.white,
                    )),
                const SizedBox(height: 2),
                Text('${widget.clients.length} total clients',
                    style: const TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 13,
                      color: Color(0xFF9A7F8A),
                    )),
                const SizedBox(height: 16),
                Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E1F28),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF3A2030)),
                  ),
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 14,
                      color: Colors.white,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Search clients...',
                      hintStyle: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 14,
                        color: Color(0xFF6B5060),
                      ),
                      prefixIcon: Icon(Icons.search_rounded,
                          color: Color(0xFF6B5060), size: 20),
                      border: InputBorder.none,
                      contentPadding:
                      EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Client list ──
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: _cream,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
              ),
              child: _displayList.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                padding: const EdgeInsets.fromLTRB(
                    16, 20, 16, 100),
                itemCount: _displayList.length,
                itemBuilder: (context, index) {
                  final client = _displayList[index];
                  final colorIndex = index % 4;
                  return _ClientTile(
                    client: client,
                    index: index,
                    avatarColor: _avatarColors[colorIndex],
                    avatarTextColor:
                    _avatarTextColors[colorIndex],
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ClientProfileScreen(
                                  client: client),
                        ),
                      );
                    },
                  );
                },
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
            Icon(Icons.people_outline_rounded,
                size: 56, color: _pink.withOpacity(0.3)),
            const SizedBox(height: 16),
            const Text('No clients yet',
                style: TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 20,
                  fontStyle: FontStyle.italic,
                  color: Color(0xFFB090A0),
                )),
            const SizedBox(height: 8),
            const Text('Tap + to add your first client',
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 13,
                  color: Color(0xFFC0A0B0),
                )),
          ],
        ),
      ),
    );
  }
}

class _ClientTile extends StatelessWidget {
  final ClientModel client;
  final int index;
  final Color avatarColor;
  final Color avatarTextColor;
  final VoidCallback onTap;

  const _ClientTile({
    required this.client,
    required this.index,
    required this.avatarColor,
    required this.avatarTextColor,
    required this.onTap,
  });

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _pinkSoft = Color(0xFFF4C0D1);
  static const _cream = Color(0xFFFDF8F2);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(
            horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: _cream,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _pinkSoft),
        ),
        child: Row(children: [
          SizedBox(
            width: 24,
            child: Text(
              '${(index + 1).toString().padLeft(2, '0')}',
              style: const TextStyle(
                fontFamily: 'DMSans',
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: _pink,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: avatarColor,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Center(
              child: Text(
                client.name.isNotEmpty
                    ? client.name[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: avatarTextColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(client.name,
                    style: const TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: _black,
                    )),
                Text(client.phone,
                    style: const TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 11,
                      color: Color(0xFFB090A0),
                    )),
              ],
            ),
          ),
          if (client.detectedSize != null)
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _pink,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'UK ${client.detectedSize}',
                style: const TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          const Icon(Icons.chevron_right_rounded,
              color: Color(0xFFF4C0D1), size: 20),
        ]),
      ),
    );
  }
}