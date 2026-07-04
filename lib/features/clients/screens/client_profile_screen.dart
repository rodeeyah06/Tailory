import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/client_model.dart';
import '../../orders/models/order_model.dart';
import '../../orders/screens/add_order_screen.dart';
import '../../orders/screens/order_detail_screen.dart';
import '../../../shared/services/supabase_service.dart';
import 'add_measurements_screen.dart';

class ClientProfileScreen extends StatefulWidget {
  final ClientModel client;
  const ClientProfileScreen({super.key, required this.client});

  @override
  State<ClientProfileScreen> createState() =>
      _ClientProfileScreenState();
}

class _ClientProfileScreenState
    extends State<ClientProfileScreen> {
  List<OrderModel> _orders = [];
  bool _loadingOrders = true;

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _pinkSoft = Color(0xFFF4C0D1);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkBlush = Color(0xFFFBEAF0);

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => _loadingOrders = true);
    try {
      final data = await SupabaseService.instance
          .getOrdersForClient(widget.client.id);
      setState(() {
        _orders =
            data.map((m) => OrderModel.fromMap(m)).toList();
        _loadingOrders = false;
      });
    } catch (e) {
      print('DEBUG: Error loading orders: $e');
      setState(() => _loadingOrders = false);
    }
  }

  String get _initials {
    final parts = widget.client.name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return widget.client.name
        .substring(
        0,
        widget.client.name.length >= 2 ? 2 : 1)
        .toUpperCase();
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
      backgroundColor: _cream,
      body: Column(
        children: [
          // ── DARK HEADER ──
          Container(
            color: _black,
            padding: const EdgeInsets.only(
                top: 52, left: 20, right: 20, bottom: 16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2C1F28),
                          borderRadius:
                          BorderRadius.circular(10),
                          border: Border.all(
                              color:
                              const Color(0xFF4A2E40)),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Color(0xFFED93B1),
                          size: 14,
                        ),
                      ),
                    ),
                    const Text(
                      'Client Record',
                      style: TextStyle(
                        fontFamily: 'PlayfairDisplay',
                        fontSize: 18,
                        fontStyle: FontStyle.italic,
                        color: Colors.white,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _confirmDelete(context),
                      child: Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2C1F28),
                          borderRadius:
                          BorderRadius.circular(10),
                          border: Border.all(
                              color:
                              const Color(0xFF4A2E40)),
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFED93B1),
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Container(
                      width: 52, height: 52,
                      decoration: BoxDecoration(
                        color: _pink,
                        borderRadius:
                        BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          _initials,
                          style: const TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontSize: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.client.name,
                            style: const TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontSize: 20,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            widget.client.phone,
                            style: const TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 11,
                              color: Color(0xFF9A7F8A),
                            ),
                          ),
                          Text(
                            'Since ${widget.client.createdAt.day}/${widget.client.createdAt.month}/${widget.client.createdAt.year}',
                            style: const TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 10,
                              color: Color(0xFF6A4A55),
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.client.detectedSize != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _pink,
                          borderRadius:
                          BorderRadius.circular(8),
                        ),
                        child: Text(
                          'UK ${widget.client.detectedSize}',
                          style: const TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                        child: _ActionBtn(
                          label: 'Share',
                          icon: Icons.share_outlined,
                          filled: true,
                          onTap: () {
                            final m = widget.client.measurements ?? {};
                            final measurements = m.entries
                                .where((e) => e.value != null)
                                .map((e) {
                              final label = e.key
                                  .split('_')
                                  .map((w) =>
                              w[0].toUpperCase() +
                                  w.substring(1))
                                  .join(' ');
                              return '$label: ${e.value}"';
                            }).join('\n');

                            final sizeText =
                            widget.client.detectedSize != null
                                ? '\nSize: UK ${widget.client.detectedSize}'
                                : '';

                            final templateText =
                            widget.client.templateName != null
                                ? '\nOutfit: ${widget.client.templateName}'
                                : '';

                            final text = '''
*${widget.client.name}* — Measurements
Phone: ${widget.client.phone}$sizeText$templateText

$measurements

_Powered by Tailory_''';

                            Share.share(text);
                          },
                        )),
                    const SizedBox(width: 6),
                    Expanded(
                        child: _ActionBtn(
                          label: 'Edit',
                          icon: Icons.edit_outlined,
                          onTap: () async {
                            if (widget.client.templateId == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'No template found for this client'),
                                  backgroundColor: _pink,
                                ),
                              );
                              return;
                            }

                            try {
                              final templateData = await Supabase
                                  .instance.client
                                  .from('measurement_templates')
                                  .select()
                                  .eq('id', widget.client.templateId!)
                                  .maybeSingle();

                              if (templateData == null) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(
                                    const SnackBar(
                                      content:
                                      Text('Template not found'),
                                      backgroundColor: _pink,
                                    ),
                                  );
                                }
                                return;
                              }

                              final fields = List<String>.from(
                                  templateData['fields'] ?? []);

                              if (!mounted) return;

                              final updated =
                              await Navigator.push<ClientModel>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AddMeasurementsScreen(
                                    client: widget.client,
                                    templateId: widget.client.templateId!,
                                    templateName:
                                    widget.client.templateName ?? '',
                                    templateFields: fields,
                                  ),
                                ),
                              );

                              if (updated != null && mounted) {
                                setState(() {});
                              }
                            } catch (e) {
                              print('DEBUG: Error fetching template: $e');
                            }
                          },
                        )
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                        child: _ActionBtn(
                          label: 'Order',
                          icon: Icons.receipt_long_outlined,
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AddOrderScreen(
                                    client: widget.client),
                              ),
                            );
                            _loadOrders();
                          },
                        )),
                    const SizedBox(width: 6),
                    Expanded(
                        child: _ActionBtn(
                          label: 'PDF',
                          icon:
                          Icons.picture_as_pdf_outlined,
                          onTap: () {},
                        )),
                  ],
                ),
              ],
            ),
          ),

          // ── BODY ──
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  // Measurements header
                  // Measurements header
                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Measurements',
                            style: TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontSize: 16,
                              color: _black,
                            ),
                          ),
                          if (widget.client.templateName != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: _pink.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: _pink.withOpacity(0.3)),
                              ),
                              child: Text(
                                widget.client.templateName!,
                                style: const TextStyle(
                                  fontFamily: 'DMSans',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: _pink,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        'Updated ${widget.client.createdAt.day}/${widget.client.createdAt.month}/${widget.client.createdAt.year}',
                        style: const TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 10,
                          color: Color(0xFFB090A0),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  _buildMeasurementBook(),

                  const SizedBox(height: 16),

                  // Notes
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                      BorderRadius.circular(12),
                      border: Border.all(color: _pinkSoft),
                    ),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Notes',
                          style: TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 10,
                            color: _pink,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          (widget.client.notes != null &&
                              widget.client.notes!
                                  .isNotEmpty)
                              ? widget.client.notes!
                              : 'No notes — tap Edit to add',
                          style: TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 13,
                            color: (widget.client.notes !=
                                null &&
                                widget.client.notes!
                                    .isNotEmpty)
                                ? const Color(0xFF5A3040)
                                : const Color(0xFFB090A0),
                            fontStyle: (widget.client
                                .notes !=
                                null &&
                                widget.client.notes!
                                    .isNotEmpty)
                                ? FontStyle.normal
                                : FontStyle.italic,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Orders
                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Orders',
                        style: TextStyle(
                          fontFamily: 'PlayfairDisplay',
                          fontSize: 16,
                          color: _black,
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AddOrderScreen(
                                  client: widget.client),
                            ),
                          );
                          _loadOrders();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: _pinkBlush,
                            borderRadius:
                            BorderRadius.circular(8),
                          ),
                          child: const Text(
                            '+ Add',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 10,
                              color: _pink,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  _loadingOrders
                      ? const Center(
                    child: CircularProgressIndicator(
                      color: _pink,
                    ),
                  )
                      : _orders.isEmpty
                      ? Container(
                    width: double.infinity,
                    padding:
                    const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                      BorderRadius.circular(
                          12),
                      border: Border.all(
                          color: _pinkSoft),
                    ),
                    child: const Text(
                      'No orders yet — tap + Add to create one',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 12,
                        color: Color(0xFFB090A0),
                        fontStyle:
                        FontStyle.italic,
                      ),
                    ),
                  )
                      : Column(
                    children: _orders
                        .map((order) =>
                        GestureDetector(
                          onTap: () async {
                            await Navigator
                                .push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    OrderDetailScreen(
                                        order:
                                        order),
                              ),
                            );
                            _loadOrders();
                          },
                          child: Container(
                            margin: const EdgeInsets
                                .only(bottom: 8),
                            padding:
                            const EdgeInsets
                                .all(12),
                            decoration:
                            BoxDecoration(
                              color: _black,
                              borderRadius:
                              BorderRadius
                                  .circular(
                                  12),
                            ),
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment
                                      .spaceBetween,
                                  children: [
                                    Expanded(
                                      child:
                                      Text(
                                        order.outfitName,
                                        style: const TextStyle(
                                            fontFamily:
                                            'DMSans',
                                            fontSize:
                                            13,
                                            fontWeight:
                                            FontWeight
                                                .w500,
                                            color: Colors
                                                .white),
                                      ),
                                    ),
                                    if (order.price !=
                                        null)
                                      Text(
                                        '₦${order.price!.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                            fontFamily:
                                            'PlayfairDisplay',
                                            fontSize:
                                            14,
                                            color: Color(
                                                0xFFF4C0D1),
                                            fontWeight:
                                            FontWeight
                                                .w500),
                                      ),
                                  ],
                                ),
                                if (order.fabricType !=
                                    null) ...[
                                  const SizedBox(
                                      height: 4),
                                  Text(
                                    order.fabricType!,
                                    style: const TextStyle(
                                        fontFamily:
                                        'DMSans',
                                        fontSize:
                                        11,
                                        color: Color(
                                            0xFF9A7F8A)),
                                  ),
                                ],
                                if (order.dueDate !=
                                    null) ...[
                                  const SizedBox(
                                      height: 4),
                                  Text(
                                    'Due ${order.dueDate!.day}/${order.dueDate!.month}/${order.dueDate!.year}',
                                    style: const TextStyle(
                                        fontFamily:
                                        'DMSans',
                                        fontSize:
                                        10,
                                        color: Color(
                                            0xFF7A5060),
                                        fontStyle:
                                        FontStyle
                                            .italic),
                                  ),
                                ],
                                const SizedBox(
                                    height: 8),
                                Container(
                                  padding: const EdgeInsets
                                      .symmetric(
                                      horizontal:
                                      8,
                                      vertical:
                                      3),
                                  decoration:
                                  BoxDecoration(
                                    color:
                                    _pinkBlush,
                                    borderRadius:
                                    BorderRadius
                                        .circular(
                                        6),
                                  ),
                                  child: Text(
                                    _statusLabel(
                                        order.status),
                                    style: const TextStyle(
                                        fontFamily:
                                        'DMSans',
                                        fontSize:
                                        9,
                                        color: _pink,
                                        fontWeight:
                                        FontWeight
                                            .w500),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ))
                        .toList(),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMeasurementBook() {
    final m = widget.client.measurements ?? {};

    if (m.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _pinkSoft),
        ),
        child: const Center(
          child: Text(
            'No measurements recorded yet',
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 13,
              color: Color(0xFFB090A0),
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      );
    }

    final filledEntries = m.entries.toList();
    final leftFields = <MapEntry<String, dynamic>>[];
    final rightFields = <MapEntry<String, dynamic>>[];
    for (int i = 0; i < filledEntries.length; i++) {
      if (i % 2 == 0) {
        leftFields.add(filledEntries[i]);
      } else {
        rightFields.add(filledEntries[i]);
      }
    }

    String labelFromKey(String key) {
      const allFields = {
        'head': 'Head', 'neck': 'Neck',
        'shoulder': 'Shoulder', 'epaule': 'Epaule',
        'upper_bust': 'Upper Bust', 'bust': 'Bust',
        'chest': 'Chest', 'under_bust': 'Under Bust',
        'shoulder_to_upper_bust': 'Shldr to Upper Bust',
        'shoulder_to_bust': 'Shldr to Bust',
        'shoulder_to_under_bust': 'Shldr to Under Bust',
        'nipple_to_nipple': 'Nip to Nip',
        'half_length': 'Half Length', 'waist': 'Waist',
        'hips': 'Hips', 'round_thigh': 'Round Thigh',
        'fl_shirt_blouse': 'FL Shirt/Blouse',
        'fl_shorts': 'FL Shorts', 'fl_skirt': 'FL Skirt',
        'fl_pants': 'FL Pants', 'fl_dress': 'FL Dress',
        'sleeve_long': 'Sleeve Long',
        'sleeve_short': 'Sleeve Short',
        'sleeve_3q': 'Sleeve ¾', 'round_arm': 'Round Arm',
        'arm_hole': 'Arm Hole', 'wrist': 'Wrist',
        'round_neck': 'Round Neck', 'bicep': 'Bicep',
        'stomach': 'Stomach', 'hip': 'Hip',
        'across_hip': 'Across Hip',
        'sleeve_length': 'Sleeve Length',
        'round_sleeve': 'Round Sleeve',
        'top_length': 'Top Length',
        'trouser_waist': 'Trouser Waist',
        'trouser_hip': 'Trouser Hip', 'seat': 'Seat',
        'waist_to_seat': 'Waist to Seat',
        'waist_to_calf': 'Waist to Calf',
        'thigh': 'Thigh', 'round_knee': 'Round Knee',
        'round_calf': 'Round Calf', 'ankle': 'Ankle',
        'trouser_length': 'Trouser Length',
        'crotch_depth': 'Crotch Depth',
        'age': 'Age', 'height': 'Height',
        'sleeve': 'Sleeve',
      };
      return allFields[key] ?? key;
    }

    final bookHeight =
    (filledEntries.length * 44.0 / 2).clamp(200.0, 400.0);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFDF6EE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _pinkSoft),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Pink spine
          Container(
            width: 8,
            height: bookHeight,
            decoration: const BoxDecoration(
              color: _pink,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                bottomLeft: Radius.circular(16),
              ),
            ),
          ),

          // Left column
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  vertical: 12, horizontal: 8),
              child: Column(
                children: leftFields
                    .map((e) => _measRow(
                    labelFromKey(e.key),
                    e.value?.toString()))
                    .toList(),
              ),
            ),
          ),

          // Silhouette
          SizedBox(
            width: 72,
            height: bookHeight,
            child: CustomPaint(
              painter: widget.client.gender == 'male'
                  ? _MaleSilhouettePainter()
                  : widget.client.gender == 'children'
                  ? _ChildSilhouettePainter()
                  : _FemaleSilhouettePainter(),
            ),
          ),

          // Right column
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  vertical: 12, horizontal: 8),
              child: Column(
                children: rightFields
                    .map((e) => _measRow(
                    labelFromKey(e.key),
                    e.value?.toString()))
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _measRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'DMSans',
              fontSize: 8,
              color: Color(0xFFB090A0),
              letterSpacing: 0.04,
            ),
          ),
          Text(
            value != null ? '$value"' : '—',
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 15,
              color: value != null
                  ? _pink
                  : const Color(0xFFD0B0C0),
              fontWeight: FontWeight.w500,
            ),
          ),
          Container(
              height: 1,
              color: const Color(0xFFEDE4DC)),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Delete client?',
          style: TextStyle(
            fontFamily: 'PlayfairDisplay',
            fontSize: 18,
          ),
        ),
        content: Text(
          'This will permanently delete ${widget.client.name} and all their data.',
          style: const TextStyle(
            fontFamily: 'DMSans',
            fontSize: 13,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(
                    fontFamily: 'DMSans',
                    color: Colors.grey)),
          ),
          TextButton(
            onPressed: () async {
              await SupabaseService.instance
                  .deleteClient(widget.client.id);
              if (mounted) {
                Navigator.pop(context);
                Navigator.pop(context);
              }
            },
            child: const Text('Delete',
                style: TextStyle(
                    fontFamily: 'DMSans',
                    color: Color(0xFFD4537E))),
          ),
        ],
      ),
    );
  }
}

