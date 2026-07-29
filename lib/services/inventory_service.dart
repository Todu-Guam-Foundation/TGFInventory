import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';

class InventoryService {
  static const String inventoryTable = "TGF Inventory Database";
  static const String bulletinTable = "TGF Inventory Database: Bulletin Board";

  Uri _getUri([String? tableName]) {
    final targetTable = tableName ?? inventoryTable;
    return Uri.parse('${AppConfig.baseUrl}/$targetTable/Action');
  }

  Map<String, String> _getHeaders() {
    return {
      'Content-Type': 'application/json',
      'ApplicationAccessKey': AppConfig.appsheetAccessKey,
    };
  }

  // Fetch unique item names for autocomplete
  Future<List<String>> fetchItemNames(String query) async {
    final trimmed = query.trim();

    try {
      final Map<String, dynamic> requestBody = {
        "Action": "Find",
        "Properties": {"Locale": "en-US"},
      };

      if (trimmed.isNotEmpty) {
        requestBody["Selector"] = "Filter($inventoryTable, CONTAINS([Item], \"$trimmed\"))";
      } else {
        requestBody["Rows"] = [];
      }

      final response = await http.post(
        _getUri(inventoryTable),
        headers: _getHeaders(),
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 200 && response.body.isNotEmpty) {
        final dynamic decoded = jsonDecode(response.body);
        if (decoded is List) {
          final Set<String> uniqueNames = {};
          for (var item in decoded) {
            final name = item['Item']?.toString() ?? '';
            if (name.isNotEmpty) uniqueNames.add(name);
          }
          return uniqueNames.toList();
        }
      }
    } catch (e) {
      debugPrint('Error fetching item names: $e');
    }
    return [];
  }

  // Fetch unique user names for autocomplete
  Future<List<String>> fetchUserNames(String query) async {
    try {
      final logs = await readAllLogs();
      final Set<String> uniqueUsers = {};

      for (var log in logs) {
        final userName = log['User']?.toString().trim() ?? '';
        if (userName.isNotEmpty) {
          uniqueUsers.add(userName);
        }
      }

      if (query.trim().isEmpty) {
        return uniqueUsers.toList();
      }

      final lowerQuery = query.toLowerCase();
      return uniqueUsers
          .where((user) => user.toLowerCase().contains(lowerQuery))
          .toList();
    } catch (e) {
      debugPrint('Error fetching user names: $e');
      return [];
    }
  }

  // Fetch by batches of 20 items according to the highest index number
  Future<List<Map<String, dynamic>>> fetchLogsBatch({
    int? lastIndex,
    int limit = 20,
  }) async {
    try {
      final response = await http.post(
        _getUri(inventoryTable),
        headers: _getHeaders(),
        body: jsonEncode({
          "Action": "Find",
          "Properties": {
            "Locale": "en-US",
          },
          "Rows": []
        }),
      );

      if (response.statusCode == 200 && response.body.isNotEmpty) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          final List<Map<String, dynamic>> allRows =
          List<Map<String, dynamic>>.from(decoded);

          allRows.sort((a, b) { // O(1) checks if value is -1, 0, or 1
            final int indexA = a['Index'] is int
                ? a['Index']
                : int.tryParse(a['Index']?.toString() ?? '0') ?? 0;
            final int indexB = b['Index'] is int
                ? b['Index']
                : int.tryParse(b['Index']?.toString() ?? '0') ?? 0;
            return indexB.compareTo(indexA); // O(NlogN) worse case scenario
          });

          final filteredRows = lastIndex == null
              ? allRows
              : allRows.where((row) {
            final int idx = row['Index'] is int
                ? row['Index']
                : int.tryParse(row['Index']?.toString() ?? '0') ?? 0;
            return idx < lastIndex;
          }).toList();

          return filteredRows.take(limit).toList();
        }
      } else {
        debugPrint('AppSheet API Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      debugPrint('Error fetching history batch: $e');
    }

    return [];
  }

  // Create new stock item
  Future<bool> createStockLog({
    required String item,
    required int quantity,
    required String user,
    required String comment,
  }) async {
    final logs = await readAllLogs();

    int maxIndex = 0;
    for (var log in logs) {
      final rawIndex = log['Index'];
      final int idx = rawIndex is int
          ? rawIndex
          : int.tryParse(rawIndex?.toString() ?? '0') ?? 0;
      if (idx > maxIndex) {
        maxIndex = idx;
      }
    }

    final int newIndex = maxIndex + 1;

    final body = jsonEncode({
      "Action": "Add",
      "Properties": {"Locale": "en-US"},
      "Rows": [
        {
          "Index": newIndex,
          "Item": item,
          "Quantity": quantity,
          "User": user,
          "Comment": comment,
        }
      ]
    });

    final response = await http.post(
      _getUri(inventoryTable),
      headers: _getHeaders(),
      body: body,
    );

    return response.statusCode == 200;
  }

  Future<List<Map<String, dynamic>>> readAllLogs() async {
    final body = jsonEncode({
      "Action": "Find",
      "Properties": {"Locale": "en-US"},
      "Rows": []
    });

    final response = await http.post(
      _getUri(inventoryTable),
      headers: _getHeaders(),
      body: body,
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      return List<Map<String, dynamic>>.from(decoded);
    }

    throw Exception("Failed to fetch records: ${response.statusCode}");
  }

