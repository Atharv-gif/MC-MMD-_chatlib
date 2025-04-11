import 'dart:io';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import '../models/chief_complaint.dart';

class ExcelService {
  static Future<List<ChiefComplaint>> loadComplaintsFromExcel(String path) async {
    List<ChiefComplaint> complaints = [];
    try {
      debugPrint('Attempting to load Excel file from: $path');
      final bytes = await File(path).readAsBytes();
      debugPrint('Successfully read ${bytes.lengthInBytes} bytes from the file.');
      
      final excel = Excel.decodeBytes(bytes);
      debugPrint('Excel file decoded. Number of tables/sheets: ${excel.tables.length}');
      
      if (excel.tables.isEmpty) {
        debugPrint('Error: No sheets found in the Excel file.');
        throw Exception('No sheets found in the Excel file.');
      }
      
      // Assume the first sheet is the one with complaints
      final sheetName = excel.tables.keys.first;
      final Sheet sheet = excel.tables[sheetName]!;
      debugPrint('Using sheet: "$sheetName". Number of rows: ${sheet.maxRows}');
      
      // --- Expected Column Indices (Adjust if your file is different) ---
      int idIndex = 0;      // Column A (usually)
      int nameIndex = 1;    // Column B
      int descriptionIndex = 2; // Column C
      // ------------------------------------------------------------------
      
      bool isFirstRow = true; // Skip header row
      int processedCount = 0;
      
      for (var rowIndex = 0; rowIndex < sheet.maxRows; rowIndex++) {
          final row = sheet.row(rowIndex);
          
          if (isFirstRow) {
              isFirstRow = false;
              // Optional: Log header row content
              // debugPrint('Header Row: ${row.map((cell) => cell?.value?.toString() ?? 'NULL').toList()}');
              continue;
          }
          
          if (row.isEmpty || row.length <= nameIndex || row[nameIndex] == null) {
             // debugPrint('Skipping empty or invalid row at index: $rowIndex');
             continue; // Skip rows without a valid name
          }
          
          final idCell = row.length > idIndex ? row[idIndex] : null;
          final nameCell = row[nameIndex]; // Already checked not null
          final descriptionCell = row.length > descriptionIndex ? row[descriptionIndex] : null;
          
          final id = idCell?.value?.toString().trim() ?? 'comp_${DateTime.now().millisecondsSinceEpoch}_$rowIndex';
          final name = nameCell?.value?.toString().trim() ?? '';
          final description = descriptionCell?.value?.toString().trim() ?? '';
          
          if (name.isNotEmpty) {
            complaints.add(
              ChiefComplaint(
                id: id,
                name: name,
                description: description,
              ),
            );
             processedCount++;
          } else {
             // debugPrint('Skipping row $rowIndex due to empty name after trim.');
          }
      }
      
      debugPrint('Successfully processed $processedCount complaints from sheet "$sheetName".');
      return complaints;

    } catch (e, stackTrace) {
      // Provide more specific error info
      debugPrint('Error loading/parsing Excel file at path "$path":\nError: $e\nStackTrace: $stackTrace');
      // Rethrow the error so the calling function can handle it
      throw Exception('Failed to load or parse Excel file: $e'); 
    }
  }
  
  static Future<String?> pickExcelFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xls'],
    );
    
    if (result != null && result.files.isNotEmpty) {
      return result.files.first.path;
    }
    
    return null;
  }

  // Helper method to search for complaints
  static List<ChiefComplaint> searchComplaints(
    List<ChiefComplaint> complaints,
    String query,
  ) {
    if (query.isEmpty) return complaints;
    
    final lowercaseQuery = query.toLowerCase();
    return complaints.where((complaint) {
      return complaint.name.toLowerCase().contains(lowercaseQuery) ||
          complaint.description.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }
} 