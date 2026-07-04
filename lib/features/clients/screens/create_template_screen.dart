import 'package:flutter/material.dart';
import '../../../shared/services/supabase_service.dart';

class CreateTemplateScreen extends StatefulWidget {
  final String gender;
  final Map<String, dynamic>? existingTemplate;

  const CreateTemplateScreen({
    super.key,
    required this.gender,
    this.existingTemplate,
  });

  @override
  State<CreateTemplateScreen> createState() => _CreateTemplateScreenState();
}

class _CreateTemplateScreenState extends State<CreateTemplateScreen> {
  final _nameController = TextEditingController();
  final _customFieldController = TextEditingController();
  final Set<String> _selectedFields = {};
  final List<String> _customFields = [];
  bool _isSaving = false;

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkBlush = Color(0xFFFBEAF0);
  static const _pinkSoft = Color(0xFFF4C0D1);

  // Master field list — covers all fields across every starter template
  static const _masterFields = [
    ['Shoulder', 'shoulder'],
    ['Bust', 'bust'],
    ['Chest', 'chest'],
    ['Under Bust', 'under_bust'],
    ['Waist', 'waist'],
    ['Hip', 'hip'],
    ['Hip to Knee', 'hip_to_knee'],
    ['Half Length', 'half_length'],
    ['Under Bust Length', 'under_bust_length'],
    ['Neck Round', 'neck_round'],
    ['Neck Opening', 'neck_opening'],
    ['Neck to Waist', 'neck_to_waist'],
    ['Crotch Depth', 'crotch_depth'],
    ['Thigh Round', 'thigh_round'],
    ['Knee Round', 'knee_round'],
    ['Calf Round', 'calf_round'],
    ['Ankle Round', 'ankle_round'],
    ['Inseam', 'inseam'],
    ['Waist to Knee', 'waist_to_knee'],
    ['Sleeve Length', 'sleeve_length'],
    ['Sleeve Round', 'sleeve_round'],
    ['Cuff Round', 'cuff_round'],
    ['Wrist', 'wrist'],
    ['Arm Hole Round', 'arm_hole_round'],
    ['Arm Hole Sleeve', 'arm_hole_sleeve'],
    ['Back Length', 'back_length'],
    ['Gown Length', 'gown_length'],
    ['Dress Length', 'dress_length'],
    ['Skirt Length', 'skirt_length'],
    ['Blouse Length', 'blouse_length'],
    ['Top Length', 'top_length'],
    ['Trouser Length', 'trouser_length'],
    ['Trouser Waist', 'trouser_waist'],
    ['Trouser Hip', 'trouser_hip'],
    ['Boubou Length', 'boubou_length'],
    ['Kaftan Length', 'kaftan_length'],
    ['Jacket Length', 'jacket_length'],
    ['Blazer Length', 'blazer_length'],
    ['Waistcoat Length', 'waistcoat_length'],
    ['Shirt Length', 'shirt_length'],
    ['Round Bottom', 'round_bottom'],
    ['Skirt Flare', 'skirt_flare'],
    ['Corset Length', 'corset_length'],
    ['Slit Length', 'slit_length'],
    ['Strap Width', 'strap_width'],
    ['Armhole Round', 'armhole_round'],
    ['Collar Size', 'collar_size'],
    ['Length', 'length'],
  ];

  @override
  void initState() {
    super.initState();
    if (widget.existingTemplate != null) {
      _nameController.text = widget.existingTemplate!['name'] ?? '';
      final fields =
      List<String>.from(widget.existingTemplate!['fields'] ?? []);
      for (final key in fields) {
        final inMaster = _masterFields.any((f) => f[1] == key);
        if (inMaster) {
          _selectedFields.add(key);
        } else {
          _customFields.add(key);
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _customFieldController.dispose();
    super.dispose();
  }

  void _addCustomField() {
    final raw = _customFieldController.text.trim();
    if (raw.isEmpty) return;
    final key = raw.toLowerCase().replaceAll(' ', '_');
    if (!_customFields.contains(key) &&
        !_masterFields.any((f) => f[1] == key)) {
      setState(() {
        _customFields.add(key);
        _customFieldController.clear();
      });
    }
  }

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Give your template a name'),
          backgroundColor: _pink,
        ),
      );
      return;
    }

