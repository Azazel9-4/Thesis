import 'dart:io';
import 'package:docx_template/docx_template.dart';
import 'package:path_provider/path_provider.dart';


Future<File> generateDocx({
  required String text,
  String filename = "document.docx",
}) async {
  // Create an empty template (we won’t use placeholders here)
  final docx = await DocxTemplate.fromBytes([]);

  // Add content
  final content = Content();
  content.add(TextContent("body", text));

  // Generate file
  final fileBytes = await docx.generate(content);
  if (fileBytes == null) {
    throw Exception("Failed to generate DOCX");
  }

  // Save to temporary directory
  final dir = await getTemporaryDirectory();
  final file = File("${dir.path}/$filename");
  await file.writeAsBytes(fileBytes);

  return file;
}
