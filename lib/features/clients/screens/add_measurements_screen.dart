import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../shared/services/supabase_service.dart';
import '../models/client_model.dart';
import '../../../main.dart';

class AddMeasurementsScreen extends StatefulWidget {
  final ClientModel client;
  final String templateId;
  final String templateName;
  final List<String> templateFields;

  const AddMeasurementsScreen({
    super.key,
    required this.client,
    required this.templateId,
    required this.templateName,
    required this.templateFields,
  });

  @override
  State<AddMeasurementsScreen> createState() =>
      _AddMeasurementsScreenState();
}

class _AddMeasurementsScreenState
    extends State<AddMeasurementsScreen> {
  final Map<String, TextEditingController> _controllers = {};
  List<String> _configuredKeys = [];

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkBlush = Color(0xFFFBEAF0);
  static const _pinkSoft = Color(0xFFF4C0D1);

  static const _allLabels = {
    'head': 'Head',
    'neck': 'Neck',
    'shoulder': 'Shoulder',
    'epaule': 'Epaule',
    'upper_bust': 'Upper Bust',
    'bust': 'Bust',
    'chest': 'Chest',
    'under_bust': 'Under Bust',
    'shoulder_to_upper_bust': 'Shldr to Upper Bust',
    'shoulder_to_bust': 'Shldr to Bust',
    'shoulder_to_under_bust': 'Shldr to Under Bust',
    'nipple_to_nipple': 'Nipple to Nipple',
    'half_length': 'Half Length',
    'waist': 'Waist',
    'hips': 'Hips',
    'round_thigh': 'Round Thigh',
    'fl_shirt_blouse': 'FL Shirt/Blouse',
    'fl_shorts': 'FL Shorts',
    'fl_skirt': 'FL Skirt',
    'fl_pants': 'FL Pants',
    'fl_dress': 'FL Dress',
    'sleeve_long': 'Sleeve Long',
    'sleeve_short': 'Sleeve Short',
    'sleeve_3q': 'Sleeve ¾',
    'round_arm': 'Round Arm',
    'arm_hole': 'Arm Hole',
    'wrist': 'Wrist',
    'round_neck': 'Round Neck',
    'bicep': 'Bicep',
    'stomach': 'Stomach',
    'hip': 'Hip',
    'across_hip': 'Across Hip',
    'sleeve_length': 'Sleeve Length',
    'round_sleeve': 'Round Sleeve',
    'top_length': 'Top Length',
    'trouser_waist': 'Trouser Waist',
    'trouser_hip': 'Trouser Hip',
    'seat': 'Seat',
    'waist_to_seat': 'Waist to Seat',
    'waist_to_calf': 'Waist to Calf',
    'thigh': 'Thigh',
    'round_knee': 'Round Knee',
    'round_calf': 'Round Calf',
    'ankle': 'Ankle',
    'trouser_length': 'Trouser Length',
    'crotch_depth': 'Crotch Depth',
    'age': 'Age',
    'height': 'Height',
    'sleeve': 'Sleeve',
  };

  String? _calculateSize() {
    if (widget.client.gender != 'female') return null;

    final bust = double.tryParse(_controllers['bust']?.text ?? '');
    final waist = double.tryParse(_controllers['waist']?.text ?? '');
    final hips = double.tryParse(_controllers['hips']?.text ?? '');

    if (bust == null && waist == null && hips == null) return null;

    const sizeChart = [
      {'size': '6', 'bust': 32.0, 'waist': 24.0, 'hips': 34.0},
      {'size': '8', 'bust': 34.0, 'waist': 26.0, 'hips': 36.0},
      {'size': '10', 'bust': 36.0, 'waist': 28.0, 'hips': 38.0},
      {'size': '12', 'bust': 38.0, 'waist': 30.0, 'hips': 40.0},
      {'size': '14', 'bust': 40.0, 'waist': 32.0, 'hips': 42.0},
      {'size': '16', 'bust': 42.0, 'waist': 34.0, 'hips': 44.0},
      {'size': '18', 'bust': 44.0, 'waist': 36.0, 'hips': 46.0},
      {'size': '20', 'bust': 46.0, 'waist': 38.0, 'hips': 48.0},
    ];

    String? closestSize;
    double smallestDiff = double.infinity;

    for (final row in sizeChart) {
      double diff = 0;
      int count = 0;
      if (bust != null) {
        diff += (bust - (row['bust'] as double)).abs();
        count++;
      }
      if (waist != null) {
        diff += (waist - (row['waist'] as double)).abs();
        count++;
      }
      if (hips != null) {
        diff += (hips - (row['hips'] as double)).abs();
        count++;
      }
      if (count == 0) continue;
      final avgDiff = diff / count;
      if (avgDiff < smallestDiff) {
        smallestDiff = avgDiff;
        closestSize = row['size'] as String;
      }
    }

    return closestSize;
  }

  @override
  void initState() {
    super.initState();
    _loadFields();
  }

  void _loadFields() {
    final keys = widget.templateFields;
    print('DEBUG measurements: template=${widget.templateName} keys=$keys');

    for (final key in keys) {
      final existingValue = widget.client.measurements?[key];
      _controllers[key] = TextEditingController(
        text: existingValue != null ? existingValue.toString() : '',
      );
    }

    setState(() => _configuredKeys = keys);
  }

  @override
  void dispose() {
    for (final c in _controllers.values) c.dispose();
    super.dispose();
  }

  void _save() async {
    final measurements = <String, dynamic>{};
    for (final key in _configuredKeys) {
      final val = _controllers[key]?.text.trim() ?? '';
      if (val.isNotEmpty) {
        measurements[key] = double.tryParse(val) ?? val;
      }
    }

    final detectedSize = _calculateSize();
    final updatedClient = widget.client.copyWith(
      measurements: measurements,
      detectedSize: detectedSize,
      templateId: widget.templateId,
      templateName: widget.templateName,
    );

    try {
      final uid = Supabase.instance.client.auth.currentSession
          ?.user.id ??
          Supabase.instance.client.auth.currentUser?.id ??
          SupabaseService.instance.currentUser?.id;

      if (uid == null) {
        if (mounted) Navigator.pop(context, updatedClient);
        return;
      }

      final isEditing = widget.client.id.isNotEmpty;

      if (isEditing) {
        await Supabase.instance.client.from('clients').update({
          'name': updatedClient.name,
          'phone': updatedClient.phone,
          'notes': updatedClient.notes,
          'detected_size': updatedClient.detectedSize,
          'measurements': measurements,
          'template_id': widget.templateId,
          'template_name': widget.templateName,
        }).eq('id', widget.client.id);

        if (mounted) Navigator.pop(context, updatedClient);
      } else {
        final result = await Supabase.instance.client
            .from('clients')
            .insert({
          'user_id': uid,
          'name': updatedClient.name,
          'phone': updatedClient.phone,
          'gender': updatedClient.gender,
          'notes': updatedClient.notes,
          'detected_size': updatedClient.detectedSize,
          'measurements': measurements,
          'template_id': widget.templateId,
          'template_name': widget.templateName,
        })
            .select()
            .single();

        final savedClient =
        ClientModel.fromMap(result, result['id']);
        if (mounted) Navigator.pop(context, savedClient);
      }
    } catch (e) {
      print('DEBUG _save: error = $e');
      if (mounted) Navigator.pop(context, updatedClient);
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Measurements',
                          style: TextStyle(
                            fontFamily: 'PlayfairDisplay',
                            fontSize: 20,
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
                  ),
                  GestureDetector(
                    onTap: () =>
                        Navigator.pop(context, widget.client),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E1F28),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: const Color(0xFF3A2030)),
                      ),
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 12,
                          color: Color(0xFF9A7F8A),
                        ),
                      ),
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
                child: _configuredKeys.isEmpty
                    ? _buildNoConfig()
                    : _buildFields(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoConfig() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.settings_outlined,
                size: 48, color: Color(0xFFD4537E)),
            const SizedBox(height: 16),
            const Text(
              'No measurements configured',
              style: TextStyle(
                fontFamily: 'PlayfairDisplay',
                fontSize: 18,
                fontStyle: FontStyle.italic,
                color: Color(0xFF1A1015),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Go to Settings → Measurement Configuration to set up your fields first',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'DMSans',
                fontSize: 13,
                color: Color(0xFF9A7F8A),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(context, widget.client),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD4537E),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              child: const Text(
                'Save without measurements',
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFields() {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: _pink.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: _pink.withOpacity(0.3)),
                      ),
                      child: Text(
                        widget.templateName.toUpperCase(),
                        style: const TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _pink,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${_configuredKeys.length} fields',
                      style: const TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 12,
                        color: Color(0xFF9A7F8A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'All measurements in inches (")',
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 11,
                    color: Color(0xFFB090A0),
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 20),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 14,
                    childAspectRatio: 2.6,
                  ),
                  itemCount: _configuredKeys.length,
                  itemBuilder: (context, index) {
                    final key = _configuredKeys[index];
                    final label = _allLabels[key] ?? key;
                    final controller = _controllers[key]!;

                    return Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF9A7F8A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 38,
                          child: TextFormField(
                            controller: controller,
                            onChanged: (_) => setState(() {}),
                            keyboardType:
                            const TextInputType
                                .numberWithOptions(decimal: true),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d*')),
                            ],
                            style: const TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1A1015),
                            ),
                            decoration: InputDecoration(
                              hintText: '0.0',
                              hintStyle: const TextStyle(
                                fontFamily: 'DMSans',
                                fontSize: 13,
                                color: Color(0xFFD0B0C0),
                              ),
                              suffixText: '"',
                              suffixStyle: const TextStyle(
                                fontFamily: 'DMSans',
                                fontSize: 12,
                                color: _pink,
                              ),
                              filled: true,
                              fillColor: _pinkBlush,
                              contentPadding:
                              const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8),
                              border: OutlineInputBorder(
                                borderRadius:
                                BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius:
                                BorderRadius.circular(8),
                                borderSide: const BorderSide(
                                    color: _pinkSoft, width: 1),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius:
                                BorderRadius.circular(8),
                                borderSide: const BorderSide(
                                    color: _pink, width: 1.5),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
    Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
    child: Column(
    children: [
    if (widget.client.gender == 'female' &&
    _calculateSize() != null)
    Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(
    horizontal: 16, vertical: 10),
    decoration: BoxDecoration(
    color: _pink.withOpacity(0.1),
    borderRadius: BorderRadius.circular(12),
    border: Border.all(
    color: _pink.withOpacity(0.3)),
    ),
    child: Row(
    mainAxisAlignment:
    MainAxisAlignment.center,
    children: [
    const Icon(Icons.straighten,
    color: _pink, size: 16),
    const SizedBox(width: 8),
    Text(
    'Estimated size: UK ${_calculateSize()}',
    style: const TextStyle(
    fontFamily: 'DMSans',
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: _pink,
    ),
    ),
    ],
    ),
    ),
    SizedBox(
    width: double.infinity,
    height: 52,
    child: ElevatedButton(
    onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: _pink,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
      child: const Text(
        'Save Client',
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
      ],
    );
  }
}