    final allFields = [..._selectedFields, ..._customFields];
    if (allFields.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one measurement field'),
          backgroundColor: _pink,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      Map<String, dynamic>? result;
      if (widget.existingTemplate != null) {
        await SupabaseService.instance.updateTemplate(
          templateId: widget.existingTemplate!['id'],
          name: _nameController.text.trim(),
          fields: allFields,
        );
        result = {
          ...widget.existingTemplate!,
          'name': _nameController.text.trim(),
          'fields': allFields,
        };
      } else {
        result = await SupabaseService.instance.createTemplate(
          name: _nameController.text.trim(),
          gender: widget.gender,
          fields: allFields,
        );
      }

      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      print('DEBUG create template error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Something went wrong. Try again.'),
            backgroundColor: Color(0xFFE85454),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingTemplate != null;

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
                  Text(
                    isEditing ? 'Edit Template' : 'New Template',
                    style: const TextStyle(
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
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Template Name',
                              style: TextStyle(
                                fontFamily: 'DMSans',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _black,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _nameController,
                              style: const TextStyle(
                                fontFamily: 'DMSans',
                                fontSize: 14,
                                color: _black,
                              ),
                              decoration: InputDecoration(
                                hintText: 'e.g. Maxi Dress',
                                hintStyle: const TextStyle(
                                  fontFamily: 'DMSans',
                                  color: Color(0xFF9A7F8A),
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
                                  const BorderSide(color: _pinkSoft),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: _pink, width: 1.5),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Select Measurement Fields',
                                  style: TextStyle(
                                    fontFamily: 'DMSans',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _black,
                                  ),
                                ),
                                Text(
                                  '${_selectedFields.length + _customFields.length} selected',
                                  style: const TextStyle(
                                    fontFamily: 'DMSans',
                                    fontSize: 12,
                                    color: _pink,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 10,
                              children: _masterFields.map((field) {
                                final label = field[0];
                                final key = field[1];
                                final isSelected =
                                _selectedFields.contains(key);
                                return GestureDetector(
                                  onTap: () => setState(() {
                                    if (isSelected) {
                                      _selectedFields.remove(key);
                                    } else {
                                      _selectedFields.add(key);
                                    }
                                  }),
                                  child: AnimatedContainer(
                                    duration:
                                    const Duration(milliseconds: 150),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? _pink
                                          : _pinkBlush,
                                      borderRadius:
                                      BorderRadius.circular(100),
                                      border: Border.all(
                                        color: isSelected
                                            ? _pink
                                            : _pinkSoft,
                                      ),
                                    ),
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        fontFamily: 'DMSans',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: isSelected
                                            ? Colors.white
                                            : const Color(0xFF9A7F8A),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Add a custom field',
                              style: TextStyle(
                                fontFamily: 'DMSans',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _black,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _customFieldController,
                                    style: const TextStyle(
                                      fontFamily: 'DMSans',
                                      fontSize: 14,
                                      color: _black,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'e.g. Veil Length',
                                      hintStyle: const TextStyle(
                                        fontFamily: 'DMSans',
                                        color: Color(0xFF9A7F8A),
                                      ),
                                      filled: true,
                                      fillColor: _pinkBlush,
                                      contentPadding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 14),
                                      border: OutlineInputBorder(
                                        borderRadius:
                                        BorderRadius.circular(12),
                                        borderSide: BorderSide.none,
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius:
                                        BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                            color: _pinkSoft),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius:
                                        BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                            color: _pink, width: 1.5),
                                      ),
                                    ),
                                    onSubmitted: (_) => _addCustomField(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: _addCustomField,
                                  child: Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: _pink,
                                      borderRadius:
                                      BorderRadius.circular(12),
                                    ),
                                    child: const Icon(Icons.add_rounded,
                                        color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                            if (_customFields.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _customFields.map((key) {
                                  final label = key
                                      .split('_')
                                      .map((w) =>
                                  w[0].toUpperCase() + w.substring(1))
                                      .join(' ');
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: _pink,
                                      borderRadius:
                                      BorderRadius.circular(100),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          label,
                                          style: const TextStyle(
                                            fontFamily: 'DMSans',
                                            fontSize: 12,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        GestureDetector(
                                          onTap: () => setState(
                                                  () => _customFields.remove(key)),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _save,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _pink,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(100),
                            ),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                              : Text(
                            isEditing
                                ? 'Save Changes'
                                : 'Save Template',
                            style: const TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}