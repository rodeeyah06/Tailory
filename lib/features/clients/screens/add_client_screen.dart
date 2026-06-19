import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/client_model.dart';
import '../../../main.dart';
import 'add_measurements_screen.dart';

class AddClientScreen extends StatefulWidget {
  const AddClientScreen({super.key});

  @override
  State<AddClientScreen> createState() =>
      _AddClientScreenState();
}

class _AddClientScreenState extends State<AddClientScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();

  String? _gender;
  bool _loadingConfig = true;

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkBlush = Color(0xFFFBEAF0);
  static const _pinkSoft = Color(0xFFF4C0D1);

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  void _loadConfig() {
    print('DEBUG: appConfiguredGenders = $appConfiguredGenders');
    final mainGenders = appConfiguredGenders
        .where((g) => g != 'children')
        .toList();

    setState(() {
      _loadingConfig = false;
      if (mainGenders.length == 1) {
        _gender = mainGenders.first;
      }
    });
  }

  void _showGenderPicker() {
    final options = <String>[];
    if (appConfiguredGenders.contains('female'))
      options.add('female');
    if (appConfiguredGenders.contains('male'))
      options.add('male');
    if (appConfiguredGenders.contains('children'))
      options.add('children');
    if (options.isEmpty) {
      options.addAll(['female', 'male', 'children']);
    }

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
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
          children: [
            Container(
              width: 36, height: 3,
              decoration: BoxDecoration(
                color: const Color(0xFFF4C0D1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Who is this client?',
              style: TextStyle(
                fontFamily: 'PlayfairDisplay',
                fontSize: 22,
                fontWeight: FontWeight.w700,
                fontStyle: FontStyle.italic,
                color: Color(0xFF1A1015),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Select the client type',
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 13,
                color: Color(0xFF9A7F8A),
              ),
            ),
            const SizedBox(height: 28),
            Row(
              children: options.asMap().entries.map((entry) {
                final index = entry.key;
                final gender = entry.value;
                return Expanded(
                  child: Row(
                    children: [
                      if (index > 0) const SizedBox(width: 10),
                      Expanded(
                        child: _GenderOption(
                          label: gender == 'female'
                              ? 'Female'
                              : gender == 'male'
                              ? 'Male'
                              : 'Children',
                          emoji: gender == 'female'
                              ? '👗'
                              : gender == 'male'
                              ? '👔'
                              : '🧒',
                          color: gender == 'female'
                              ? _pink
                              : gender == 'male'
                              ? const Color(0xFF3C4589)
                              : const Color(0xFF085041),
                          onTap: () {
                            setState(() => _gender = gender);
                            Navigator.pop(context);
                          },
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ).then((_) {
      if (_gender == null && mounted) {
        Navigator.pop(context);
      }
    });
  }

  Future<void> _continue() async {
    if (!_formKey.currentState!.validate()) return;

    final mainGenders = appConfiguredGenders
        .where((g) => g != 'children')
        .toList();

    if (_gender == null && mainGenders.length > 1) {
      _showGenderPicker();
      return;
    }

    if (_gender == null && mainGenders.isEmpty) {
      _showGenderPicker();
      return;
    }

    if (_gender == null) return;

    final partialClient = ClientModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      gender: _gender!,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      createdAt: DateTime.now(),
    );

    final completedClient = await Navigator.push<ClientModel>(
      context,
      MaterialPageRoute(
        builder: (_) => AddMeasurementsScreen(
          client: partialClient,
        ),
      ),
    );

    if (completedClient != null && mounted) {
      Navigator.pop(context, completedClient);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _black,
      body: _loadingConfig
          ? const Center(
          child: CircularProgressIndicator(
              color: Color(0xFFD4537E)))
          : SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 38, height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E1F28),
                        borderRadius: BorderRadius.circular(11),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'New Client',
                        style: TextStyle(
                          fontFamily: 'PlayfairDisplay',
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          fontStyle: FontStyle.italic,
                          color: Colors.white,
                        ),
                      ),
                      if (_gender != null)
                        Text(
                          '${_gender![0].toUpperCase()}${_gender!.substring(1)}',
                          style: const TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 11,
                            color: Color(0xFFD4537E),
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
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('Full Name'),
                        const SizedBox(height: 8),
                        _buildField(
                          controller: _nameController,
                          hint: 'e.g. Adunola Fashola',
                          validator: (v) =>
                          v == null || v.isEmpty
                              ? 'Enter client name'
                              : null,
                        ),

                        const SizedBox(height: 16),

                        _buildLabel('Phone Number'),
                        const SizedBox(height: 8),
                        _buildField(
                          controller: _phoneController,
                          hint: 'e.g. 08012345678',
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          validator: (v) {
                            if (v == null || v.isEmpty)
                              return 'Enter phone number';
                            if (v.length < 10)
                              return 'Enter a valid number';
                            return null;
                          },
                        ),

                        const SizedBox(height: 16),

                        _buildLabel('Notes (optional)'),
                        const SizedBox(height: 8),
                        _buildField(
                          controller: _notesController,
                          hint: 'e.g. Prefers loose fits',
                          maxLines: 3,
                        ),

                        const SizedBox(height: 32),

                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _continue,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _pink,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(100),
                              ),
                            ),
                            child: const Text(
                              'Continue to Measurements',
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
          borderSide: const BorderSide(color: _pinkSoft, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _pink, width: 1.5),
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

class _GenderOption extends StatelessWidget {
  final String label;
  final String emoji;
  final Color color;
  final VoidCallback onTap;

  const _GenderOption({
    required this.label,
    required this.emoji,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 28)),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}