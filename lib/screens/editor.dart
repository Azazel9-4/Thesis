import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:path_provider/path_provider.dart';
import 'package:thesis_system_v3/utils/docx_generator.dart';


class TextEditorScreen extends StatefulWidget {
  final String initialText;
  const TextEditorScreen({super.key, required this.initialText});

  @override
  State<TextEditorScreen> createState() => _TextEditorScreenState();
}

class _TextEditorScreenState extends State<TextEditorScreen> {
  late quill.QuillController _controller;
  bool _printView = false;
  String _pageSize = "A4";

  
  @override
  void initState() {
    super.initState();
    final doc = quill.Document()..insert(0, widget.initialText);
    _controller = quill.QuillController(
      document: doc,
      selection: const TextSelection.collapsed(offset: 0),
    );
  }

  // Approximate logical page height
  double _getPageHeight() {
    switch (_pageSize) {
      case "A4":
        return 842;
      case "Long":
        return 936;
      case "Short Coupon":
        return 612;
      default:
        return 842;
    }
  }

  // For PDF page splitting
  int _getLinesPerPage() {
    switch (_pageSize) {
      case "A4":
        return 50;
      case "Long":
        return 60;
      case "Short Coupon":
        return 35;
      default:
        return 50;
    }
  }

  List<List<String>> _paginateText(String text, int linesPerPage) {
    final lines = text.split('\n');
    final pages = <List<String>>[];

    for (var i = 0; i < lines.length; i += linesPerPage) {
      pages.add(lines.sublist(i, (i + linesPerPage).clamp(0, lines.length)));
    }

    return pages;
  }

  PdfPageFormat _getPageFormat() {
    if (_pageSize == "A4") return PdfPageFormat.a4;
    if (_pageSize == "Long") {
      return PdfPageFormat(8.5 * PdfPageFormat.inch, 13 * PdfPageFormat.inch);
    }
    return PdfPageFormat(8.5 * PdfPageFormat.inch, 5.5 * PdfPageFormat.inch);
  }

  Future<void> _saveAsPDF() async {
    final pdf = pw.Document();

    final pageFormat = _getPageFormat();
    final text = _controller.document.toPlainText();
    final linesPerPage = _getLinesPerPage();
    final pages = _paginateText(text, linesPerPage);

    for (var pageLines in pages) {
      pdf.addPage(
        pw.Page(
          pageFormat: pageFormat,
          margin: const pw.EdgeInsets.all(40),
          build: (context) {
            return pw.ListView.builder(
              itemCount: pageLines.length,
              itemBuilder: (context, index) {
                return pw.Text(
                  pageLines[index],
                  style: const pw.TextStyle(fontSize: 12),
                );
              },
            );
          },
        ),
      );
    }

    final dir = await getApplicationDocumentsDirectory();
    final file = File("${dir.path}/document_${DateTime.now().millisecondsSinceEpoch}.pdf");
    await file.writeAsBytes(await pdf.save());

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Saved PDF at: ${file.path}")),
    );
  }

  Future<void> _saveAsDocx() async {
    final content = _controller.document.toPlainText();
    try {
      final file = await generateDocx(text: content);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Saved DOCX at: ${file.path}")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error saving DOCX: $e")),
      );
    }
  }

Widget _buildPrintView() {
  final pageHeight = _getPageHeight();
  final text = _controller.document.toPlainText();

  // Estimate lines per page
  final lineHeight = 18.0;
  final linesPerPage = (pageHeight / lineHeight).floor();
  final lines = text.split('\n');
  final pages = <List<String>>[];

  for (int i = 0; i < lines.length; i += linesPerPage) {
    final end = (i + linesPerPage).clamp(0, lines.length);
    pages.add(lines.sublist(i, end));
  }

  if (pages.isEmpty) pages.add([]);

  return SingleChildScrollView(
    child: Container(
      color: const Color(0xFFBFBFBF), // light gray background like MS Word
      alignment: Alignment.topCenter,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 5), // top/bottom page space
      child: Column(
        children: List.generate(pages.length, (pageIndex) {
          return Container(
            width: 600, // page width
            height: pageHeight,
            margin: const EdgeInsets.only(bottom: 40), // space between pages
            padding: const EdgeInsets.symmetric(
              vertical: 50, // top & bottom margin like MS Word
              horizontal: 30, // left & right margin
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: quill.QuillEditor.basic(
              controller: _controller,
              focusNode: FocusNode(),
              config: const quill.QuillEditorConfig(
                checkBoxReadOnly: false,
                expands: false,
                customStyles: quill.DefaultStyles(
                  paragraph: quill.DefaultTextBlockStyle(
                    TextStyle(color: Colors.black, fontSize: 12),
                    quill.HorizontalSpacing(0, 0),
                    quill.VerticalSpacing(0, 0),
                    quill.VerticalSpacing(0, 0),
                    null,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Word-like Editor"),
        actions: [
          DropdownButton<String>(
            value: _pageSize,
            items: ["A4", "Long", "Short Coupon"].map((s) {
              return DropdownMenuItem(value: s, child: Text(s));
            }).toList(),
            onChanged: (v) => setState(() => _pageSize = v!),
          ),
          IconButton(
            icon: Icon(_printView ? Icons.phone_android : Icons.print),
            onPressed: () => setState(() => _printView = !_printView),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.picture_as_pdf),
                tooltip: "Save as PDF",
                onPressed: _saveAsPDF,
              ),
              IconButton(
                icon: const Icon(Icons.description),
                tooltip: "Save as DOCX",
                onPressed: _saveAsDocx,
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          quill.QuillSimpleToolbar(
            controller: _controller,
            config: const quill.QuillSimpleToolbarConfig(
              multiRowsDisplay: false,
              showAlignmentButtons: true,
              showBoldButton: true,
              showItalicButton: true,
              showUnderLineButton: true,
              showColorButton: true,
              showBackgroundColorButton: true,
              showFontFamily: true,
              showFontSize: true,
            ),
          ),
          Expanded(
            child: Container(
              color: Colors.black,
              alignment: Alignment.topCenter,
              child: _printView
                  ? _buildPrintView()
                  : quill.QuillEditor.basic(
                      controller: _controller,
                      focusNode: FocusNode(),
                      config: const quill.QuillEditorConfig(
                        checkBoxReadOnly: false,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
