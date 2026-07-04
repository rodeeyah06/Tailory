import 'package:flutter/material.dart';
import '../../../shared/services/supabase_service.dart';

class MeasurementTemplatesScreen extends StatefulWidget {
  const MeasurementTemplatesScreen({super.key});

  @override
  State<MeasurementTemplatesScreen> createState() =>
      _MeasurementTemplatesScreenState();
}

class _MeasurementTemplatesScreenState
    extends State<MeasurementTemplatesScreen> {
  Set<String> _selectedGenders = {};
  bool _loading = true;
  bool _saving = false;

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkSoft = Color(0xFFF4C0D1);

  @override
  void initState() {
    super.initState();
    _loadGenders();
  }

  Future<void> _loadGenders() async {
    final genders = await SupabaseService.instance.getConfiguredGenders();
    setState(() {
      _selectedGenders = genders.toSet();
      _loading = false;
    });
  }

  Future<void> _saveGenders() async {
    if (_selectedGenders.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one gender'),
          backgroundColor: _pink,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    await SupabaseService.instance
        .saveConfiguredGenders(_selectedGenders.toList());
    setState(() => _saving = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Settings saved'),
          backgroundColor: _pink,
        ),
      );
    }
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
                    'Genders Served',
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
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Who do you make clothes for?',
                        style: TextStyle(
                          fontFamily: 'PlayfairDisplay',
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: _black,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'This determines which outfit templates you see when adding clients.',
                        style: TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 13,
                          color: Color(0xFF9A7F8A),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _GenderTile(
                        emoji: '👗',
                        label: 'Female',
                        color: _pink,
                        selected: _selectedGenders.contains('female'),
                        onTap: () => setState(() {
                          if (_selectedGenders.contains('female')) {
                            _selectedGenders.remove('female');
                          } else {
                            _selectedGenders.add('female');
                          }
                        }),
                      ),
                      const SizedBox(height: 12),
                      _GenderTile(
                        emoji: '👔',
                        label: 'Male',
                        color: const Color(0xFF3C4589),
                        selected: _selectedGenders.contains('male'),
                        onTap: () => setState(() {
                          if (_selectedGenders.contains('male')) {
                            _selectedGenders.remove('male');
                          } else {
                            _selectedGenders.add('male');
                          }
                        }),
                      ),
                      const SizedBox(height: 12),
                      _GenderTile(
                        emoji: '🧒',
                        label: 'Children',
                        color: const Color(0xFF085041),
                        selected:
                        _selectedGenders.contains('children'),
                        onTap: () => setState(() {
                          if (_selectedGenders.contains('children')) {
                            _selectedGenders.remove('children');
                          } else {
                            _selectedGenders.add('children');
                          }
                        }),
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _saving ? null : _saveGenders,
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
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                              : const Text(
                            'Save',
                            style: TextStyle(
                              fontFamily: 'DMSans',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Template management coming next.',
                        style: TextStyle(
                          fontFamily: 'DMSans',
                          fontSize: 13,
                          color: Color(0xFF9A7F8A),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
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
}

class _GenderTile extends StatelessWidget {
  final String emoji;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _GenderTile({
    required this.emoji,
    required this.label,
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
          color: selected ? color.withOpacity(0.08) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? color : const Color(0xFFF4C0D1),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: selected ? color : const Color(0xFF1A1015),
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: selected ? color : Colors.transparent,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: selected ? color : const Color(0xFFF4C0D1),
                  width: 2,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check, color: Colors.white, size: 14)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}