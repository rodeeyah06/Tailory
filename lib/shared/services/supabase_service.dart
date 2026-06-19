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
    required String fullName,
    required String businessName,
    required String phone,
  }) async {
    return await _client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'business_name': businessName,
        'phone': phone,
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
}