import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/expense_models.dart';

class FirestoreInsightsRepository {
  final FirebaseFirestore _firestore;

  FirestoreInsightsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  late final _usersRef = _firestore.collection('users');
  late final _groupsRef = _firestore.collection('groups');

  Future<UserModel?> fetchUser(String userId) async {
    final doc = await _usersRef.doc(userId).get();
    final data = doc.data();
    if (data == null) return null;

    final codes = data['groupCodes'] as List? ?? [];
    return UserModel(
      id: doc.id,
      fullName: (data['fullName'] ?? '').toString().trim(),
      phone: (data['phone'] ?? '').toString(),
      groupCodes: codes
          .map((c) => c.toString().trim().toUpperCase())
          .where((c) => c.isNotEmpty)
          .toSet()
          .toList(),
    );
  }

  Future<List<GroupModel>> fetchGroups(List<String> groupCodes) async {
    final results = await Future.wait(groupCodes.map(_fetchGroup));
    final groups = results.whereType<GroupModel>().toList();
    groups.sort((a, b) => a.groupName.compareTo(b.groupName));
    return groups;
  }

  Future<GroupModel?> _fetchGroup(String code) async {
    final ref = _groupsRef.doc(code);
    final doc = await ref.get();
    final data = doc.data();
    if (data == null) return null;

    final members = await ref.collection('members').get();
    return GroupModel(
      id: (data['id'] ?? doc.id).toString(),
      groupName: (data['groupName'] ?? 'Shared Group').toString(),
      groupCode: doc.id,
      members: members.docs
          .map((m) => (m.data()['memberName'] ?? '').toString().trim())
          .where((name) => name.isNotEmpty)
          .toList(),
    );
  }

  Future<List<ExpenseModel>> fetchExpensesForGroups(
      List<GroupModel> groups) async {
    final futures = groups.map((group) async {
      final snap = await _groupsRef
          .doc(group.groupCode)
          .collection('expenses')
          .get();

      return snap.docs.map((doc) {
        final data = doc.data();
        final rawDate = (data['date'] ?? '').toString();
        final splitRaw = (data['splitAmong'] ?? '').toString();
        return ExpenseModel(
          id: (data['id'] ?? doc.id).toString(),
          groupId: (data['groupId'] ?? group.id).toString(),
          groupCode: group.groupCode,
          title: (data['title'] ?? '').toString(),
          category: (data['category'] ?? 'Other').toString(),
          amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
          paidBy: (data['paidBy'] ?? '').toString().trim(),
          splitAmong: splitRaw
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList(),
          date: _parseDate(data['date']),
          rawDate: rawDate,
        );
      }).toList();
    });

    final nested = await Future.wait(futures);
    return nested.expand((list) => list).toList();
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) {
      final text = value.trim();
      if (text.isEmpty) return null;

      final iso = DateTime.tryParse(text);
      if (iso != null) return iso;

      const patterns = [
        'dd/MM/yyyy',
        'd/M/yyyy',
        'yyyy-MM-dd',
        'dd-MM-yyyy',
        'MM/dd/yyyy',
        'MMM d, yyyy',
        'MMMM d, yyyy',
      ];
      for (final p in patterns) {
        try {
          return DateFormat(p).parseStrict(text);
        } catch (_) {}
      }
    }
    return null;
  }
}
