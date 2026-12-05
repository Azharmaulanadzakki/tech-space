import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../domain/usecases/admin/export_grades_usecase.dart';

/// Membuat file .xlsx tanpa dependensi berat. Isinya satu sheet
/// dengan header tebal dan kolom yang sudah diatur lebarnya.
Uint8List buildGradeExcel(GradeExportData data) {
  final rows = <List<String>>[
    [
      'No',
      'Course',
      'Nama',
      'Email',
      'Progress (%)',
      'Pre-Test',
      'Post-Test',
      'Game',
      'Status',
    ],
    for (var i = 0; i < data.rows.length; i++)
      [
        '${i + 1}',
        data.rows[i].courseTitle,
        data.rows[i].studentName,
        data.rows[i].email,
        '${data.rows[i].progressPercent}',
        _score(data.rows[i].preTest),
        _score(data.rows[i].postTest),
        _score(data.rows[i].gameScore),
        data.rows[i].status,
      ],
  ];

  final sheet = StringBuffer()
    ..write(
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<dimension ref="A1:I${rows.length}"/>'
      '<sheetViews><sheetView workbookViewId="0">'
      '<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/>'
      '</sheetView></sheetViews>'
      '<sheetFormatPr defaultRowHeight="15"/>'
      '<cols>'
      '<col min="1" max="1" width="6" customWidth="1"/>'
      '<col min="2" max="2" width="28" customWidth="1"/>'
      '<col min="3" max="3" width="26" customWidth="1"/>'
      '<col min="4" max="4" width="30" customWidth="1"/>'
      '<col min="5" max="5" width="14" customWidth="1"/>'
      '<col min="6" max="6" width="11" customWidth="1"/>'
      '<col min="7" max="7" width="12" customWidth="1"/>'
      '<col min="8" max="8" width="10" customWidth="1"/>'
      '<col min="9" max="9" width="14" customWidth="1"/>'
      '</cols>'
      '<sheetData>',
    );

  for (var r = 0; r < rows.length; r++) {
    final rowNumber = r + 1;
    final isHeader = r == 0;
    sheet.write('<row r="$rowNumber">');
    for (var c = 0; c < rows[r].length; c++) {
      final ref = '${_columnLetter(c)}$rowNumber';
      final value = rows[r][c];
      final style = isHeader ? ' s="1"' : '';
      if (!isHeader && c >= 4 && c <= 7 && _isNumber(value)) {
        sheet.write('<c r="$ref"$style><v>$value</v></c>');
      } else {
        sheet.write(
          '<c r="$ref"$style t="inlineStr"><is><t xml:space="preserve">'
          '${_xml(value)}</t></is></c>',
        );
      }
    }
    sheet.write('</row>');
  }
  sheet.write('</sheetData></worksheet>');

  final archive = Archive()
    ..add(ArchiveFile.string('[Content_Types].xml', _contentTypes))
    ..add(ArchiveFile.string('_rels/.rels', _rootRels))
    ..add(ArchiveFile.string('xl/workbook.xml', _workbook))
    ..add(ArchiveFile.string('xl/_rels/workbook.xml.rels', _workbookRels))
    ..add(ArchiveFile.string('xl/styles.xml', _styles))
    ..add(ArchiveFile.string('xl/worksheets/sheet1.xml', sheet.toString()));

  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}

Future<Uint8List> buildGradePdf(GradeExportData data) async {
  final doc = pw.Document(title: data.title);
  final generated = _dateTime(data.generatedAt);

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(24),
      header: (context) => pw.Container(
        alignment: pw.Alignment.centerRight,
        margin: const pw.EdgeInsets.only(bottom: 8),
        child: pw.Text(
          data.title,
          style: pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ),
      footer: (context) => pw.Container(
        alignment: pw.Alignment.centerRight,
        margin: const pw.EdgeInsets.only(top: 8),
        child: pw.Text(
          'Halaman ${context.pageNumber} dari ${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ),
      build: (context) => [
        pw.Text(
          data.title,
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Dicetak: $generated',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 14),
        pw.TableHelper.fromTextArray(
          context: context,
          headers: const [
            'No',
            'Course',
            'Nama',
            'Email',
            'Progress (%)',
            'Pre-Test',
            'Post-Test',
            'Game',
            'Status',
          ],
          data: [
            for (var i = 0; i < data.rows.length; i++)
              [
                '${i + 1}',
                data.rows[i].courseTitle,
                data.rows[i].studentName,
                data.rows[i].email,
                '${data.rows[i].progressPercent}',
                _score(data.rows[i].preTest),
                _score(data.rows[i].postTest),
                _score(data.rows[i].gameScore),
                data.rows[i].status,
              ],
          ],
          headerStyle: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
          ),
          cellStyle: const pw.TextStyle(fontSize: 8),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
          cellAlignment: pw.Alignment.centerLeft,
          headerAlignment: pw.Alignment.centerLeft,
          columnWidths: const {
            0: pw.FixedColumnWidth(24),
            1: pw.FlexColumnWidth(2.2),
            2: pw.FlexColumnWidth(1.8),
            3: pw.FlexColumnWidth(2.4),
            4: pw.FixedColumnWidth(54),
            5: pw.FixedColumnWidth(46),
            6: pw.FixedColumnWidth(48),
            7: pw.FixedColumnWidth(38),
            8: pw.FixedColumnWidth(50),
          },
        ),
      ],
    ),
  );

  return doc.save();
}

Future<void> shareGradeFile({
  required Uint8List bytes,
  required String fileName,
  required String mimeType,
  required String subject,
}) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, name: fileName, mimeType: mimeType)],
      fileNameOverrides: [fileName],
      subject: subject,
      text: subject,
    ),
  );
}

String _score(double? value) {
  if (value == null) return '-';
  return value == value.roundToDouble()
      ? '${value.round()}'
      : value.toStringAsFixed(1);
}

bool _isNumber(String value) => value != '-' && double.tryParse(value) != null;

String _columnLetter(int index) {
  var value = index + 1;
  final buffer = StringBuffer();
  while (value > 0) {
    final remainder = (value - 1) % 26;
    buffer.write(String.fromCharCode(65 + remainder));
    value = (value - 1) ~/ 26;
  }
  return buffer.toString().split('').reversed.join();
}

String _xml(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

String _dateTime(DateTime value) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${value.day}/${value.month}/${value.year} '
      '${two(value.hour)}:${two(value.minute)}';
}

const _contentTypes =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
    '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
    '<Default Extension="xml" ContentType="application/xml"/>'
    '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
    '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
    '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
    '</Types>';

const _rootRels =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
    '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
    '</Relationships>';

const _workbook =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
    '<sheets><sheet name="Nilai" sheetId="1" r:id="rId1"/></sheets>'
    '</workbook>';

const _workbookRels =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
    '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
    '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
    '</Relationships>';

const _styles =
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
    '<fonts count="2">'
    '<font><sz val="11"/><name val="Calibri"/></font>'
    '<font><b/><sz val="11"/><name val="Calibri"/></font>'
    '</fonts>'
    '<fills count="2">'
    '<fill><patternFill patternType="none"/></fill>'
    '<fill><patternFill patternType="gray125"/></fill>'
    '</fills>'
    '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
    '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
    '<cellXfs count="2">'
    '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
    '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>'
    '</cellXfs>'
    '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
    '</styleSheet>';
