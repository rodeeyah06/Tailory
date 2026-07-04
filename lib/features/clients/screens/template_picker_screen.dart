import 'package:flutter/material.dart';
import '../../../shared/services/supabase_service.dart';
import 'create_template_screen.dart';

class TemplatePickerScreen extends StatefulWidget {
  final List<String> configuredGenders;

  const TemplatePickerScreen({
    super.key,
    required this.configuredGenders,
  });

  @override
  State<TemplatePickerScreen> createState() => _TemplatePickerScreenState();
}

class _TemplatePickerScreenState extends State<TemplatePickerScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Map<String, List<Map<String, dynamic>>> _templatesByGender = {};
  final Map<String, bool> _loadingByGender = {};

  static const _pink = Color(0xFFD4537E);
  static const _black = Color(0xFF1A1015);
  static const _cream = Color(0xFFFDF8F2);
  static const _pinkBlush = Color(0xFFFBEAF0);
  static const _pinkSoft = Color(0xFFF4C0D1);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: widget.configuredGenders.length,
      vsync: this,
    );
    for (final gender in widget.configuredGenders) {
      _loadingByGender[gender] = true;
      _loadTemplates(gender);
    }
  }

  Future<void> _loadTemplates(String gender) async {
    final templates = await SupabaseService.instance.getTemplatesForGender(gender);
    setState(() {
      _templatesByGender[gender] = templates;
      _loadingByGender[gender] = false;
    });
  }

  Color _colorForGender(String gender) {
    switch (gender) {
      case 'male':
        return const Color(0xFF3C4589);
      case 'children':
        return const Color(0xFF085041);
      default:
        return _pink;
    }
  }

  String _emojiForGender(String gender) {
    switch (gender) {
      case 'male':
        return '👔';
      case 'children':
        return '🧒';
      default:
        return '👗';
    }
  }

  String _labelForGender(String gender) {
    return '${gender[0].toUpperCase()}${gender.substring(1)}';
  }

  Future<void> _openCreateTemplate(String gender) async {
    final newTemplate = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => CreateTemplateScreen(gender: gender),
      ),
    );
    if (newTemplate != null) {
      _loadTemplates(gender);
    }
  }

  void _selectTemplate(Map<String, dynamic> template, String gender) {
    Navigator.pop(context, {
      'template': template,
      'gender': gender,
    });
  }

  Future<void> _confirmDeleteTemplate(
      Map<String, dynamic> template, String gender) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Delete template?',
          style: TextStyle(fontFamily: 'PlayfairDisplay', fontSize: 18),
        ),
        content: Text(
          'This will permanently delete "${template['name']}".',
          style: const TextStyle(fontFamily: 'DMSans', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel',
                style: TextStyle(fontFamily: 'DMSans', color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete',
                style: TextStyle(fontFamily: 'DMSans', color: _pink)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await SupabaseService.instance.deleteTemplate(template['id']);
      _loadTemplates(gender);
    }
  }

  Future<void> _editTemplate(
      Map<String, dynamic> template, String gender) async {
    final updated = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => CreateTemplateScreen(
          gender: gender,
          existingTemplate: template,
        ),
      ),
    );
    if (updated != null) {
      _loadTemplates(gender);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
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
                    'Choose Outfit Template',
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
            const SizedBox(height: 16),
            TabBar(
              controller: _tabController,
              isScrollable: true,
              indicatorColor: _pink,
              labelColor: _pink,
              unselectedLabelColor: const Color(0xFF9A7F8A),
              labelStyle: const TextStyle(
                fontFamily: 'DMSans',
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              tabs: widget.configuredGenders.map((gender) {
                return Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_emojiForGender(gender)),
                      const SizedBox(width: 6),
                      Text(_labelForGender(gender)),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: _cream,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                child: TabBarView(
                  controller: _tabController,
                  children: widget.configuredGenders.map((gender) {
                    return _buildTemplateList(gender);
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTemplateList(String gender) {
    final isLoading = _loadingByGender[gender] ?? true;
    final templates = _templatesByGender[gender] ?? [];
    final color = _colorForGender(gender);

    if (isLoading) {
      return const Center(child: CircularProgressIndicator(color: _pink));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select an outfit type',
            style: TextStyle(
              fontFamily: 'PlayfairDisplay',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _black,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Long-press a template to edit or delete it.',
            style: TextStyle(
              fontFamily: 'DMSans',
              fontSize: 12,
              color: Color(0xFF9A7F8A),
            ),
          ),
          const SizedBox(height: 20),
          if (templates.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No templates yet for $gender',
                  style: const TextStyle(
                    fontFamily: 'DMSans',
                    fontSize: 13,
                    color: Color(0xFF9A7F8A),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            )
          else
            ...templates.map((template) {
              final fields = List<String>.from(template['fields'] ?? []);
              return GestureDetector(
                onTap: () => _selectTemplate(template, gender),
                onLongPress: () => _showTemplateActions(template, gender),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _pinkSoft),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              template['name'] ?? '',
                              style: const TextStyle(
                                fontFamily: 'PlayfairDisplay',
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: _black,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${fields.length} measurement fields',
                              style: const TextStyle(
                                fontFamily: 'DMSans',
                                fontSize: 11,
                                color: Color(0xFF9A7F8A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: color),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _openCreateTemplate(gender),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_rounded, color: color, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Create New Template',
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showTemplateActions(Map<String, dynamic> template, String gender) {
    showModalBottomSheet(
      context: context,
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
              width: 36,
              height: 3,
              decoration: BoxDecoration(
                color: _pinkSoft,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              template['name'] ?? '',
              style: const TextStyle(
                fontFamily: 'PlayfairDisplay',
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: _pink),
              title: const Text('Edit fields',
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    color: Color(0xFF1A1015),
                    fontSize: 14,
                  )),
              onTap: () {
                Navigator.pop(context);
                _editTemplate(template, gender);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Color(0xFFE85454)),
              title: const Text('Delete template',
                  style: TextStyle(
                    fontFamily: 'DMSans',
                    color: Color(0xFFE85454),
                    fontSize: 14,
                  )),
              onTap: () {
                Navigator.pop(context);
                _confirmDeleteTemplate(template, gender);
              },
            ),
          ],
        ),
      ),
    );
  }
}