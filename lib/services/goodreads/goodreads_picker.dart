import 'package:file_picker/file_picker.dart';
import 'goodreads_import_controller.dart';

/// Opens the file picker and hands the file to the import controller.
/// Returns false if the user cancelled.
Future<bool> pickGoodreadsCsv() async {
  // FileType.any on purpose: if someone picks an .xlsx we show the proper
  // "unsupported file" screen instead of silently hiding the file.
  final result = await FilePicker.pickFiles(type: FileType.any);
  final f = result?.files.single;
  if (f == null || f.path == null) return false;
  await GoodreadsImportController.instance.selectFile(f.path!, f.name, f.size);
  return true;
}
