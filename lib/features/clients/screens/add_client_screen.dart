import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../more/screens/measurement_templates_screen.dart';
import '../models/client_model.dart';
import '../../../shared/services/supabase_service.dart';
import 'template_picker_screen.dart';
import 'add_measurements_screen.dart';

class AddClientScreen extends StatefulWidget {
  const AddClientScreen({super.key});

  @override
  State<AddClientScreen> createState() => _AddClientScreenState();
}

class _AddClientScreenState extends State<AddClientScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();

  List<String> _configuredGenders = [];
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

  Future<void> _loadConfig() async {
    final genders = await SupabaseService.instance.getConfiguredGenders();
    setState(() {
      _configuredGenders = genders;
      _loadingConfig = false;
    });
  }

  Future<void> _continue() async {
    if (!_formKey.currentState!.validate()) return;

    if (_configuredGenders.isEmpty) {
      await showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isDismissible: true,
        builder: (_) => Container(
          decoration: const BoxDecoration(
            color: Color(0xFFFDF8F2),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(28),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 3,
                decoration: BoxDecoration(
                  color: _pinkSoft,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: _pink.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.diversity_3_outlined,
                  color: _pink,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'One quick thing',
                style: TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  fontStyle: FontStyle.italic,
                  color: Color(0xFF1A1015),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Before adding your first client, tell us who you make clothes for — Female, Male, or Children. This helps us show you the right measurement templates.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 13,
                  color: Color(0xFF9A7F8A),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                        const MeasurementTemplatesScreen(),
                      ),
                    );
                    // Reload genders after returning
                    final genders = await SupabaseService
                        .instance
                        .getConfiguredGenders();
                    setState(() => _configuredGenders = genders);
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
                    'Set Up Now — takes 10 seconds',
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Text(
                    'Not now',
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 13,
                      color: Color(0xFF9A7F8A),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => TemplatePickerScreen(
          configuredGenders: _configuredGenders,
        ),
      ),
    );

    if (result == null || !mounted) return;

    final template = result['template'] as Map<String, dynamic>;
    final gender = result['gender'] as String;
    final fields = List<String>.from(template['fields'] ?? []);

    final partialClient = ClientModel(
      id: '',
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      gender: gender,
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
          templateId: template['id'],
          templateName: template['name'],
          templateFields: fields,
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
          child: CircularProgressIndicator(color: Color(0xFFD4537E)))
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
                      width: 38,
                      height: 38,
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
                          validator: (v) => v == null || v.isEmpty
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
                              'Continue to Outfit Type',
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
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
          borderSide: const BorderSide(color: Color(0xFFE85454), width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE85454), width: 1.5),
        ),
      ),
    );
  }
}