  Future<bool> updateStockLog({
    required String logId,
    required String item,
    required int quantity,
    required String user,
    required String comment,
  }) async {
    final body = jsonEncode({
      "Action": "Edit",
      "Properties": {"Locale": "en-US"},
      "Rows": [
        {
          "LogID": logId,
          "Item": item,
          "Quantity": quantity,
          "User": user,
          "Comment": comment,
        }
      ]
    });

    final response = await http.post(
      _getUri(inventoryTable),
      headers: _getHeaders(),
      body: body,
    );

    return response.statusCode == 200;
  }

  // Remove product log entirely from database, no reindexing required
  Future<bool> deleteProduct(String productName) async {
    try {
      final allLogs = await readAllLogs();
      final targetNameLower = productName.trim().toLowerCase();

      final List<Map<String, dynamic>> rowsToDelete = allLogs
          .where((row) => (row['Item'] ?? '').toString().trim().toLowerCase() == targetNameLower)
          .map((row) => {
        if (row.containsKey('Row ID')) 'Row ID': row['Row ID'],
        if (row.containsKey('LogID')) 'LogID': row['LogID'],
      })
          .toList();

      if (rowsToDelete.isEmpty) return true;

      final response = await http.post(
        _getUri(inventoryTable),
        headers: _getHeaders(),
        body: jsonEncode({
          "Action": "Delete",
          "Properties": {"Locale": "en-US"},
          "Rows": rowsToDelete,
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      debugPrint("Error deleting product: $e");
      return false;
    }
  }

  Future<int> getItemStockCount(String itemName) async {
    final allLogs = await readAllLogs();

    int total = 0;

    for (var row in allLogs) {
      if ((row["Item"] ?? row["name"]) == itemName) {
        final qty = row["Quantity"];
        total += qty is int ? qty : int.tryParse(qty.toString()) ?? 0;
      }
    }

    return total;
  }

  // Fetches pre-calculated totals from AppSheet Virtual Column (TotalStock)
  Future<List<Map<String, dynamic>>> getAggregatedInventory() async {
    try {
      final response = await http.post(
        _getUri(inventoryTable),
        headers: _getHeaders(),
        body: jsonEncode({
          "Action": "Find",
          "Properties": {
            "Locale": "en-US",
          },
          "Rows": []
        }),
      );

      if (response.statusCode == 200 && response.body.isNotEmpty) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          final List<Map<String, dynamic>> rawRows =
          List<Map<String, dynamic>>.from(decoded);

          final Map<String, Map<String, dynamic>> uniqueProducts = {};

          for (var row in rawRows) {
            final itemName = (row['Item'] ?? '').toString().trim();
            if (itemName.isNotEmpty) {
              final key = itemName.toLowerCase();

              final qtyRaw = row['Quantity'];
              final int qty = qtyRaw is int
                  ? qtyRaw
                  : int.tryParse(qtyRaw?.toString() ?? '0') ?? 0;

              if (uniqueProducts.containsKey(key)) {
                uniqueProducts[key]!['Quantity'] = (uniqueProducts[key]!['Quantity'] as int) + qty;
              } else {
                uniqueProducts[key] = Map<String, dynamic>.from(row);
                uniqueProducts[key]!['Quantity'] = qty;
              }
            }
          }
          return uniqueProducts.values.toList();
        }
      }
    } catch (e) {
      debugPrint('Error fetching aggregated inventory: $e');
    }
    return [];
  }

  // ==========================
  // Bulletin Board Methods
  // ==========================

  Future<bool> createBulletinPost({required String user, required String comment}) async {
    final body = jsonEncode({
      "Action": "Add",
      "Properties": {"Locale": "en-US"},
      "Rows": [
        {
          "LogID": DateTime.now().millisecondsSinceEpoch.toString(),
          "User": user,
          "Comment": comment,
          "Timestamp": DateTime.now().toIso8601String(),
        }
      ]
    });

    final response = await http.post(
      _getUri(bulletinTable),
      headers: _getHeaders(),
      body: body,
    );

    return response.statusCode == 200 || response.statusCode == 201;
  }

  Future<List<Map<String, dynamic>>> readAllBulletinPosts() async {
    final body = jsonEncode({
      "Action": "Find",
      "Properties": {"Locale": "en-US"},
      "Rows": []
    });

    final response = await http.post(
      _getUri(bulletinTable),
      headers: _getHeaders(),
      body: body,
    );

    if (response.statusCode == 200 && response.body.isNotEmpty) {
      final decoded = jsonDecode(response.body);
      if (decoded is List) {
        return List<Map<String, dynamic>>.from(decoded);
      }
    }

    return [];
  }

  Future<bool> deleteBulletinPost(Map<String, dynamic> postRow) async {
    final keyVal = postRow['LogID'] ??
        postRow['ID'] ??
        postRow['id'] ??
        postRow['Row ID'] ??
        postRow['_RowNumber'] ??
        postRow.values.first;

    final keyName = postRow.containsKey('LogID') ? 'LogID' :
    postRow.containsKey('ID') ? 'ID' :
    postRow.containsKey('id') ? 'id' :
    postRow.containsKey('Row ID') ? 'Row ID' :
    postRow.containsKey('_RowNumber') ? '_RowNumber' : 'LogID';

    final body = jsonEncode({
      "Action": "Delete",
      "Properties": {"Locale": "en-US"},
      "Rows": [
        {
          keyName: keyVal,
        }
      ]
    });

    final response = await http.post(
      _getUri(bulletinTable),
      headers: _getHeaders(),
      body: body,
    );

    return response.statusCode == 200;
  }
}