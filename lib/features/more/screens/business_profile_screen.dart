import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../shared/services/supabase_service.dart';

class BusinessProfileScreen extends StatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  State<BusinessProfileScreen> createState() =>
      _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends State<BusinessProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _areaController = TextEditingController();

  String? _selectedState;
  String? _existingLogoUrl;
  Uint8List? _newLogoBytes;
  bool _loading = true;
  bool _saving = false;

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkBlush = Color(0xFFFBEAF0);
  static const _pinkSoft = Color(0xFFF4C0D1);

  final List<String> _nigerianStates = [
    'Abia', 'Adamawa', 'Akwa Ibom', 'Anambra', 'Bauchi',
    'Bayelsa', 'Benue', 'Borno', 'Cross River', 'Delta',
    'Ebonyi', 'Edo', 'Ekiti', 'Enugu', 'FCT - Abuja',
    'Gombe', 'Imo', 'Jigawa', 'Kaduna', 'Kano',
    'Katsina', 'Kebbi', 'Kogi', 'Kwara', 'Lagos',
    'Nasarawa', 'Niger', 'Ogun', 'Ondo', 'Osun',
    'Oyo', 'Plateau', 'Rivers', 'Sokoto', 'Taraba',
    'Yobe', 'Zamfara',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await SupabaseService.instance.getUserProfile();
    setState(() {
      _nameController.text = profile?['business_name'] ?? '';
      _areaController.text = profile?['area'] ?? '';
      _selectedState = (profile?['state'] as String?)?.isNotEmpty == true
          ? profile!['state']
          : null;
      _existingLogoUrl = profile?['business_logo_url'];
      _loading = false;
    });
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() => _newLogoBytes = bytes);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedState == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select your state'),
          backgroundColor: _pink,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      String? logoUrl;
      if (_newLogoBytes != null) {
        logoUrl =
        await SupabaseService.instance.uploadBusinessLogo(_newLogoBytes!);
      }

      await SupabaseService.instance.updateBusinessProfile(
        businessName: _nameController.text.trim(),
        state: _selectedState!,
        area: _areaController.text.trim(),
        logoUrl: logoUrl,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Business profile saved'),
            backgroundColor: _pink,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      print('DEBUG: Error saving business profile: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Something went wrong. Try again.'),
            backgroundColor: Color(0xFFE85454),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _black,
      body: SafeArea(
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
                    'Business Profile',
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontSize: 18,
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
                child: _loading
                    ? const Center(
                    child: CircularProgressIndicator(color: _pink))
                    : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: GestureDetector(
                            onTap: _pickLogo,
                            child: Stack(
                              children: [
                                Container(
                                  width: 88,
                                  height: 88,
                                  decoration: BoxDecoration(
                                    color: _pink,
                                    borderRadius:
                                    BorderRadius.circular(20),
                                  ),
                                  child: _newLogoBytes != null
                                      ? ClipRRect(
                                    borderRadius:
                                    BorderRadius.circular(
                                        20),
                                    child: Image.memory(
                                      _newLogoBytes!,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                      : (_existingLogoUrl != null
                                      ? ClipRRect(
                                    borderRadius:
                                    BorderRadius
                                        .circular(20),
                                    child: Image.network(
                                      _existingLogoUrl!,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                      : Center(
                                    child: Text(
                                      _nameController
                                          .text.isNotEmpty
                                          ? _nameController
                                          .text[0]
                                          .toUpperCase()
                                          : '?',
                                      style:
                                      const TextStyle(
                                        fontFamily:
                                        'PlayfairDisplay',
                                        fontSize: 32,
                                        color: Colors.white,
                                      ),
                                    ),
                                  )),
                                ),
                                Positioned(
                                  bottom: -2,
                                  right: -2,
                                  child: Container(
                                    padding:
                                    const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: _pink,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: _cream, width: 2),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: Text(
                            'Tap to change logo',
                            style: const TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 12,
                              color: Color(0xFF9A7F8A),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        _buildLabel('Business Name'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _nameController,
                          style: const TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 14,
                            color: _black,
                          ),
                          validator: (v) => v == null || v.isEmpty
                              ? 'Enter your business name'
                              : null,
                          decoration: _inputDecoration(
                              'e.g. Elegance Couture'),
                        ),
                        const SizedBox(height: 20),
                        _buildLabel('State'),
                        const SizedBox(height: 8),
                        Container(
                          decoration: BoxDecoration(
                            color: _pinkBlush,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: _pinkSoft, width: 1),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedState,
                              isExpanded: true,
                              hint: const Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 18),
                                child: Text(
                                  'Select your state',
                                  style: TextStyle(
                                    fontFamily: 'DMSans',
                                    color: Color(0xFF9A7F8A),
                                  ),
                                ),
                              ),
                              icon: const Padding(
                                padding:
                                EdgeInsets.only(right: 16),
                                child: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: Color(0xFF9A7F8A),
                                ),
                              ),
                              dropdownColor: _cream,
                              borderRadius: BorderRadius.circular(12),
                              items: _nigerianStates.map((state) {
                                return DropdownMenuItem(
                                  value: state,
                                  child: Padding(
                                    padding:
                                    const EdgeInsets.symmetric(
                                        horizontal: 18),
                                    child: Text(
                                      state,
                                      style: const TextStyle(
                                          fontFamily: 'DMSans',
                                          color: _black),
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) =>
                                  setState(() => _selectedState = value),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildLabel('Area / City'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _areaController,
                          style: const TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 14,
                            color: _black,
                          ),
                          validator: (v) => v == null || v.isEmpty
                              ? 'Enter your area or city'
                              : null,
                          decoration:
                          _inputDecoration('e.g. Yaba, Wuse, GRA'),
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _saving ? null : _save,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _pink,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(100),
                              ),
                            ),
                            child: _saving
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
                              'Save Changes',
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
        color: _black,
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontFamily: 'DMSans',
        fontSize: 14,
        color: Color(0xFF9A7F8A),
      ),
      filled: true,
      fillColor: _pinkBlush,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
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
    );
  }
}