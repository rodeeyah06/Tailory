import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../shared/services/supabase_service.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _areaController = TextEditingController();

  String? _selectedState;
  bool _isLoading = false;
  String? _errorMessage;
  Uint8List? _logoBytes;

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
  void dispose() {
    _areaController.dispose();
    super.dispose();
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
      setState(() => _logoBytes = bytes);
    }
  }

  Future<void> _complete() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedState == null) {
      setState(() => _errorMessage = 'Please select your state.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await SupabaseService.instance.updateUserLocation(
        state: _selectedState!,
        area: _areaController.text.trim(),
      );

      if (mounted) context.go('/home');
    } catch (e) {
      setState(() =>
      _errorMessage = 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final businessName =
        SupabaseService.instance.businessName ?? 'My Business';

    return Scaffold(
      backgroundColor: _black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                children: [
                  const Text(
                    'tailory',
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      fontStyle: FontStyle.italic,
                      color: Color(0xFFD4537E),
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Almost done — let\'s set you up',
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 13,
                      color: Color(0xFF9A7F8A),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: _cream,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(32),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RichText(
                          text: const TextSpan(
                            style: TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: _black,
                              height: 1.2,
                            ),
                            children: [
                              TextSpan(text: 'Hi '),
                              TextSpan(
                                text: 'there! 👋',
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  color: _pink,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 8),

                        const Text(
                          'Add your logo and location to personalise your account.',
                          style: TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 13,
                            color: Color(0xFF9A7F8A),
                            height: 1.5,
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Business logo upload
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _pinkBlush,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _pinkSoft),
                          ),
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: _pickLogo,
                                child: Stack(
                                  children: [
                                    Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(
                                        color: _pink,
                                        borderRadius:
                                        BorderRadius.circular(14),
                                      ),
                                      child: _logoBytes != null
                                          ? ClipRRect(
                                        borderRadius:
                                        BorderRadius
                                            .circular(14),
                                        child: Image.memory(
                                          _logoBytes!,
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                          : Center(
                                        child: Text(
                                          businessName
                                              .isNotEmpty
                                              ? businessName[0]
                                              .toUpperCase()
                                              : '?',
                                          style: const TextStyle(
                                            fontFamily:
                                            'PlayfairDisplay',
                                            fontSize: 22,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: -2,
                                      right: -2,
                                      child: Container(
                                        padding:
                                        const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: _pink,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: _pinkBlush,
                                              width: 2),
                                        ),
                                        child: const Icon(
                                          Icons.camera_alt_rounded,
                                          color: Colors.white,
                                          size: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      businessName,
                                      style: const TextStyle(
                                        fontFamily: 'PlayfairDisplay',
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: _black,
                                      ),
                                    ),
                                    Text(
                                      _logoBytes != null
                                          ? 'Tap to change logo'
                                          : 'Tap to add a logo (optional)',
                                      style: const TextStyle(
                                        fontFamily: 'DMSans',
                                        fontSize: 12,
                                        color: Color(0xFF9A7F8A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 28),

                        _buildLabel('State'),
                        const SizedBox(height: 8),
                        Container(
                          decoration: BoxDecoration(
                            color: _pinkBlush,
                            borderRadius: BorderRadius.circular(12),
                            border:
                            Border.all(color: _pinkSoft, width: 1),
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
                                padding: EdgeInsets.only(right: 16),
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
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 18),
                                    child: Text(
                                      state,
                                      style: const TextStyle(
                                        fontFamily: 'DMSans',
                                        color: _black,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _selectedState = value;
                                  _errorMessage = null;
                                });
                              },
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
                          decoration: InputDecoration(
                            hintText: 'e.g. Yaba, Wuse, GRA',
                            hintStyle: const TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 14,
                              color: Color(0xFF9A7F8A),
                            ),
                            filled: true,
                            fillColor: _pinkBlush,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 16),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: _pinkSoft, width: 1),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                  color: _pink, width: 1.5),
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
                        ),

                        if (_errorMessage != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEEEE),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE85454)
                                    .withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                fontFamily: 'DMSans',
                                color: Color(0xFFE85454),
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 32),

                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _complete,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _pink,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(100),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                                : const Text(
                              'Let\'s Go',
                              style: TextStyle(
                                fontFamily: 'DMSans',
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),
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
}