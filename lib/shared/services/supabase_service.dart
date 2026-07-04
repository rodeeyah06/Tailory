import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';


class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  final _client = Supabase.instance.client;

  String? _cachedUid;

  void setUid(String uid) {
    _cachedUid = uid;
    print('DEBUG: UID cached = $_cachedUid');
  }

  String? get _uid {
    final user = _client.auth.currentUser;
    print('DEBUG _uid: user = ${user?.id}');
    return user?.id;
  }

  // ─── AUTH ─────────────────────────────────────────────
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String businessName,
  }) async {
    return await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'business_name': businessName,
      },
    );
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<void> sendPasswordReset(String email) async {
    await _client.auth.resetPasswordForEmail(email);
  }

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges =>
      _client.auth.onAuthStateChange;

  String? get businessName =>
      _client.auth.currentUser?.userMetadata?['business_name'];

  String? get fullName =>
      _client.auth.currentUser?.userMetadata?['full_name'];

  String? get userPhone =>
      _client.auth.currentUser?.userMetadata?['phone'];

  // ─── USER PROFILE ─────────────────────────────────────
  Future<void> saveUserProfile({
    required String fullName,
    required String businessName,
    required String phone,
    required String email,
    required String state,
    required String area,
  }) async {
    if (_uid == null) return;
    await _client.from('users').upsert({
      'user_id': _uid,
      'full_name': fullName,
      'business_name': businessName,
      'phone': phone,
      'email': email,
      'state': state,
      'area': area,
    }, onConflict: 'user_id');
  }

  Future<void> updateUserLocation({
    required String state,
    required String area,
  }) async {
    if (_uid == null) return;
    await _client.from('users').upsert({
      'user_id': _uid,
      'state': state,
      'area': area,
    }, onConflict: 'user_id');
  }

  Future<Map<String, dynamic>?> getUserProfile() async {
    if (_uid == null) return null;
    return await _client
        .from('users')
        .select()
        .eq('user_id', _uid!)
        .maybeSingle();
  }

  // ─── MEASUREMENT CONFIG ───────────────────────────────
  Future<void> saveMeasurementConfig({
    required List<String> genders,
    required List<String> femaleFields,
    required List<String> maleFields,
    required List<String> childrenFields,
  }) async {
    if (_uid == null) return;
    await _client.from('measurement_config').upsert({
      'user_id': _uid,
      'genders': genders,
      'female_fields': femaleFields,
      'male_fields': maleFields,
      'children_fields': childrenFields,
      'updated_at': DateTime.now().toIso8601String(),
    }, onConflict: 'user_id');
  }

  Future<Map<String, dynamic>?> getMeasurementConfig() async {
    if (_uid == null) return null;
    return await _client
        .from('measurement_config')
        .select()
        .eq('user_id', _uid!)
        .maybeSingle();
  }
  Future<void> seedStarterTemplates(String userId) async {
    try {
      await _client.rpc('seed_starter_templates', params: {
        'p_user_id': userId,
      });
      print('DEBUG: Starter templates seeded for $userId');
    } catch (e) {
      print('DEBUG: Error seeding templates: $e');
    }
  }
  Future<void> saveConfiguredGenders(List<String> genders) async {
    if (_uid == null) return;
    await _client
        .from('users')
        .update({'configured_genders': genders})
        .eq('user_id', _uid!);
  }

  Future<List<String>> getConfiguredGenders() async {
    if (_uid == null) return [];
    final response = await _client
        .from('users')
        .select('configured_genders')
        .eq('user_id', _uid!)
        .maybeSingle();
    if (response == null || response['configured_genders'] == null) {
      return [];
    }
    return List<String>.from(response['configured_genders']);
  }
  Future<List<Map<String, dynamic>>> getTemplatesForGender(
      String gender) async {
    if (_uid == null) return [];
    final response = await _client
        .from('measurement_templates')
        .select()
        .eq('user_id', _uid!)
        .eq('gender', gender)
        .order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<Map<String, dynamic>?> createTemplate({
    required String name,
    required String gender,
    required List<String> fields,
  }) async {
    if (_uid == null) return null;
    final response = await _client
        .from('measurement_templates')
        .insert({
      'user_id': _uid,
      'name': name,
      'gender': gender,
      'fields': fields,
      'is_starter': false,
    })
        .select()
        .single();
    return response;
  }

  Future<void> updateTemplate({
    required String templateId,
    String? name,
    List<String>? fields,
  }) async {
    await _client.from('measurement_templates').update({
      if (name != null) 'name': name,
      if (fields != null) 'fields': fields,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', templateId);
  }

  Future<void> deleteTemplate(String templateId) async {
    await _client
        .from('measurement_templates')
        .delete()
        .eq('id', templateId);
  }



  // ─── CLIENTS ──────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getClients() async {
    if (_uid == null) return [];
    final response = await _client
        .from('clients')
        .select()
        .eq('user_id', _uid!)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<Map<String, dynamic>?> addClient({
    required String name,
    required String phone,
    required String gender,
    String? notes,
    String? detectedSize,
    Map<String, dynamic>? measurements,
  }) async {
    print('DEBUG addClient: _uid = $_uid');
    if (_uid == null) return null;
    final response = await _client
        .from('clients')
        .insert({
      'user_id': _uid,
      'name': name,
      'phone': phone,
      'gender': gender,
      'notes': notes,
      'detected_size': detectedSize,
      'measurements': measurements ?? {},
    })
        .select()
        .single();
    return response;
  }

  Future<void> updateClient({
    required String clientId,
    Map<String, dynamic>? measurements,
    String? detectedSize,
    String? notes,
  }) async {
    await _client.from('clients').update({
      if (measurements != null) 'measurements': measurements,
      if (detectedSize != null)
        'detected_size': detectedSize,
      if (notes != null) 'notes': notes,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', clientId);
  }

  Future<void> deleteClient(String clientId) async {
    await _client
        .from('clients')
        .delete()
        .eq('id', clientId);
  }

  // ─── ORDERS ───────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getOrders() async {
    if (_uid == null) return [];
    final response = await _client
        .from('orders')
        .select()
        .eq('user_id', _uid!)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> getOrdersForClient(
      String clientId) async {
    final response = await _client
        .from('orders')
        .select()
        .eq('client_id', clientId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<Map<String, dynamic>?> addOrder({
    required String clientId,
    required String clientName,
    required String outfitName,
    String? fabricType,
    double? price,
    double? depositPaid,
    String status = 'pending',
    DateTime? dueDate,
    String? notes,
  }) async {
    if (_uid == null) return null;
    final response = await _client
        .from('orders')
        .insert({
      'user_id': _uid,
      'client_id': clientId,
      'client_name': clientName,
      'outfit_name': outfitName,
      'fabric_type': fabricType,
      'price': price,
      'deposit_paid': depositPaid ?? 0,
      'status': status,
      'due_date':
      dueDate?.toIso8601String().split('T')[0],
      'notes': notes,
      'expense_items': [],
      'market_checklist': [],
    })
        .select()
        .single();
    return response;
  }

  Future<void> updateOrder({
    required String orderId,
    String? status,
    double? price,
    double? depositPaid,
    List<Map<String, dynamic>>? expenseItems,
    List<Map<String, dynamic>>? marketChecklist,
    String? notes,
  }) async {
    await _client.from('orders').update({
      if (status != null) 'status': status,
      if (price != null) 'price': price,
      if (depositPaid != null) 'deposit_paid': depositPaid,
      if (expenseItems != null)
        'expense_items': expenseItems,
      if (marketChecklist != null)
        'market_checklist': marketChecklist,
      if (notes != null) 'notes': notes,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', orderId);
  }

  Future<void> deleteOrder(String orderId) async {
    await _client
        .from('orders')
        .delete()
        .eq('id', orderId);
  }

  Future<Map<String, dynamic>> getMetrics() async {
    if (_uid == null) {
      return {
        'totalRevenue': 0.0,
        'totalProfit': 0.0,
        'clientCount': 0,
        'completedOrders': 0,
        'pendingOrders': 0,
        'inProgressOrders': 0,
        'popularTemplate': null,
      };
    }

    final orders = await getOrders();
    final clients = await getClients();

    double totalRevenue = 0;
    double totalExpenses = 0;
    int completed = 0;
    int pending = 0;
    int inProgress = 0;

    for (final order in orders) {
      final price = double.tryParse(order['price']?.toString() ?? '') ?? 0;
      totalRevenue += price;

      final expenseItems = order['expense_items'] as List? ?? [];
      for (final item in expenseItems) {
        totalExpenses +=
            double.tryParse(item['amount']?.toString() ?? '') ?? 0;
      }

      switch (order['status']) {
        case 'done':
          completed++;
          break;
        case 'pending':
          pending++;
          break;
        case 'in_progress':
          inProgress++;
          break;
      }
    }

    // Find most popular template among clients
    final templateCounts = <String, int>{};
    for (final client in clients) {
      final templateName = client['template_name'];
      if (templateName != null) {
        templateCounts[templateName] =
            (templateCounts[templateName] ?? 0) + 1;
      }
    }

    String? popularTemplate;
    int maxCount = 0;
    templateCounts.forEach((name, count) {
      if (count > maxCount) {
        maxCount = count;
        popularTemplate = name;
      }
    });

    return {
      'totalRevenue': totalRevenue,
      'totalProfit': totalRevenue - totalExpenses,
      'clientCount': clients.length,
      'completedOrders': completed,
      'pendingOrders': pending,
      'inProgressOrders': inProgress,
      'popularTemplate': popularTemplate,
    };
  }
  Future<String?> uploadBusinessLogo(Uint8List bytes) async {
    if (_uid == null) return null;
    try {
      final fileName =
          '$_uid/logo_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _client.storage.from('business-logos').uploadBinary(
        fileName,
        bytes,
        fileOptions: const FileOptions(
          contentType: 'image/jpeg',
          upsert: true,
        ),
      );
      final url =
      _client.storage.from('business-logos').getPublicUrl(fileName);
      return url;
    } catch (e) {
      print('DEBUG: Error uploading logo: $e');
      return null;
    }
  }

  
  Future<void> updateBusinessProfile({
    required String businessName,
    required String state,
    required String area,
    String? logoUrl,
  }) async {
    if (_uid == null) return;
    await _client.from('users').update({
      'business_name': businessName,
      'state': state,
      'area': area,
      if (logoUrl != null) 'business_logo_url': logoUrl,
    }).eq('user_id', _uid!);
  }

}