import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/order_model.dart';
import '../../../shared/services/supabase_service.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

class OrderDetailScreen extends StatefulWidget {
  final OrderModel order;

  const OrderDetailScreen({super.key, required this.order});

  @override
  State<OrderDetailScreen> createState() =>
      _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late OrderModel _order;
  bool _isAnalysing = false;

  Uint8List? _dressImage;
  Map<String, dynamic>? _clientData;
  String? _aiDescription;


  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkBlush = Color(0xFFFBEAF0);
  static const _pinkSoft = Color(0xFFF4C0D1);

  @override
  void initState() {
    super.initState();
    _order = widget.order;
    _loadClient();
  }

  Future<void> _loadClient() async {
    try {
      final response = await Supabase.instance.client
          .from('clients')
          .select()
          .eq('id', _order.clientId)
          .maybeSingle();
      setState(() => _clientData = response);
    } catch (e) {
      print('DEBUG: Error loading client: $e');
    }
  }

  Future<void> _pickAndAnalyseDress() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    setState(() {
      _dressImage = bytes;
      _isAnalysing = true;
    });

    try {
      final measurements = _clientData?['measurements'];
      final size = _clientData?['detected_size'];
      final gender = _clientData?['gender'];

      final response = await http.post(
        Uri.parse(
            'https://mdrrrvdnwbctfyqbfxzp.supabase.co/functions/v1/cost-estimate'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization':
          'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1kcnJydmRud2JjdGZ5cWJmeHpwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODE1NDQyNzcsImV4cCI6MjA5NzEyMDI3N30.6OTb5aUyu0EqG6IWk95mkpLplRPltnJEJ94Yqz0hCXY',
        },
        body: jsonEncode({
          'imageBase64': base64Encode(bytes),
          'clientSize': size,
          'measurements': measurements,
          'gender': gender,
        }),
      );

      print('DEBUG cost-estimate status: ${response.statusCode}');
      print('DEBUG cost-estimate body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;

        final expenseItems = (data['expense_items'] as List)
            .map((e) => {
          'description': e['description'],
          'amount': (e['amount'] as num).toDouble(),
          'source': e['source'] ?? 'manual',
        })
            .toList()
            .cast<Map<String, dynamic>>();

        final marketChecklist = (data['market_checklist'] as List)
            .map((e) => {
          'item': e['item'],
          'quantity': e['quantity'],
          'bought': false,
        })
            .toList()
            .cast<Map<String, dynamic>>();

        await SupabaseService.instance.updateOrder(
          orderId: _order.id,
          expenseItems: expenseItems,
          marketChecklist: marketChecklist,
          notes: data['fabric_type'] != null
              ? 'Fabric: ${data['fabric_type']}'
              : null,
        );

        setState(() {
          _order = _order.copyWith(
            expenseItems: expenseItems,
            marketChecklist: marketChecklist,
          );
          _aiDescription = data['description'];
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('AI estimate added! Review and edit as needed.'),
              backgroundColor: Color(0xFFD4537E),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('AI analysis failed. Try again.'),
              backgroundColor: Color(0xFFE85454),
            ),
          );
        }
      }
    } catch (e) {
      print('DEBUG cost-estimate error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFE85454),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isAnalysing = false);
    }
  }

  Future<void> _updateStatus(String status) async {
    if (status == 'done' && _order.balance > 0) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text(
            'Balance still owed',
            style: TextStyle(
              fontFamily: 'PlayfairDisplay',
              fontSize: 18,
              color: Color(0xFF1A1015),
            ),
          ),
          content: Text(
            'This order still has ₦${_order.balance.toStringAsFixed(0)} outstanding. Mark as done anyway?',
            style: const TextStyle(
              fontFamily: 'DMSans',
              fontSize: 13,
              color: Color(0xFF1A1015),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel',
                  style: TextStyle(
                      fontFamily: 'DMSans', color: Colors.grey)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Mark as Done',
                  style: TextStyle(
                      fontFamily: 'DMSans',
                      color: Color(0xFFD4537E))),
            ),
          ],
        ),
      );

      if (confirm != true) return;
    }

    await SupabaseService.instance.updateOrder(
      orderId: _order.id,
      status: status,
    );
    setState(() => _order = _order.copyWith(status: status));
  }

  Future<void> _deleteOrder() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Delete order?',
          style: TextStyle(
            fontFamily: 'PlayfairDisplay',
            fontSize: 18,
          ),
        ),
        content: Text(
          'This will permanently delete the order for ${_order.outfitName}.',
          style: const TextStyle(
            fontFamily: 'DMSans',
            fontSize: 13,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel',
                style: TextStyle(
                    fontFamily: 'DMSans', color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete',
                style: TextStyle(
                    fontFamily: 'DMSans',
                    color: Color(0xFFD4537E))),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await SupabaseService.instance.deleteOrder(_order.id);
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _generateReceipt() async {
    final businessName =
        SupabaseService.instance.businessName ?? 'My Business';
    final balance = _order.balance;
    final isPaidFull = balance <= 0;

    final profile = await SupabaseService.instance.getUserProfile();
    final logoUrl = profile?['business_logo_url'] as String?;

    pw.MemoryImage? logoImage;
    if (logoUrl != null && logoUrl.isNotEmpty) {
      try {
        final response = await http.get(Uri.parse(logoUrl));
        if (response.statusCode == 200) {
          logoImage = pw.MemoryImage(response.bodyBytes);
        }
      } catch (e) {
        print('DEBUG: Error loading logo for PDF: $e');
      }
    }

    final font = await PdfGoogleFonts.notoSansRegular();
    final fontBold = await PdfGoogleFonts.notoSansBold();

    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(
          base: font,
          bold: fontBold,
        ),
        build: (context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(24),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColor.fromHex('#F4C0D1')),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      businessName,
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Container(
                      width: 56,
                      height: 56,
                      decoration: pw.BoxDecoration(
                        color: PdfColor.fromHex('#D4537E'),
                        borderRadius: pw.BorderRadius.circular(10),
                      ),
                      alignment: pw.Alignment.center,
                      child: logoImage != null
                          ? pw.ClipRRect(
                        horizontalRadius: 10,
                        verticalRadius: 10,
                        child: pw.Image(logoImage,
                            width: 56, height: 56,
                            fit: pw.BoxFit.cover),
                      )
                          : pw.Text(
                        businessName.isNotEmpty
                            ? businessName[0].toUpperCase()
                            : '?',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 10),
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      top: pw.BorderSide(color: PdfColors.pink100),
                      bottom: pw.BorderSide(color: PdfColors.pink100),
                    ),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('RECEIPT',
                              style: const pw.TextStyle(
                                  fontSize: 9, color: PdfColors.grey600)),
                          pw.SizedBox(height: 2),
                          pw.Text(
                              '#${_order.id.substring(0, _order.id.length >= 8 ? 8 : _order.id.length).toUpperCase()}',
                              style: pw.TextStyle(
                                  fontSize: 13,
                                  fontWeight: pw.FontWeight.bold)),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text('DATE ISSUED',
                              style: const pw.TextStyle(
                                  fontSize: 9, color: PdfColors.grey600)),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                            style: const pw.TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Text('CLIENT',
                    style: const pw.TextStyle(
                        fontSize: 9, color: PdfColors.grey600)),
                pw.SizedBox(height: 4),
                pw.Text(_order.clientName,
                    style: pw.TextStyle(
                        fontSize: 14, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 20),
                pw.Text('ORDER',
                    style: const pw.TextStyle(
                        fontSize: 9, color: PdfColors.grey600)),
                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(_order.outfitName,
                        style: const pw.TextStyle(fontSize: 13)),
                    if (_order.fabricType != null)
                      pw.Text(_order.fabricType!,
                          style: const pw.TextStyle(
                              fontSize: 12, color: PdfColors.grey600)),
                  ],
                ),
                if (_order.dueDate != null) ...[
                  pw.SizedBox(height: 4),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                       pw.Text('Due date',
                          style: pw.TextStyle(
                              fontSize: 11, color: PdfColors.grey600)),
                      pw.Text(
                          '${_order.dueDate!.day}/${_order.dueDate!.month}/${_order.dueDate!.year}',
                          style: const pw.TextStyle(fontSize: 11)),
                    ],
                  ),
                ],
                pw.SizedBox(height: 20),
                pw.Container(
                  padding: const pw.EdgeInsets.all(14),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('#FBEAF0'),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Row(
                        mainAxisAlignment:
                        pw.MainAxisAlignment.spaceBetween,
                        children: [
                           pw.Text('Price',
                              style: pw.TextStyle(
                                  fontSize: 11, color: PdfColors.grey600)),
                          pw.Text(
                              '₦${(_order.price ?? 0).toStringAsFixed(0)}',
                              style: const pw.TextStyle(fontSize: 12)),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                      pw.Row(
                        mainAxisAlignment:
                        pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                              isPaidFull ? 'Amount paid' : 'Deposit paid',
                              style: const pw.TextStyle(
                                  fontSize: 11, color: PdfColors.grey600)),
                          pw.Text(
                              '₦${_order.depositPaid.toStringAsFixed(0)}',
                              style: const pw.TextStyle(fontSize: 12)),
                        ],
                      ),
                      pw.Container(
                        margin: const pw.EdgeInsets.symmetric(vertical: 8),
                        height: 1,
                        color: PdfColors.pink100,
                      ),
                      pw.Row(
                        mainAxisAlignment:
                        pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            isPaidFull ? 'Status' : 'Balance due',
                            style: pw.TextStyle(
                                fontSize: 13,
                                fontWeight: pw.FontWeight.bold),
                          ),
                          pw.Text(
                            isPaidFull
                                ? 'Paid in full'
                                : '₦${balance.toStringAsFixed(0)}',
                            style: pw.TextStyle(
                              fontSize: 16,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColor.fromHex('#D4537E'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Center(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromHex('#FBEAF0'),
                      borderRadius: pw.BorderRadius.circular(20),
                    ),
                    child: pw.Text(
                      'COMPLETED',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#D4537E'),
                      ),
                    ),
                  ),
                ),
                pw.SizedBox(height: 24),
                pw.Center(
                  child: pw.Text('Thank you for your order',
                      style: const pw.TextStyle(
                          fontSize: 11, color: PdfColors.grey700)),
                ),
                pw.SizedBox(height: 4),
                pw.Center(
                  child: pw.Text('Generated with Tailory',
                      style: const pw.TextStyle(
                          fontSize: 9, color: PdfColors.grey400)),
                ),
              ],
            ),
          );
        },
      ),
    );

    final bytes = await doc.save();
    await Printing.sharePdf(
      bytes: bytes,
      filename:
      'receipt_${_order.clientName.replaceAll(' ', '_')}.pdf',
    );
  }

  Future<void> _addExpenseItem() async {
    final descController = TextEditingController();
    final amountController = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFFFDF8F2),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(28),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36, height: 3,
                  decoration: BoxDecoration(
                    color: _pinkSoft,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Add Expense',
                style: TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  fontStyle: FontStyle.italic,
                  color: Color(0xFF1A1015),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: descController,
                decoration: InputDecoration(
                  hintText: 'e.g. French Lace — 4.5 yards',
                  hintStyle: const TextStyle(
                    fontFamily: 'DMSans',
                    color: Color(0xFFB090A0),
                  ),
                  filled: true,
                  fillColor: _pinkBlush,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                    const BorderSide(color: _pinkSoft),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                    const BorderSide(color: _pink, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly
                ],
                decoration: InputDecoration(
                  hintText: 'Amount (₦)',
                  hintStyle: const TextStyle(
                    fontFamily: 'DMSans',
                    color: Color(0xFFB090A0),
                  ),
                  prefixText: '₦ ',
                  prefixStyle: const TextStyle(
                    fontFamily: 'DMSans',
                    color: _pink,
                    fontWeight: FontWeight.w600,
                  ),
                  filled: true,
                  fillColor: _pinkBlush,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                    const BorderSide(color: _pinkSoft),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                    const BorderSide(color: _pink, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () async {
                    if (descController.text.trim().isEmpty ||
                        amountController.text.trim().isEmpty) {
                      return;
                    }
                    final newItem = {
                      'description': descController.text.trim(),
                      'amount': double.tryParse(
                          amountController.text.trim()) ??
                          0,
                    };
                    final updatedItems = [
                      ..._order.expenseItems,
                      newItem
                    ];
                    await SupabaseService.instance.updateOrder(
                      orderId: _order.id,
                      expenseItems: updatedItems
                          .cast<Map<String, dynamic>>(),
                    );
                    setState(() {
                      _order = _order.copyWith(
                          expenseItems: updatedItems
                              .cast<Map<String, dynamic>>());
                    });
                    if (mounted) Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _pink,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                  child: const Text(
                    'Add Expense',
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addMarketItem() async {
    final itemController = TextEditingController();
    final qtyController = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFFFDF8F2),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(28),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36, height: 3,
                  decoration: BoxDecoration(
                    color: _pinkSoft,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Add Market Item',
                style: TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  fontStyle: FontStyle.italic,
                  color: Color(0xFF1A1015),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: itemController,
                decoration: InputDecoration(
                  hintText: 'e.g. French Lace',
                  hintStyle: const TextStyle(
                    fontFamily: 'DMSans',
                    color: Color(0xFFB090A0),
                  ),
                  filled: true,
                  fillColor: _pinkBlush,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                    const BorderSide(color: _pinkSoft),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                    const BorderSide(color: _pink, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: qtyController,
                decoration: InputDecoration(
                  hintText: 'Quantity (e.g. 4.5 yards)',
                  hintStyle: const TextStyle(
                    fontFamily: 'DMSans',
                    color: Color(0xFFB090A0),
                  ),
                  filled: true,
                  fillColor: _pinkBlush,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                    const BorderSide(color: _pinkSoft),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                    const BorderSide(color: _pink, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () async {
                    if (itemController.text.trim().isEmpty) return;
                    final newItem = {
                      'item': itemController.text.trim(),
                      'quantity': qtyController.text.trim(),
                      'bought': false,
                    };
                    final updatedList = [
                      ..._order.marketChecklist,
                      newItem
                    ];
                    await SupabaseService.instance.updateOrder(
                      orderId: _order.id,
                      marketChecklist: updatedList
                          .cast<Map<String, dynamic>>(),
                    );
                    setState(() {
                      _order = _order.copyWith(
                          marketChecklist: updatedList
                              .cast<Map<String, dynamic>>());
                    });
                    if (mounted) Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _pink,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                  child: const Text(
                    'Add Item',
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
    final daysLeft = _order.dueDate != null
        ? _order.dueDate!.difference(DateTime.now()).inDays
        : null;

    return Scaffold(
      backgroundColor: _cream,
      body: Column(
        children: [
          // Dark header
          Container(
            color: _black,
            padding: const EdgeInsets.only(
                top: 52, left: 20, right: 20, bottom: 16),
            child: Column(
              children: [
                // Top row
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2C1F28),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: const Color(0xFF4A2E40)),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Color(0xFFED93B1),
                          size: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Status pills
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            'pending',
                            'in_progress',
                            'done'
                          ].map((s) {
                            final isActive = _order.status == s;
                            return Padding(
                              padding:
                              const EdgeInsets.only(right: 6),
                              child: GestureDetector(
                                onTap: () => _updateStatus(s),
                                child: AnimatedContainer(
                                  duration: const Duration(
                                      milliseconds: 200),
                                  padding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? _statusColor(s)
                                        : Colors.transparent,
                                    borderRadius:
                                    BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isActive
                                          ? _statusColor(s)
                                          : const Color(0xFF4A2E40),
                                    ),
                                  ),
                                  child: Text(
                                    _statusLabel(s),
                                    style: TextStyle(
                                      fontFamily: 'DMSans',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: isActive
                                          ? Colors.white
                                          : const Color(0xFF9A7F8A),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    if (_order.status == 'done')
                      GestureDetector(
                        onTap: _generateReceipt,
                        child: Container(
                          width: 36,
                          height: 36,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2C1F28),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: const Color(0xFF4A2E40)),
                          ),
                          child: const Icon(
                            Icons.receipt_long_rounded,
                            color: Color(0xFFED93B1),
                            size: 16,
                          ),
                        ),
                      ),
                    GestureDetector(
                      onTap: _deleteOrder,
                      child: Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2C1F28),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: const Color(0xFF4A2E40)),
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

                // Order info
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            _order.outfitName,
                            style: const TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            _order.clientName,
                            style: const TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 13,
                              color: Color(0xFF9A7F8A),
                            ),
                          ),
                          if (_order.dueDate != null)
                            Text(
                              daysLeft != null && daysLeft >= 0
                                  ? '$daysLeft days left'
                                  : 'Overdue',
                              style: TextStyle(
                                fontFamily: 'DMSans',
                                fontSize: 11,
                                color: daysLeft != null &&
                                    daysLeft <= 3
                                    ? Colors.red.shade300
                                    : const Color(0xFF9A7F8A),
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (_order.price != null)
                      Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.end,
                        children: [
                          Text(
                            '₦${_order.price!.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontSize: 22,
                              color: Color(0xFFF4C0D1),
                            ),
                          ),
                          if (_order.depositPaid > 0)
                            Text(
                              'Balance: ₦${_order.balance.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontFamily: 'DMSans',
                                fontSize: 11,
                                color: Color(0xFF9A7F8A),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // AI Cost Estimator
                  Row(
                    children: [
                      const Text('✦',
                          style: TextStyle(
                              color: Color(0xFFD4537E),
                              fontSize: 14)),
                      const SizedBox(width: 6),
                      const Text(
                        'AI Cost Estimator',
                        style: TextStyle(
                          fontFamily: 'PlayfairDisplay',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1015),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: _isAnalysing ? null : _pickAndAnalyseDress,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: _pinkBlush,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _pinkSoft),
                      ),
                      child: _isAnalysing
                          ? Column(
                        children: [
                          const SizedBox(
                            width: 32,
                            height: 32,
                            child: CircularProgressIndicator(
                              color: _pink,
                              strokeWidth: 2.5,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Analysing dress photo...',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFD4537E),
                            ),
                          ),
                        ],
                      )
                          : _dressImage != null
                          ? Column(
                        children: [
                          ClipRRect(
                            borderRadius:
                            BorderRadius.circular(10),
                            child: Image.memory(
                              _dressImage!,
                              height: 140,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (_aiDescription != null)
                            Text(
                              _aiDescription!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'DMSans',
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                                color: Color(0xFF9A7F8A),
                              ),
                            ),
                          const SizedBox(height: 8),
                          const Text(
                            'Tap to analyse a different photo',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 11,
                              color: Color(0xFFD4537E),
                            ),
                          ),
                        ],
                      )
                          : Column(
                        children: [
                          Icon(
                            Icons
                                .add_photo_alternate_outlined,
                            color: _pink,
                            size: 36,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Tap to upload dress photo',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFD4537E),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'AI will analyse and estimate costs based on client measurements',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 12,
                              color: Color(0xFF9A7F8A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Expense Breakdown
                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.receipt_outlined,
                            color: Color(0xFF1A1015),
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'Expense Breakdown',
                            style: TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A1015),
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: _addExpenseItem,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: _pinkBlush,
                            borderRadius:
                            BorderRadius.circular(20),
                            border:
                            Border.all(color: _pinkSoft),
                          ),
                          child: const Text(
                            '+ Add',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFD4537E),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (_order.expenseItems.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _pinkSoft),
                      ),
                      child: const Text(
                        'No expenses yet — tap + Add or use AI estimator',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 12,
                          color: Color(0xFFB090A0),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _pinkSoft),
                      ),
                      child: Column(
                        children: [
                          // Table header
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color:
                              _pink.withOpacity(0.06),
                              borderRadius:
                              const BorderRadius.only(
                                topLeft: Radius.circular(14),
                                topRight: Radius.circular(14),
                              ),
                            ),
                            child: Row(
                              children: const [
                                SizedBox(
                                  width: 24,
                                  child: Text('#',
                                      style: TextStyle(
                                        fontFamily: 'DMSans',
                                        fontSize: 11,
                                        fontWeight:
                                        FontWeight.w600,
                                        color:
                                        Color(0xFF9A7F8A),
                                      )),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text('Description',
                                      style: TextStyle(
                                        fontFamily: 'DMSans',
                                        fontSize: 11,
                                        fontWeight:
                                        FontWeight.w600,
                                        color:
                                        Color(0xFF9A7F8A),
                                      )),
                                ),
                                Text('Amount (₦)',
                                    style: TextStyle(
                                      fontFamily: 'DMSans',
                                      fontSize: 11,
                                      fontWeight:
                                      FontWeight.w600,
                                      color:
                                      Color(0xFF9A7F8A),
                                    )),
                              ],
                            ),
                          ),
                          // Table rows
                          ..._order.expenseItems
                              .asMap()
                              .entries
                              .map((entry) {
                            final index = entry.key;
                            final item = entry.value;
                            return Container(
                              padding:
                              const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12),
                              decoration: BoxDecoration(
                                border: Border(
                                  top: BorderSide(
                                      color: _pinkSoft),
                                ),
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 24,
                                    child: Text(
                                      '${index + 1}',
                                      style: const TextStyle(
                                        fontFamily: 'DMSans',
                                        fontSize: 12,
                                        color:
                                        Color(0xFFD4537E),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item['description'] ?? '',
                                          style: const TextStyle(
                                            fontFamily: 'DMSans',
                                            fontSize: 13,
                                            color: Color(0xFF1A1015),
                                          ),
                                        ),
                                        if (item['source'] == 'estimated')
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                top: 3),
                                            child: Container(
                                              padding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2),
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                    0xFFEFD27B)
                                                    .withOpacity(0.2),
                                                borderRadius:
                                                BorderRadius.circular(6),
                                              ),
                                              child: const Text(
                                                'AI estimate',
                                                style: TextStyle(
                                                  fontFamily: 'DMSans',
                                                  fontSize: 9,
                                                  fontWeight:
                                                  FontWeight.w600,
                                                  color: Color(0xFFB8860B),
                                                ),
                                              ),
                                            ),
                                          )
                                        else if (item['source'] == 'reference')
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                top: 3),
                                            child: Container(
                                              padding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2),
                                              decoration: BoxDecoration(
                                                color: const Color(
                                                    0xFF7BC47F)
                                                    .withOpacity(0.15),
                                                borderRadius:
                                                BorderRadius.circular(6),
                                              ),
                                              child: const Text(
                                                'Market price',
                                                style: TextStyle(
                                                  fontFamily: 'DMSans',
                                                  fontSize: 9,
                                                  fontWeight:
                                                  FontWeight.w600,
                                                  color: Color(0xFF2E7D32),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '₦${(double.tryParse(item['amount'].toString()) ?? 0).toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontFamily:
                                      'PlayfairDisplay',
                                      fontSize: 13,
                                      color:
                                      Color(0xFFD4537E),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () async {
                                      final updated = [
                                        ..._order.expenseItems
                                      ]..removeAt(index);
                                      await SupabaseService
                                          .instance
                                          .updateOrder(
                                        orderId: _order.id,
                                        expenseItems: updated,
                                      );
                                      setState(() {
                                        _order =
                                            _order.copyWith(
                                                expenseItems:
                                                updated);
                                      });
                                    },
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color:
                                      Color(0xFFB090A0),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          // Total
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: _black,
                              borderRadius:
                              const BorderRadius.only(
                                bottomLeft:
                                Radius.circular(14),
                                bottomRight:
                                Radius.circular(14),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment:
                              MainAxisAlignment
                                  .spaceBetween,
                              children: [
                                const Text(
                                  'Estimated Total',
                                  style: TextStyle(
                                    fontFamily: 'DMSans',
                                    fontSize: 13,
                                    fontWeight:
                                    FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  '₦${_order.totalExpenses.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontFamily:
                                    'PlayfairDisplay',
                                    fontSize: 18,
                                    color:
                                    Color(0xFFF4C0D1),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Profit summary
                  if (_order.price != null &&
                      _order.expenseItems.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _pinkBlush,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _pinkSoft),
                      ),
                      child: Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Your Profit',
                                style: TextStyle(
                                  fontFamily: 'DMSans',
                                  fontSize: 12,
                                  color: Color(0xFF9A7F8A),
                                ),
                              ),
                              Text(
                                '₦${_order.profit.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontFamily: 'PlayfairDisplay',
                                  fontSize: 20,
                                  color: Color(0xFFD4537E),
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'Margin',
                                style: TextStyle(
                                  fontFamily: 'DMSans',
                                  fontSize: 12,
                                  color: Color(0xFF9A7F8A),
                                ),
                              ),
                              Text(
                                _order.price! > 0
                                    ? '${(_order.profit / _order.price! * 100).toStringAsFixed(1)}%'
                                    : '0%',
                                style: const TextStyle(
                                  fontFamily: 'PlayfairDisplay',
                                  fontSize: 20,
                                  color: Color(0xFFD4537E),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Market Checklist
                  Row(
                    mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Text('🛍️',
                              style:
                              TextStyle(fontSize: 16)),
                          const SizedBox(width: 6),
                          const Text(
                            'Market List',
                            style: TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A1015),
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: _addMarketItem,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: _pinkBlush,
                            borderRadius:
                            BorderRadius.circular(20),
                            border:
                            Border.all(color: _pinkSoft),
                          ),
                          child: const Text(
                            '+ Add',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFD4537E),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (_order.marketChecklist.isNotEmpty)
                    Text(
                      'Tap items to mark as bought ✓',
                      style: const TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 11,
                        color: Color(0xFF9A7F8A),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  const SizedBox(height: 12),

                  if (_order.marketChecklist.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _pinkSoft),
                      ),
                      child: const Text(
                        'No market items yet — tap + Add or use AI estimator',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 12,
                          color: Color(0xFFB090A0),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _pinkSoft),
                      ),
                      child: Column(
                        children: [
                          // Progress header
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: _pink,
                              borderRadius:
                              const BorderRadius.only(
                                topLeft: Radius.circular(14),
                                topRight: Radius.circular(14),
                              ),
                            ),
                            child: Text(
                              'Shopping list — ${_order.marketItemsBought}/${_order.marketChecklist.length} bought',
                              style: const TextStyle(
                                fontFamily: 'DMSans',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          // Items
                          ..._order.marketChecklist
                              .asMap()
                              .entries
                              .map((entry) {
                            final index = entry.key;
                            final item = entry.value;
                            final bought =
                                item['bought'] == true;
                            return GestureDetector(
                              onTap: () async {
                                final updated = [
                                  ..._order.marketChecklist
                                ];
                                updated[index] = {
                                  ...item,
                                  'bought': !bought,
                                };
                                await SupabaseService.instance
                                    .updateOrder(
                                  orderId: _order.id,
                                  marketChecklist: updated,
                                );
                                setState(() {
                                  _order = _order.copyWith(
                                      marketChecklist:
                                      updated);
                                });
                              },
                              child: Container(
                                padding:
                                const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12),
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                        color: _pinkSoft),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 22,
                                      height: 22,
                                      decoration:
                                      BoxDecoration(
                                        color: bought
                                            ? _pink
                                            : Colors.transparent,
                                        borderRadius:
                                        BorderRadius
                                            .circular(6),
                                        border: Border.all(
                                          color: bought
                                              ? _pink
                                              : _pinkSoft,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: bought
                                          ? const Icon(
                                        Icons
                                            .check_rounded,
                                        color:
                                        Colors.white,
                                        size: 14,
                                      )
                                          : null,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        item['item'] ?? '',
                                        style: TextStyle(
                                          fontFamily: 'DMSans',
                                          fontSize: 13,
                                          color: bought
                                              ? const Color(
                                              0xFFB090A0)
                                              : const Color(
                                              0xFF1A1015),
                                          decoration: bought
                                              ? TextDecoration
                                              .lineThrough
                                              : null,
                                        ),
                                      ),
                                    ),
                                    if (item['quantity'] !=
                                        null &&
                                        item['quantity']
                                            .toString()
                                            .isNotEmpty)
                                      Text(
                                        item['quantity'],
                                        style: const TextStyle(
                                          fontFamily: 'DMSans',
                                          fontSize: 12,
                                          color:
                                          Color(0xFF9A7F8A),
                                        ),
                                      ),
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: () async {
                                        final updated = [
                                          ..._order
                                              .marketChecklist
                                        ]..removeAt(index);
                                        await SupabaseService
                                            .instance
                                            .updateOrder(
                                          orderId: _order.id,
                                          marketChecklist:
                                          updated,
                                        );
                                        setState(() {
                                          _order =
                                              _order.copyWith(
                                                  marketChecklist:
                                                  updated);
                                        });
                                      },
                                      child: const Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color:
                                        Color(0xFFB090A0),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),

                  const SizedBox(height: 24),

                  // Client comms
                  const Text(
                    'Client Communication',
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1015),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _CommTemplate(
                    title: 'Order Started',
                    message:
                    'Hi ${_order.clientName}! 🎀 We have started working on your ${_order.outfitName}. We will keep you updated. Thank you!',
                  ),
                  const SizedBox(height: 8),
                  _CommTemplate(
                    title: 'Ready for Pickup',
                    message:
                    'Hi ${_order.clientName}! 🎀 Your ${_order.outfitName} is ready for pickup.${_order.balance > 0 ? ' Please bring your balance of ₦${_order.balance.toStringAsFixed(0)}.' : ''} Thank you!',
                  ),
                  const SizedBox(height: 8),
                  _CommTemplate(
                    title: 'Balance Reminder',
                    message:
                    'Hi ${_order.clientName}, just a friendly reminder that your balance of ₦${_order.balance.toStringAsFixed(0)} for your ${_order.outfitName} is outstanding. Please let us know when you can make payment. Thank you 🙏',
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
}

class _CommTemplate extends StatelessWidget {
  final String title;
  final String message;

  static const _pink = Color(0xFFD4537E);
  static const _pinkBlush = Color(0xFFFBEAF0);
  static const _pinkSoft = Color(0xFFF4C0D1);

  const _CommTemplate({
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _pinkSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _pink,
                ),
              ),
              GestureDetector(
                onTap: () async {
                  final encoded = Uri.encodeComponent(message);
                  final whatsappUrl =
                      'https://wa.me/?text=$encoded';
                  if (await canLaunchUrl(Uri.parse(whatsappUrl))) {
                    await launchUrl(
                      Uri.parse(whatsappUrl),
                      mode: LaunchMode.externalApplication,
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF25D366)
                        .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF25D366)
                          .withOpacity(0.3),
                    ),
                  ),
                  child: const Text(
                    'Send via WhatsApp',
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF25D366),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(
              fontFamily: 'DMSans',
              fontSize: 12,
              color: Color(0xFF5A3040),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}