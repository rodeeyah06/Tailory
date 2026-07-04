import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/order_model.dart';
import '../../../shared/services/supabase_service.dart';
import '../../clients/models/client_model.dart';
import '../../../shared/services/notification_service.dart';

class AddOrderScreen extends StatefulWidget {
  final ClientModel client;

  const AddOrderScreen({super.key, required this.client});

  @override
  State<AddOrderScreen> createState() => _AddOrderScreenState();
}

class _AddOrderScreenState extends State<AddOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _outfitNameController = TextEditingController();
  final _fabricTypeController = TextEditingController();
  final _priceController = TextEditingController();
  final _depositController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime? _dueDate;
  bool _isLoading = false;

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkBlush = Color(0xFFFBEAF0);
  static const _pinkSoft = Color(0xFFF4C0D1);

  @override
  void dispose() {
    _outfitNameController.dispose();
    _fabricTypeController.dispose();
    _priceController.dispose();
    _depositController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate:
      DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate:
      DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFD4537E),
              onPrimary: Colors.white,
              surface: Color(0xFFFDF8F2),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final result = await SupabaseService.instance.addOrder(
        clientId: widget.client.id,
        clientName: widget.client.name,
        outfitName: _outfitNameController.text.trim(),
        fabricType: _fabricTypeController.text.trim().isEmpty
            ? null
            : _fabricTypeController.text.trim(),
        price: _priceController.text.trim().isEmpty
            ? null
            : double.tryParse(_priceController.text.trim()),
        depositPaid:
        _depositController.text.trim().isEmpty
            ? 0
            : double.tryParse(
            _depositController.text.trim()) ??
            0,
        dueDate: _dueDate,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );

      if (result != null) {
        final order = OrderModel.fromMap(result);

        if (order.dueDate != null) {
          final notificationId =
          order.id.hashCode & 0x7FFFFFFF; // ensure positive int
          await NotificationService.scheduleDueDateNotification(
            id: notificationId,
            outfitName: order.outfitName,
            clientName: order.clientName,
            dueDate: order.dueDate!,
          );
        }

        if (mounted) Navigator.pop(context, order);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFE85454),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _black,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding:
              const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 38, height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E1F28),
                        borderRadius:
                        BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'New Order',
                        style: TextStyle(
                          fontFamily: 'PlayfairDisplay',
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          fontStyle: FontStyle.italic,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        widget.client.name,
                        style: const TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 12,
                          color: Color(0xFF9A7F8A),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: _cream,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                      24, 24, 24, 40),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        // Order Details header
                        Row(
                          children: [
                            const Expanded(
                              child: Divider(
                                  color:
                                  Color(0xFFF4C0D1)),
                            ),
                            const Padding(
                              padding:
                              EdgeInsets.symmetric(
                                  horizontal: 12),
                              child: Text(
                                'Order Details',
                                style: TextStyle(
                                  fontFamily:
                                  'PlayfairDisplay',
                                  fontSize: 16,
                                  fontWeight:
                                  FontWeight.w700,
                                  color:
                                  Color(0xFF1A1015),
                                ),
                              ),
                            ),
                            const Expanded(
                              child: Divider(
                                  color:
                                  Color(0xFFF4C0D1)),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        _buildLabel('Outfit name'),
                        const SizedBox(height: 8),
                        _buildField(
                          controller:
                          _outfitNameController,
                          hint: 'e.g. Aso-oke agbada set',
                          validator: (v) =>
                          v == null || v.isEmpty
                              ? 'Enter outfit name'
                              : null,
                        ),

                        const SizedBox(height: 16),

                        _buildLabel('Fabric type'),
                        const SizedBox(height: 8),
                        _buildField(
                          controller:
                          _fabricTypeController,
                          hint:
                          'e.g. Ankara, Lace, Chiffon',
                        ),

                        const SizedBox(height: 16),

                        _buildLabel('Price (₦)'),
                        const SizedBox(height: 8),
                        _buildField(
                          controller: _priceController,
                          hint: 'e.g. 45000',
                          keyboardType:
                          TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter
                                .digitsOnly
                          ],
                        ),

                        const SizedBox(height: 16),

                        _buildLabel('Deposit paid (₦)'),
                        const SizedBox(height: 8),
                        _buildField(
                          controller: _depositController,
                          hint: 'e.g. 10000',
                          keyboardType:
                          TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter
                                .digitsOnly
                          ],
                        ),

                        const SizedBox(height: 16),

                        _buildLabel('Notes (optional)'),
                        const SizedBox(height: 8),
                        _buildField(
                          controller: _notesController,
                          hint:
                          'e.g. Client wants puffed sleeves',
                          maxLines: 3,
                        ),

                        const SizedBox(height: 24),

                        // Due date
                        Row(
                          children: [
                            const Expanded(
                              child: Divider(
                                  color:
                                  Color(0xFFF4C0D1)),
                            ),
                            const Padding(
                              padding:
                              EdgeInsets.symmetric(
                                  horizontal: 12),
                              child: Text(
                                'Due Date',
                                style: TextStyle(
                                  fontFamily:
                                  'PlayfairDisplay',
                                  fontSize: 16,
                                  fontWeight:
                                  FontWeight.w700,
                                  color:
                                  Color(0xFF1A1015),
                                ),
                              ),
                            ),
                            const Expanded(
                              child: Divider(
                                  color:
                                  Color(0xFFF4C0D1)),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        GestureDetector(
                          onTap: _pickDate,
                          child: Container(
                            width: double.infinity,
                            padding:
                            const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14),
                            decoration: BoxDecoration(
                              color: _pinkBlush,
                              borderRadius:
                              BorderRadius.circular(
                                  12),
                              border: Border.all(
                                  color: _pinkSoft),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons
                                      .calendar_today_outlined,
                                  color:
                                  Color(0xFFD4537E),
                                  size: 18,
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  _dueDate == null
                                      ? 'Select due date'
                                      : '${_dueDate!.day}/${_dueDate!.month}/${_dueDate!.year}',
                                  style: TextStyle(
                                    fontFamily: 'DMSans',
                                    fontSize: 14,
                                    color: _dueDate == null
                                        ? const Color(
                                        0xFFB090A0)
                                        : _black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),

                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isLoading
                                ? null
                                : _save,
                            style:
                            ElevatedButton.styleFrom(
                              backgroundColor: _pink,
                              foregroundColor:
                              Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(
                                    100),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                              width: 22,
                              height: 22,
                              child:
                              CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                                : const Text(
                              'Save Order',
                              style: TextStyle(
                                fontFamily: 'DMSans',
                                fontSize: 16,
                                fontWeight:
                                FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: 'DMSans',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Color(0xFF1A1015),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      maxLines: maxLines,
      style: const TextStyle(
        fontFamily: 'DMSans',
        fontSize: 14,
        color: Color(0xFF1A1015),
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontFamily: 'DMSans',
          fontSize: 14,
          color: Color(0xFFB090A0),
        ),
        filled: true,
        fillColor: _pinkBlush,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
          const BorderSide(color: _pinkSoft, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
          const BorderSide(color: _pink, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
              color: Color(0xFFE85454), width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
              color: Color(0xFFE85454), width: 1.5),
        ),
      ),
    );
  }
}