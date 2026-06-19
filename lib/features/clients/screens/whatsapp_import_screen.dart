import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/client_model.dart';
import '../../../shared/services/supabase_service.dart';
import '../../../main.dart';

class WhatsAppImportScreen extends StatefulWidget {
  const WhatsAppImportScreen({super.key});

  @override
  State<WhatsAppImportScreen> createState() =>
      _WhatsAppImportScreenState();
}

class _WhatsAppImportScreenState
    extends State<WhatsAppImportScreen> {
  final _textController = TextEditingController();
  Uint8List? _imageBytes;
  String? _imageName;
  bool _isAnalysing = false;
  Map<String, dynamic>? _parsedData;
  String? _errorMessage;

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkBlush = Color(0xFFFBEAF0);
  static const _pinkSoft = Color(0xFFF4C0D1);
  static const _geminiKey = 'AIzaSyA1eYkzMrOJsQwL-FE0hs8qTdlBQA3hlfU';

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _imageBytes = bytes;
        _imageName = picked.name;
        _parsedData = null;
        _errorMessage = null;
      });
    }
  }

  Future<void> _analyse() async {
    if (_imageBytes == null && _textController.text.trim().isEmpty) {
      setState(() =>
      _errorMessage = 'Please paste a message or upload an image first');
      return;
    }

    setState(() {
      _isAnalysing = true;
      _errorMessage = null;
      _parsedData = null;
    });

    try {
      final prompt = '''
You are a Nigerian fashion tailor assistant. Extract client information and measurements from the provided text or image.

Return ONLY a valid JSON object with these exact fields (use null for missing values):
{
  "name": "client full name",
  "phone": "phone number with no spaces",
  "gender": "female" or "male" or "children",
  "measurements": {
    "bust": number or null,
    "waist": number or null,
    "hips": number or null,
    "shoulder": number or null,
    "neck": number or null,
    "head": number or null,
    "upper_bust": number or null,
    "under_bust": number or null,
    "sleeve_long": number or null,
    "sleeve_short": number or null,
    "fl_dress": number or null,
    "fl_skirt": number or null,
    "fl_pants": number or null,
    "round_thigh": number or null,
    "wrist": number or null,
    "arm_hole": number or null,
    "chest": number or null,
    "stomach": number or null,
    "trouser_length": number or null,
    "trouser_waist": number or null,
    "top_length": number or null
  },
  "notes": "any other relevant notes"
}

Only include measurements that are explicitly mentioned. All measurements should be in inches. Return ONLY the JSON, no other text.
''';

      List<Map<String, dynamic>> parts = [];

      if (_imageBytes != null) {
        final base64Image = base64Encode(_imageBytes!);
        parts = [
          {
            'inline_data': {
              'mime_type': 'image/jpeg',
              'data': base64Image,
            }
          },
          {'text': prompt}
        ];
      } else {
        parts = [
          {'text': '${_textController.text.trim()}\n\n$prompt'}
        ];
      }

      final response = await http.post(
        Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$_geminiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {'parts': parts}
          ],
          'generationConfig': {
            'temperature': 0.1,
            'maxOutputTokens': 1000,
          }
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['candidates'][0]['content']['parts'][0]['text']
        as String;

        // Clean response
        final cleaned = text
            .replaceAll('```json', '')
            .replaceAll('```', '')
            .trim();

        final parsed = jsonDecode(cleaned) as Map<String, dynamic>;
        setState(() => _parsedData = parsed);
      } else {
        setState(() =>
        _errorMessage = 'AI analysis failed. Try again.');
      }
    } catch (e) {
      print('DEBUG AI error: $e');
      setState(
              () => _errorMessage = 'Something went wrong. Try again.');
    } finally {
      if (mounted) setState(() => _isAnalysing = false);
    }
  }

  Future<void> _saveClient() async {
    if (_parsedData == null) return;

    setState(() => _isAnalysing = true);

    try {
      final uid = Supabase.instance.client.auth.currentSession
          ?.user.id ??
          Supabase.instance.client.auth.currentUser?.id ??
          SupabaseService.instance.currentUser?.id;

      if (uid == null) {
        setState(
                () => _errorMessage = 'Not logged in. Please log in again.');
        return;
      }

      final measurements =
      Map<String, dynamic>.from(_parsedData!['measurements'] ?? {})
        ..removeWhere((k, v) => v == null);

      final result = await Supabase.instance.client
          .from('clients')
          .insert({
        'user_id': uid,
        'name': _parsedData!['name'] ?? 'Unknown Client',
        'phone': _parsedData!['phone'] ?? '',
        'gender': _parsedData!['gender'] ?? 'female',
        'notes': _parsedData!['notes'],
        'measurements': measurements,
      })
          .select()
          .single();

      print('DEBUG: AI client saved = $result');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Client saved successfully!'),
            backgroundColor: Color(0xFFD4537E),
          ),
        );
        Navigator.pop(
            context, ClientModel.fromMap(result, result['id']));
      }
    } catch (e) {
      print('DEBUG save error: $e');
      setState(() => _errorMessage = 'Failed to save. Try again.');
    } finally {
      if (mounted) setState(() => _isAnalysing = false);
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
                        'AI Import',
                        style: TextStyle(
                          fontFamily: 'PlayfairDisplay',
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          fontStyle: FontStyle.italic,
                          color: Colors.white,
                        ),
                      ),
                      const Text(
                        'Paste message or upload photo',
                        style: TextStyle(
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
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      // Image upload
                      GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          width: double.infinity,
                          height: _imageBytes != null
                              ? null
                              : 120,
                          decoration: BoxDecoration(
                            color: _pinkBlush,
                            borderRadius:
                            BorderRadius.circular(14),
                            border: Border.all(
                              color: _imageBytes != null
                                  ? _pink
                                  : _pinkSoft,
                              width: _imageBytes != null
                                  ? 2
                                  : 1,
                            ),
                          ),
                          child: _imageBytes != null
                              ? ClipRRect(
                            borderRadius:
                            BorderRadius.circular(
                                13),
                            child: Image.memory(
                              _imageBytes!,
                              fit: BoxFit.cover,
                            ),
                          )
                              : Column(
                            mainAxisAlignment:
                            MainAxisAlignment
                                .center,
                            children: [
                              Icon(
                                Icons
                                    .add_photo_alternate_outlined,
                                color: _pink,
                                size: 32,
                              ),
                              const SizedBox(
                                  height: 8),
                              const Text(
                                'Upload measurement photo',
                                style: TextStyle(
                                  fontFamily:
                                  'DMSans',
                                  fontSize: 13,
                                  fontWeight:
                                  FontWeight.w600,
                                  color: Color(
                                      0xFFD4537E),
                                ),
                              ),
                              const SizedBox(
                                  height: 4),
                              const Text(
                                'WhatsApp screenshot or handwritten book',
                                style: TextStyle(
                                  fontFamily:
                                  'DMSans',
                                  fontSize: 11,
                                  color: Color(
                                      0xFF9A7F8A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      if (_imageBytes != null)
                        Padding(
                          padding:
                          const EdgeInsets.only(top: 8),
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _imageBytes = null;
                              _imageName = null;
                              _parsedData = null;
                            }),
                            child: const Text(
                              'Remove image',
                              style: TextStyle(
                                fontFamily: 'DMSans',
                                fontSize: 12,
                                color: Color(0xFF9A7F8A),
                                decoration:
                                TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),

                      const SizedBox(height: 16),

                      // OR divider
                      Row(
                        children: [
                          const Expanded(
                              child: Divider(
                                  color: Color(0xFFF4C0D1))),
                          const Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: 12),
                            child: Text(
                              'OR paste message',
                              style: TextStyle(
                                fontFamily: 'DMSans',
                                fontSize: 11,
                                color: Color(0xFF9A7F8A),
                              ),
                            ),
                          ),
                          const Expanded(
                              child: Divider(
                                  color: Color(0xFFF4C0D1))),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Text input
                      TextField(
                        controller: _textController,
                        maxLines: 6,
                        style: const TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 13,
                          color: Color(0xFF1A1015),
                        ),
                        decoration: InputDecoration(
                          hintText:
                          'Paste WhatsApp message here...\ne.g. "Amaka Johnson, 08012345678\nBust: 38, Waist: 30, Hips: 40\nShoulder: 15, Length: 58"',
                          hintStyle: const TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 12,
                            color: Color(0xFFB090A0),
                            height: 1.6,
                          ),
                          filled: true,
                          fillColor: _pinkBlush,
                          contentPadding:
                          const EdgeInsets.all(16),
                          border: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(14),
                            borderSide: const BorderSide(
                                color: _pinkSoft, width: 1),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(14),
                            borderSide: const BorderSide(
                                color: _pink, width: 1.5),
                          ),
                        ),
                      ),

                      if (_errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEEEE),
                            borderRadius:
                            BorderRadius.circular(10),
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

                      const SizedBox(height: 20),

                      // Analyse button
                      if (_parsedData == null)
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isAnalysing
                                ? null
                                : _analyse,
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                              const Color(0xFF25D366),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(
                                    100),
                              ),
                            ),
                            child: _isAnalysing
                                ? const SizedBox(
                              width: 22, height: 22,
                              child:
                              CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                                : const Row(
                              mainAxisAlignment:
                              MainAxisAlignment
                                  .center,
                              children: [
                                Text('✦ ',
                                    style: TextStyle(
                                        fontSize: 16)),
                                Text(
                                  'Analyse with AI',
                                  style: TextStyle(
                                    fontFamily:
                                    'DMSans',
                                    fontSize: 16,
                                    fontWeight:
                                    FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // Parsed result
                      if (_parsedData != null) ...[
                        const SizedBox(height: 20),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                            BorderRadius.circular(14),
                            border:
                            Border.all(color: _pinkSoft),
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
                                  const Text(
                                    '✦ AI Result',
                                    style: TextStyle(
                                      fontFamily:
                                      'PlayfairDisplay',
                                      fontSize: 16,
                                      fontWeight:
                                      FontWeight.w700,
                                      color:
                                      Color(0xFFD4537E),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => setState(
                                            () =>
                                        _parsedData =
                                        null),
                                    child: const Text(
                                      'Try again',
                                      style: TextStyle(
                                        fontFamily: 'DMSans',
                                        fontSize: 12,
                                        color: Color(
                                            0xFF9A7F8A),
                                        decoration:
                                        TextDecoration
                                            .underline,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _resultRow('Name',
                                  _parsedData!['name']),
                              _resultRow('Phone',
                                  _parsedData!['phone']),
                              _resultRow('Gender',
                                  _parsedData!['gender']),
                              if (_parsedData!['notes'] !=
                                  null)
                                _resultRow('Notes',
                                    _parsedData!['notes']),
                              const SizedBox(height: 8),
                              const Text(
                                'Measurements',
                                style: TextStyle(
                                  fontFamily: 'DMSans',
                                  fontSize: 12,
                                  fontWeight:
                                  FontWeight.w600,
                                  color: Color(0xFF9A7F8A),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: (_parsedData![
                                'measurements']
                                as Map<String,
                                    dynamic>)
                                    .entries
                                    .where((e) =>
                                e.value != null)
                                    .map((e) => Container(
                                  padding:
                                  const EdgeInsets
                                      .symmetric(
                                      horizontal:
                                      10,
                                      vertical:
                                      5),
                                  decoration:
                                  BoxDecoration(
                                    color: _pinkBlush,
                                    borderRadius:
                                    BorderRadius
                                        .circular(
                                        20),
                                    border: Border.all(
                                        color:
                                        _pinkSoft),
                                  ),
                                  child: Text(
                                    '${e.key}: ${e.value}"',
                                    style:
                                    const TextStyle(
                                      fontFamily:
                                      'DMSans',
                                      fontSize: 11,
                                      color: Color(
                                          0xFF1A1015),
                                    ),
                                  ),
                                ))
                                    .toList(),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isAnalysing
                                ? null
                                : _saveClient,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _pink,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(
                                    100),
                              ),
                            ),
                            child: _isAnalysing
                                ? const SizedBox(
                              width: 22, height: 22,
                              child:
                              CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                                : const Text(
                              'Save Client',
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
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _resultRow(String label, dynamic value) {
    if (value == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'DMSans',
                fontSize: 12,
                color: Color(0xFF9A7F8A),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.toString(),
              style: const TextStyle(
                fontFamily: 'DMSans',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1015),
              ),
            ),
          ),
        ],
      ),
    );
  }
}