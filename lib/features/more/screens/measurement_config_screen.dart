import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../main.dart';
import '../../../shared/services/supabase_service.dart';

class MeasurementConfigScreen extends StatefulWidget {
  final bool isEditing;
  const MeasurementConfigScreen({
    super.key,
    this.isEditing = false,
  });

  @override
  State<MeasurementConfigScreen> createState() =>
      _MeasurementConfigScreenState();
}

class _MeasurementConfigScreenState
    extends State<MeasurementConfigScreen> {
  int _step = 0;
  final Set<String> _selectedGenders = {};
  final Map<String, Set<String>> _selectedFields = {
    'female': {},
    'male': {},
    'children': {},
  };

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkBlush = Color(0xFFFBEAF0);
  static const _pinkSoft = Color(0xFFF4C0D1);

  static const _femaleFields = [
    ['Head', 'head'],
    ['Neck', 'neck'],
    ['Shoulder', 'shoulder'],
    ['Epaule', 'epaule'],
    ['Upper Bust', 'upper_bust'],
    ['Bust', 'bust'],
    ['Chest', 'chest'],
    ['Under Bust', 'under_bust'],
    ['Shoulder to Upper Bust', 'shoulder_to_upper_bust'],
    ['Shoulder to Bust', 'shoulder_to_bust'],
    ['Shoulder to Under Bust', 'shoulder_to_under_bust'],
    ['Nipple to Nipple', 'nipple_to_nipple'],
    ['Half Length', 'half_length'],
    ['Waist', 'waist'],
    ['Hips', 'hips'],
    ['Round Thigh', 'round_thigh'],
    ['FL Shirt/Blouse', 'fl_shirt_blouse'],
    ['Full Length Shorts', 'fl_shorts'],
    ['Full Length Skirt', 'fl_skirt'],
    ['Full Length Pants', 'fl_pants'],
    ['Full Length Dress', 'fl_dress'],
    ['Sleeve Long', 'sleeve_long'],
    ['Sleeve Short', 'sleeve_short'],
    ['Sleeve ¾', 'sleeve_3q'],
    ['Round Arm', 'round_arm'],
    ['Arm Hole', 'arm_hole'],
    ['Wrist', 'wrist'],
  ];

  static const _maleFields = [
    ['Shoulder', 'shoulder'],
    ['Round Neck', 'round_neck'],
    ['Head', 'head'],
    ['Chest', 'chest'],
    ['Stomach', 'stomach'],
    ['Bicep', 'bicep'],
    ['Waist', 'waist'],
    ['Hip', 'hip'],
    ['Across Hip', 'across_hip'],
    ['Sleeve Length', 'sleeve_length'],
    ['Round Sleeve', 'round_sleeve'],
    ['Top Length', 'top_length'],
    ['Trouser Waist', 'trouser_waist'],
    ['Trouser Hip', 'trouser_hip'],
    ['Seat', 'seat'],
    ['Waist to Seat', 'waist_to_seat'],
    ['Waist to Calf', 'waist_to_calf'],
    ['Thigh', 'thigh'],
    ['Round Knee', 'round_knee'],
    ['Round Calf', 'round_calf'],
    ['Ankle', 'ankle'],
    ['Trouser Length', 'trouser_length'],
    ['Crotch Depth', 'crotch_depth'],
  ];

  static const _childrenFields = [
    ['Age', 'age'],
    ['Height', 'height'],
    ['Chest', 'chest'],
    ['Waist', 'waist'],
    ['Hip', 'hip'],
    ['Shoulder', 'shoulder'],
    ['Sleeve', 'sleeve'],
    ['Round Neck', 'round_neck'],
    ['Top Length', 'top_length'],
    ['Trouser Length', 'trouser_length'],
  ];

  List<List<String>> _fieldsForGender(String gender) {
    switch (gender) {
      case 'male': return _maleFields;
      case 'children': return _childrenFields;
      default: return _femaleFields;
    }
  }

  Color _colorForGender(String gender) {
    switch (gender) {
      case 'male': return const Color(0xFF3C4589);
      case 'children': return const Color(0xFF085041);
      default: return _pink;
    }
  }

  String _emojiForGender(String gender) {
    switch (gender) {
      case 'male': return '👔';
      case 'children': return '🧒';
      default: return '👗';
    }
  }

  List<String> get _genderOrder {
    final order = <String>[];
    if (_selectedGenders.contains('female'))
      order.add('female');
    if (_selectedGenders.contains('male'))
      order.add('male');
    if (_selectedGenders.contains('children'))
      order.add('children');
    return order;
  }

  String? get _currentConfigGender {
    final order = _genderOrder;
    final configStep = _step - 1;
    if (configStep >= 0 && configStep < order.length) {
      return order[configStep];
    }
    return null;
  }

  void _nextStep() {
    if (_step == 0) {
      if (_selectedGenders.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Select at least one gender'),
            backgroundColor: Color(0xFFD4537E),
          ),
        );
        return;
      }
      setState(() => _step = 1);
    } else {
      final gender = _currentConfigGender;
      if (gender != null &&
          _selectedFields[gender]!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Select at least one $gender measurement'),
            backgroundColor: const Color(0xFFD4537E),
          ),
        );
        return;
      }

      final nextStep = _step + 1;
      final totalSteps = _genderOrder.length + 1;

      if (nextStep >= totalSteps) {
        _saveConfig();
      } else {
        setState(() => _step = nextStep);
      }
    }
  }

  void _prevStep() {
    if (_step == 0) {
      if (widget.isEditing) {
        Navigator.pop(context);
      } else {
        context.go('/onboarding');
      }
    } else {
      setState(() => _step--);
    }
  }

  void _saveConfig() async {
    // Save to global variables
    appConfiguredGenders = _selectedGenders.toList();
    appConfiguredFields['female'] =
        _selectedFields['female']!.toList();
    appConfiguredFields['male'] =
        _selectedFields['male']!.toList();
    appConfiguredFields['children'] =
        _selectedFields['children']!.toList();
    appHasConfig = true;

    // Save to Supabase
    try {
      await SupabaseService.instance.saveMeasurementConfig(
        genders: _selectedGenders.toList(),
        femaleFields: _selectedFields['female']!.toList(),
        maleFields: _selectedFields['male']!.toList(),
        childrenFields:
        _selectedFields['children']!.toList(),
      );
    } catch (e) {
      print('DEBUG: Config save error: $e');
    }

    if (mounted) {
      if (widget.isEditing) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Measurement config saved'),
            backgroundColor: Color(0xFFD4537E),
          ),
        );
      } else {
        context.go('/home');
      }
    }
  }

  double get _progress {
    final total = _genderOrder.length + 1;
    return _step / total;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
                padding:
                const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  children: [
                Row(
                children: [
                GestureDetector(
                onTap: _prevStep,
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
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Measurement Setup',
                        style: TextStyle(
                          fontFamily: 'PlayfairDisplay',
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          fontStyle: FontStyle.italic,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        _step == 0
                            ? 'Step 1 of ?'
                            : 'Step ${_step + 1} of ${_genderOrder.length + 1}',
                        style: const TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 12,
                          color: Color(0xFF9A7F8A),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.isEditing)
            GestureDetector(
              onTap: () =>
                  Navigator.pop(context),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 13,
                  color: Color(0xFF9A7F8A),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ClipRRect(
            borderRadius:
            BorderRadius.circular(100),
            child: LinearProgressIndicator(
                value: _step == 0 ? 0.1 : _progress,
                backgroundColor:
                const Color(0xFF2E1F28),
              valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFFD4537E)),
        minHeight: 4,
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
    child: _step == 0
    ? _buildGenderSelector()
        : _buildFieldSelector(
    _currentConfigGender!),
    ),
    ),
    ],
    ),
    ),
    );
  }

  Widget _buildGenderSelector() {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding:
            const EdgeInsets.fromLTRB(24, 28, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Which genders do you make clothes for?',
                  style: TextStyle(
                    fontFamily: 'PlayfairDisplay',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1015),
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'You can always change this in settings',
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 13,
                    color: Color(0xFF9A7F8A),
                  ),
                ),
                const SizedBox(height: 32),
                _GenderCard(
                  emoji: '👗',
                  label: 'Female',
                  description:
                  'Blouses, gowns, skirts, kaftans',
                  color: _pink,
                  selected:
                  _selectedGenders.contains('female'),
                  onTap: () => setState(() {
                    if (_selectedGenders.contains('female')) {
                      _selectedGenders.remove('female');
                    } else {
                      _selectedGenders.add('female');
                    }
                  }),
                ),
                const SizedBox(height: 12),
                _GenderCard(
                  emoji: '👔',
                  label: 'Male',
                  description:
                  'Shirts, trousers, agbada, senator',
                  color: const Color(0xFF3C4589),
                  selected:
                  _selectedGenders.contains('male'),
                  onTap: () => setState(() {
                    if (_selectedGenders.contains('male')) {
                      _selectedGenders.remove('male');
                    } else {
                      _selectedGenders.add('male');
                    }
                  }),
                ),
                const SizedBox(height: 12),
                _GenderCard(
                  emoji: '🧒',
                  label: 'Children',
                  description:
                  'Kids clothing for all genders',
                  color: const Color(0xFF085041),
                  selected: _selectedGenders
                      .contains('children'),
                  onTap: () => setState(() {
                    if (_selectedGenders
                        .contains('children')) {
                      _selectedGenders.remove('children');
                    } else {
                      _selectedGenders.add('children');
                    }
                  }),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding:
          const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _nextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor: _pink,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              child: const Text(
                'Continue',
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFieldSelector(String gender) {
    final fields = _fieldsForGender(gender);
    final selected = _selectedFields[gender]!;
    final color = _colorForGender(gender);
    final emoji = _emojiForGender(gender);
    final isLast = _genderOrder.indexOf(gender) ==
        _genderOrder.length - 1;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding:
            const EdgeInsets.fromLTRB(24, 28, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(emoji,
                        style:
                        const TextStyle(fontSize: 24)),
                    const SizedBox(width: 10),
                    Text(
                      '${gender[0].toUpperCase()}${gender.substring(1)} Measurements',
                      style: const TextStyle(
                        fontFamily: 'PlayfairDisplay',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1015),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Select measurements you always take',
                  style: const TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 13,
                    color: Color(0xFF9A7F8A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${selected.length} selected',
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => setState(() {
                        selected.addAll(
                            fields.map((f) => f[1]));
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.08),
                          borderRadius:
                          BorderRadius.circular(20),
                          border: Border.all(
                              color:
                              color.withOpacity(0.3)),
                        ),
                        child: Text(
                          'Select all',
                          style: TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 12,
                            color: color,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () =>
                          setState(() => selected.clear()),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: _pinkBlush,
                          borderRadius:
                          BorderRadius.circular(20),
                          border: Border.all(
                              color: _pinkSoft),
                        ),
                        child: const Text(
                          'Clear',
                          style: TextStyle(
                            fontFamily: 'DMSans',
                            fontSize: 12,
                            color: Color(0xFF9A7F8A),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 10,
                  children: fields.map((field) {
                    final label = field[0];
                    final key = field[1];
                    final isSelected =
                    selected.contains(key);

                    return GestureDetector(
                      onTap: () => setState(() {
                        if (isSelected) {
                          selected.remove(key);
                        } else {
                          selected.add(key);
                        }
                      }),
                      child: AnimatedContainer(
                        duration:
                        const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? color
                              : _pinkBlush,
                          borderRadius:
                          BorderRadius.circular(100),
                          border: Border.all(
                            color: isSelected
                                ? color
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
              ],
            ),
          ),
        ),
        Padding(
          padding:
          const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _nextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor: _pink,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              child: Text(
                isLast ? 'Save Configuration' : 'Continue',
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
    );
  }
}

class _GenderCard extends StatelessWidget {
  final String emoji;
  final String label;
  final String description;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _GenderCard({
    required this.emoji,
    required this.label,
    required this.description,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected
              ? color.withOpacity(0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? color
                : const Color(0xFFF4C0D1),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(emoji,
                style: const TextStyle(fontSize: 32)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? color
                          : const Color(0xFF1A1015),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: const TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 12,
                      color: Color(0xFF9A7F8A),
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24, height: 24,
              decoration: BoxDecoration(
                color: selected
                    ? color
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: selected
                      ? color
                      : const Color(0xFFF4C0D1),
                  width: 2,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check,
                  color: Colors.white, size: 14)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}