import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../domain/engines/incident_hash_chain.dart';
import '../../../domain/entities/safe_home.dart';

const safeHomePdfFooter =
    'A personal record kept by the person named above, not an official complaint. '
    'General information, not legal advice.';

const safeHomeScriptNote =
    'This PDF uses a basic font. Characters it cannot show are printed as "?". '
    'The original text is kept unchanged inside Shakti, and the hashes are '
    'computed over that original text.';

/// The built-in PDF fonts cover Latin-1 only. Anything else becomes "?" so
/// that building never fails on Indian-language text.
String pdfSafe(String s) => String.fromCharCodes(
  s.runes.map((r) => r == 0x0A || (r >= 0x20 && r <= 0x7E) || (r >= 0xA0 && r <= 0xFF) ? r : 0x3F),
);

String _stamp(DateTime d) {
  final l = d.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(l.day)}-${two(l.month)}-${l.year} ${two(l.hour)}:${two(l.minute)}';
}

/// A chronology of every stored record (every revision, in chain order) with
/// its hashes and the overall chain status. Works fully offline.
Future<Uint8List> buildSafeHomePdf({
  required List<JournalRecord> records,
  required ChainReport report,
  required DateTime generatedAt,
  String name = '',
}) async {
  final doc = pw.Document(title: 'Personal record', author: name.isEmpty ? 'Personal record' : pdfSafe(name));
  final ink = PdfColor.fromInt(0xFF1E293B);
  final muted = PdfColor.fromInt(0xFF64748B);
  final bad = PdfColor.fromInt(0xFFBE123C);
  const small = pw.TextStyle(fontSize: 8);

  pw.Widget field(String k, String v) => v.trim().isEmpty
      ? pw.SizedBox()
      : pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 3),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(
                width: 90,
                child: pw.Text(k, style: pw.TextStyle(color: muted, fontSize: 10)),
              ),
              pw.Expanded(child: pw.Text(pdfSafe(v), style: const pw.TextStyle(fontSize: 10))),
            ],
          ),
        );

  pw.Widget record(JournalRecord r) {
    final e = r.entry;
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 10),
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(border: pw.Border.all(color: muted, width: 0.5)),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            e == null
                ? 'Record ${r.seq}: could not be read'
                : 'Record ${r.seq}: ${e.kind.label}${e.isEdit ? ' (edit ${e.revision - 1} of an earlier record)' : ''}',
            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: e == null ? bad : ink),
          ),
          pw.SizedBox(height: 4),
          if (e != null) ...[
            field('Happened', _stamp(e.occurredAt)),
            field('Written', r.createdAt.isEmpty ? '' : _stamp(DateTime.parse(r.createdAt))),
            field('What happened', e.description),
            field('Injuries', e.injuries),
            field('Witnesses', e.witnesses),
            field('Recordings', e.evidenceIds.join(', ')),
            field('Entry id', '${e.entryId}, version ${e.revision}'),
          ],
          pw.SizedBox(height: 4),
          pw.Text('Previous hash: ${r.prevHash}', style: small.copyWith(color: muted)),
          pw.Text('SHA-256: ${r.hash}', style: small.copyWith(color: muted)),
        ],
      ),
    );
  }

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(48, 48, 48, 40),
      theme: pw.ThemeData.withFont(base: pw.Font.helvetica(), bold: pw.Font.helveticaBold()),
      footer: (ctx) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Expanded(
            child: pw.Text(safeHomePdfFooter, style: small.copyWith(color: muted)),
          ),
          pw.SizedBox(width: 12),
          pw.Text('Page ${ctx.pageNumber} of ${ctx.pagesCount}', style: small.copyWith(color: muted)),
        ],
      ),
      build: (ctx) => [
        pw.Text(
          'Personal record of incidents',
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: ink),
        ),
        pw.SizedBox(height: 4),
        if (name.trim().isNotEmpty) pw.Text('Kept by ${pdfSafe(name.trim())}', style: const pw.TextStyle(fontSize: 11)),
        pw.Text('Exported ${_stamp(generatedAt)}', style: pw.TextStyle(fontSize: 10, color: muted)),
        pw.SizedBox(height: 10),
        pw.Container(
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(border: pw.Border.all(color: report.isValid ? muted : bad, width: 0.8)),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                report.isValid ? 'Integrity check: passed' : 'Integrity check: FAILED',
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: report.isValid ? ink : bad),
              ),
              pw.Text(report.summary, style: const pw.TextStyle(fontSize: 10)),
              pw.SizedBox(height: 4),
              pw.Text(
                'Each record carries SHA-256(previous hash + record + time written). Edits are added as new '
                'records; nothing is overwritten. Changing, removing or reordering a record breaks the chain '
                'from that point. This shows whether records were changed after they were written. It does '
                'not prove when or by whom they were written.',
                style: small.copyWith(color: muted),
              ),
              pw.SizedBox(height: 2),
              pw.Text('Latest hash: ${IncidentHashChain.head(records)}', style: small.copyWith(color: muted)),
            ],
          ),
        ),
        pw.SizedBox(height: 12),
        if (records.isEmpty) pw.Text('No entries.', style: const pw.TextStyle(fontSize: 11)),
        for (final r in records) record(r),
        pw.SizedBox(height: 8),
        pw.Text(safeHomeScriptNote, style: small.copyWith(color: muted)),
      ],
    ),
  );
  return doc.save();
}