// ─── ACTION BUTTON ───────────────────────────────────────────────────────────
class _ActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.label,
    required this.icon,
    this.filled = false,
    required this.onTap,
  });

  static const _pink = Color(0xFFD4537E);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: filled ? _pink : const Color(0xFF2C1F28),
          borderRadius: BorderRadius.circular(10),
          border: filled
              ? null
              : Border.all(
              color: const Color(0xFF4A2E40)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: filled
                  ? Colors.white
                  : const Color(0xFFF4C0D1),
              size: 12,
            ),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: filled
                    ? Colors.white
                    : const Color(0xFFF4C0D1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── FEMALE SILHOUETTE ────────────────────────────────────────────────────────
class _FemaleSilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD4537E)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final dashPaint = Paint()
      ..color = const Color(0xFFD4537E).withOpacity(0.4)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    final cx = size.width / 2;
    final scale = size.height / 320;

    canvas.drawCircle(
        Offset(cx, 18 * scale), 10 * scale, paint);
    canvas.drawLine(Offset(cx, 28 * scale),
        Offset(cx, 35 * scale), paint);

    final shoulderPath = Path()
      ..moveTo(cx - 18, 42 * scale)
      ..quadraticBezierTo(
          cx - 20, 37 * scale, cx - 14, 35 * scale)
      ..lineTo(cx, 35 * scale)
      ..lineTo(cx + 14, 35 * scale)
      ..quadraticBezierTo(
          cx + 20, 37 * scale, cx + 18, 42 * scale);
    canvas.drawPath(shoulderPath, paint);

    final torsoLeft = Path()
      ..moveTo(cx - 18, 42 * scale)
      ..cubicTo(cx - 22, 55 * scale, cx - 20, 70 * scale,
          cx - 16, 82 * scale)
      ..cubicTo(cx - 14, 92 * scale, cx - 18, 105 * scale,
          cx - 16, 118 * scale)
      ..lineTo(cx - 14, 140 * scale);
    canvas.drawPath(torsoLeft, paint);

    final torsoRight = Path()
      ..moveTo(cx + 18, 42 * scale)
      ..cubicTo(cx + 22, 55 * scale, cx + 20, 70 * scale,
          cx + 16, 82 * scale)
      ..cubicTo(cx + 14, 92 * scale, cx + 18, 105 * scale,
          cx + 16, 118 * scale)
      ..lineTo(cx + 14, 140 * scale);
    canvas.drawPath(torsoRight, paint);

    final armLeft = Path()
      ..moveTo(cx - 18, 44 * scale)
      ..cubicTo(cx - 26, 60 * scale, cx - 28, 80 * scale,
          cx - 24, 98 * scale);
    canvas.drawPath(armLeft, paint);

    final armRight = Path()
      ..moveTo(cx + 18, 44 * scale)
      ..cubicTo(cx + 26, 60 * scale, cx + 28, 80 * scale,
          cx + 24, 98 * scale);
    canvas.drawPath(armRight, paint);

    canvas.drawCircle(
        Offset(cx - 22, 102 * scale), 4 * scale, paint);
    canvas.drawCircle(
        Offset(cx + 22, 102 * scale), 4 * scale, paint);

    canvas.drawLine(Offset(cx - 14, 140 * scale),
        Offset(cx - 12, 185 * scale), paint);
    canvas.drawLine(Offset(cx + 14, 140 * scale),
        Offset(cx + 12, 185 * scale), paint);
    canvas.drawLine(Offset(cx - 14, 185 * scale),
        Offset(cx - 20, 185 * scale), paint);
    canvas.drawLine(Offset(cx + 14, 185 * scale),
        Offset(cx + 20, 185 * scale), paint);

    _drawDashedLine(canvas, dashPaint,
        Offset(cx - 16, 57 * scale),
        Offset(cx + 16, 57 * scale));
    _drawDashedLine(canvas, dashPaint,
        Offset(cx - 14, 80 * scale),
        Offset(cx + 14, 80 * scale));
    _drawDashedLine(canvas, dashPaint,
        Offset(cx - 15, 102 * scale),
        Offset(cx + 15, 102 * scale));

    final dotPaint = Paint()
      ..color = const Color(0xFFD4537E)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
        Offset(cx, 57 * scale), 2.5 * scale, dotPaint);
    canvas.drawCircle(
        Offset(cx, 80 * scale), 2.5 * scale, dotPaint);
    canvas.drawCircle(
        Offset(cx, 102 * scale), 2.5 * scale, dotPaint);
  }

  void _drawDashedLine(
      Canvas canvas, Paint paint, Offset start, Offset end) {
    const dashWidth = 3.0;
    const dashSpace = 2.5;
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final dist = (end - start).distance;
    final steps = dist / (dashWidth + dashSpace);
    for (int i = 0; i < steps; i++) {
      final t1 = i / steps;
      final t2 =
          (i + dashWidth / (dashWidth + dashSpace)) / steps;
      canvas.drawLine(
        Offset(start.dx + dx * t1, start.dy + dy * t1),
        Offset(start.dx + dx * t2, start.dy + dy * t2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ─── MALE SILHOUETTE ──────────────────────────────────────────────────────────
class _MaleSilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF3C4589)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final dashPaint = Paint()
      ..color = const Color(0xFF3C4589).withOpacity(0.4)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    final cx = size.width / 2;
    final scale = size.height / 320;

    canvas.drawCircle(
        Offset(cx, 18 * scale), 11 * scale, paint);
    canvas.drawLine(Offset(cx - 4, 29 * scale),
        Offset(cx - 4, 36 * scale), paint);
    canvas.drawLine(Offset(cx + 4, 29 * scale),
        Offset(cx + 4, 36 * scale), paint);
    canvas.drawLine(Offset(cx - 4, 36 * scale),
        Offset(cx - 22, 44 * scale), paint);
    canvas.drawLine(Offset(cx + 4, 36 * scale),
        Offset(cx + 22, 44 * scale), paint);

    final torsoLeft = Path()
      ..moveTo(cx - 22, 44 * scale)
      ..cubicTo(cx - 24, 60 * scale, cx - 22, 80 * scale,
          cx - 20, 100 * scale)
      ..lineTo(cx - 18, 140 * scale);
    canvas.drawPath(torsoLeft, paint);

    final torsoRight = Path()
      ..moveTo(cx + 22, 44 * scale)
      ..cubicTo(cx + 24, 60 * scale, cx + 22, 80 * scale,
          cx + 20, 100 * scale)
      ..lineTo(cx + 18, 140 * scale);
    canvas.drawPath(torsoRight, paint);

    canvas.drawLine(Offset(cx - 18, 140 * scale),
        Offset(cx + 18, 140 * scale), paint);

    final armLeft = Path()
      ..moveTo(cx - 22, 46 * scale)
      ..cubicTo(cx - 30, 64 * scale, cx - 32, 88 * scale,
          cx - 28, 106 * scale);
    canvas.drawPath(armLeft, paint);

    final armRight = Path()
      ..moveTo(cx + 22, 46 * scale)
      ..cubicTo(cx + 30, 64 * scale, cx + 32, 88 * scale,
          cx + 28, 106 * scale);
    canvas.drawPath(armRight, paint);

    canvas.drawCircle(
        Offset(cx - 27, 110 * scale), 4 * scale, paint);
    canvas.drawCircle(
        Offset(cx + 27, 110 * scale), 4 * scale, paint);

    canvas.drawLine(Offset(cx - 14, 140 * scale),
        Offset(cx - 13, 185 * scale), paint);
    canvas.drawLine(Offset(cx + 14, 140 * scale),
        Offset(cx + 13, 185 * scale), paint);
    canvas.drawLine(Offset(cx - 13, 185 * scale),
        Offset(cx - 20, 185 * scale), paint);
    canvas.drawLine(Offset(cx + 13, 185 * scale),
        Offset(cx + 20, 185 * scale), paint);

    _drawDashedLine(canvas, dashPaint,
        Offset(cx - 22, 60 * scale),
        Offset(cx + 22, 60 * scale));
    _drawDashedLine(canvas, dashPaint,
        Offset(cx - 20, 100 * scale),
        Offset(cx + 20, 100 * scale));

    final dotPaint = Paint()
      ..color = const Color(0xFF3C4589)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
        Offset(cx, 60 * scale), 2.5 * scale, dotPaint);
    canvas.drawCircle(
        Offset(cx, 100 * scale), 2.5 * scale, dotPaint);
  }

  void _drawDashedLine(
      Canvas canvas, Paint paint, Offset start, Offset end) {
    const dashWidth = 3.0;
    const dashSpace = 2.5;
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final dist = (end - start).distance;
    final steps = dist / (dashWidth + dashSpace);
    for (int i = 0; i < steps; i++) {
      final t1 = i / steps;
      final t2 =
          (i + dashWidth / (dashWidth + dashSpace)) / steps;
      canvas.drawLine(
        Offset(start.dx + dx * t1, start.dy + dy * t1),
        Offset(start.dx + dx * t2, start.dy + dy * t2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ─── CHILD SILHOUETTE ─────────────────────────────────────────────────────────
class _ChildSilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF085041)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final dashPaint = Paint()
      ..color = const Color(0xFF085041).withOpacity(0.4)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    final cx = size.width / 2;
    final scale = size.height / 320;

    canvas.drawCircle(
        Offset(cx, 20 * scale), 14 * scale, paint);
    canvas.drawLine(Offset(cx, 34 * scale),
        Offset(cx, 42 * scale), paint);
    canvas.drawLine(Offset(cx, 42 * scale),
        Offset(cx - 16, 50 * scale), paint);
    canvas.drawLine(Offset(cx, 42 * scale),
        Offset(cx + 16, 50 * scale), paint);

    final torsoLeft = Path()
      ..moveTo(cx - 16, 50 * scale)
      ..cubicTo(cx - 18, 64 * scale, cx - 16, 78 * scale,
          cx - 14, 100 * scale)
      ..lineTo(cx - 12, 120 * scale);
    canvas.drawPath(torsoLeft, paint);

    final torsoRight = Path()
      ..moveTo(cx + 16, 50 * scale)
      ..cubicTo(cx + 18, 64 * scale, cx + 16, 78 * scale,
          cx + 14, 100 * scale)
      ..lineTo(cx + 12, 120 * scale);
    canvas.drawPath(torsoRight, paint);

    final armLeft = Path()
      ..moveTo(cx - 16, 52 * scale)
      ..cubicTo(cx - 22, 66 * scale, cx - 24, 82 * scale,
          cx - 20, 96 * scale);
    canvas.drawPath(armLeft, paint);

    final armRight = Path()
      ..moveTo(cx + 16, 52 * scale)
      ..cubicTo(cx + 22, 66 * scale, cx + 24, 82 * scale,
          cx + 20, 96 * scale);
    canvas.drawPath(armRight, paint);

    canvas.drawCircle(
        Offset(cx - 19, 99 * scale), 3 * scale, paint);
    canvas.drawCircle(
        Offset(cx + 19, 99 * scale), 3 * scale, paint);

    canvas.drawLine(Offset(cx - 10, 120 * scale),
        Offset(cx - 10, 160 * scale), paint);
    canvas.drawLine(Offset(cx + 10, 120 * scale),
        Offset(cx + 10, 160 * scale), paint);
    canvas.drawLine(Offset(cx - 10, 160 * scale),
        Offset(cx - 16, 160 * scale), paint);
    canvas.drawLine(Offset(cx + 10, 160 * scale),
        Offset(cx + 16, 160 * scale), paint);

    _drawDashedLine(canvas, dashPaint,
        Offset(cx - 14, 68 * scale),
        Offset(cx + 14, 68 * scale));
    _drawDashedLine(canvas, dashPaint,
        Offset(cx - 13, 96 * scale),
        Offset(cx + 13, 96 * scale));

    final dotPaint = Paint()
      ..color = const Color(0xFF085041)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
        Offset(cx, 68 * scale), 2 * scale, dotPaint);
    canvas.drawCircle(
        Offset(cx, 96 * scale), 2 * scale, dotPaint);
  }

  void _drawDashedLine(
      Canvas canvas, Paint paint, Offset start, Offset end) {
    const dashWidth = 3.0;
    const dashSpace = 2.5;
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final dist = (end - start).distance;
    final steps = dist / (dashWidth + dashSpace);
    for (int i = 0; i < steps; i++) {
      final t1 = i / steps;
      final t2 =
          (i + dashWidth / (dashWidth + dashSpace)) / steps;
      canvas.drawLine(
        Offset(start.dx + dx * t1, start.dy + dy * t1),
        Offset(start.dx + dx * t2, start.dy + dy * t2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}