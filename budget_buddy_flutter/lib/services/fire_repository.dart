import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/expense_models.dart';

class FirestoreInsightsRepository {
  final FirebaseFirestore _firestore;

  FirestoreInsightsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  late final _groupsRef = _firestore.collection('groups');


  Future<List<GroupModel>> fetchGroups({List<String>? groupCodes}) async {
    final snapshot = await _groupsRef.get();
    final filterCodes = groupCodes
        ?.map((c) => c.trim().toUpperCase())
        .where((c) => c.isNotEmpty)
        .toSet();

    final groups = snapshot.docs.map((doc) {
      final data = doc.data();
      final code = (data['groupCode'] ?? doc.id).toString();
      return GroupModel(
        id: (data['id'] ?? doc.id).toString(),
        groupName: (data['groupName'] ?? 'Shared Group').toString(),
        groupCode: code,
      );
    }).where((group) {
      if (filterCodes == null || filterCodes.isEmpty) return true;
      return filterCodes.contains(group.groupCode.toUpperCase());
    }).toList();

    groups.sort((a, b) => a.groupName.compareTo(b.groupName));
    return groups;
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
          paidBy: (data['paidBy'] ?? '').toString(),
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
