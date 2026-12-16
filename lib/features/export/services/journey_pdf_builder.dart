import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../books/models/book.dart';
import '../../goals/models/goal_status.dart';
import '../../memory_lane/models/memory_item.dart';
import '../../settings/models/app_settings.dart';
import '../../statistics/models/journey_snapshot.dart';

/// Font bytes for the keepsake (bundled, so export works offline).
class PdfFonts {
  const PdfFonts({required this.serif, required this.serifBold, required this.serifItalic, required this.sans});
  final ByteData serif;
  final ByteData serifBold;
  final ByteData serifItalic;
  final ByteData sans;
}

class ExportOptions {
  const ExportOptions({
    this.includePhotos = true,
    this.includeJournal = true,
    this.includeBooks = true,
    this.includeInProgress = true,
  });
  final bool includePhotos;
  final bool includeJournal;
  final bool includeBooks;
  final bool includeInProgress;
}

/// Builds the "Export My Journey" PDF keepsake.
class JourneyPdfBuilder {
  JourneyPdfBuilder({required this.fonts, required this.loadImage});

  final PdfFonts fonts;
  final Future<Uint8List?> Function(String name) loadImage;

  static const _ink = PdfColor.fromInt(0xFF2F2A25);
  static const _soft = PdfColor.fromInt(0xFF6B6259);
  static const _sage = PdfColor.fromInt(0xFF7D8F69);
  static const _cream = PdfColor.fromInt(0xFFF5F0E6);
  static const _beige = PdfColor.fromInt(0xFFE8DFD0);

  Future<Uint8List> build(JourneySnapshot s, AppSettings settings, ExportOptions options, DateTime now) async {
    final theme = pw.ThemeData.withFont(
      base: pw.Font.ttf(fonts.sans),
      bold: pw.Font.ttf(fonts.serifBold),
      italic: pw.Font.ttf(fonts.serifItalic),
    );
    final serif = pw.Font.ttf(fonts.serif);
    final serifBold = pw.Font.ttf(fonts.serifBold);
    final serifItalic = pw.Font.ttf(fonts.serifItalic);
    final dateFmt = DateFormat(settings.datePattern);
    final doc = pw.Document(title: '${settings.appName} keepsake', author: settings.displayName);

    final memories = MemoryItem.fromSnapshot(s, includeBooks: false).reversed.toList();
    final goals = memories.where((m) => m.kind == MemoryKind.goal).toList();
    final achievements = memories.where((m) => m.kind == MemoryKind.achievement).toList();
    final books = s.books.where((b) => b.status == ReadingStatus.finished).toList()
      ..sort((a, b) => (a.finishedAt ?? a.updatedAt).compareTo(b.finishedAt ?? b.updatedAt));
    final unfolding = s.activeGoals.where((g) => !g.isCompleted).toList();
    final reflections = s.journal.where((j) => j.body.trim().isNotEmpty).toList()
      ..sort((a, b) => a.entryDate.compareTo(b.entryDate));

    Future<List<pw.Widget>> photoRow(List<String> names) async {
      if (!options.includePhotos || names.isEmpty) return const [];
      final images = <pw.Widget>[];
      for (final name in names.take(3)) {
        final bytes = await loadImage(name);
        if (bytes == null) continue;
        try {
          images.add(
            pw.Container(
              width: 150,
              height: 110,
              margin: const pw.EdgeInsets.only(right: 8),
              child: pw.ClipRRect(
                horizontalRadius: 8,
                verticalRadius: 8,
                child: pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.cover),
              ),
            ),
          );
        } catch (_) {
          // Skip unreadable images instead of failing the export.
        }
      }
      return images.isEmpty ? const [] : [pw.SizedBox(height: 8), pw.Row(children: images)];
    }

    pw.Widget heading(String text) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 18, bottom: 10),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            text,
            style: pw.TextStyle(font: serifBold, fontSize: 20, color: _ink),
          ),
          pw.SizedBox(height: 4),
          pw.Container(width: 40, height: 2, color: _sage),
        ],
      ),
    );

    Future<pw.Widget> memoryCard(MemoryItem m) async => pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 12),
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: _cream,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: _beige),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Text(
                  m.title,
                  style: pw.TextStyle(font: serifBold, fontSize: 14, color: _ink),
                ),
              ),
              pw.Text(dateFmt.format(m.date), style: const pw.TextStyle(fontSize: 9, color: _soft)),
            ],
          ),
          if (s.category(m.categoryId) != null)
            pw.Text(s.category(m.categoryId)!.name, style: const pw.TextStyle(fontSize: 9, color: _sage)),
          if (m.subtitle.trim().isNotEmpty) ...[
            pw.SizedBox(height: 6),
            pw.Text(m.subtitle, style: const pw.TextStyle(fontSize: 10, color: _ink)),
          ],
          if (m.reflection.trim().isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Text(
              '"${m.reflection.trim()}"',
              style: pw.TextStyle(font: serifItalic, fontSize: 11, color: _soft),
            ),
          ],
          ...await photoRow(m.photos),
        ],
      ),
    );

    // Cover page
    doc.addPage(
      pw.Page(
        theme: theme,
        pageFormat: PdfPageFormat.a4,
        build: (_) => pw.Container(
          color: _cream,
          padding: const pw.EdgeInsets.all(48),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Container(width: 60, height: 3, color: _sage),
              pw.SizedBox(height: 24),
              pw.Text(
                settings.appName,
                style: pw.TextStyle(font: serifBold, fontSize: 40, color: _ink),
              ),
              pw.SizedBox(height: 12),
              pw.Text(
                settings.subtitle,
                style: pw.TextStyle(font: serifItalic, fontSize: 16, color: _soft),
              ),
              pw.SizedBox(height: 40),
              if (settings.displayName.isNotEmpty)
                pw.Text(
                  settings.displayName,
                  style: pw.TextStyle(font: serif, fontSize: 18, color: _ink),
                ),
              pw.Text(
                'A keepsake made on ${dateFmt.format(now)}',
                style: const pw.TextStyle(fontSize: 11, color: _soft),
              ),
              pw.SizedBox(height: 48),
              pw.Wrap(
                spacing: 28,
                runSpacing: 16,
                children: [
                  _stat('${goals.length}', 'things done', serifBold),
                  _stat('${achievements.length}', 'unplanned moments', serifBold),
                  _stat('${s.milestones.where((m) => m.completed).length}', 'milestones', serifBold),
                  _stat('${books.length}', 'books read', serifBold),
                  _stat('${s.journal.length}', 'journal pages', serifBold),
                ],
              ),
              pw.Spacer(),
              pw.Text(
                'This is not a scorecard. It is a record of how you lived, learned and grew.',
                style: pw.TextStyle(font: serifItalic, fontSize: 11, color: _soft),
              ),
            ],
          ),
        ),
      ),
    );

    final body = <pw.Widget>[];
    if (goals.isNotEmpty) {
      body.add(heading('Things I did'));
      for (final m in goals) {
        body.add(await memoryCard(m));
      }
    }
    if (achievements.isNotEmpty) {
      body.add(heading('Unplanned moments'));
      for (final m in achievements) {
        body.add(await memoryCard(m));
      }
    }
    if (options.includeInProgress && unfolding.isNotEmpty) {
      body.add(heading('Still unfolding'));
      body.add(
        pw.Text(
          'Goals that are still part of the story, at their own pace.',
          style: pw.TextStyle(font: serifItalic, fontSize: 10, color: _soft),
        ),
      );
      body.add(pw.SizedBox(height: 8));
      for (final g in unfolding) {
        body.add(
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 3),
            child: pw.Row(
              children: [
                pw.Expanded(child: pw.Text(g.title, style: const pw.TextStyle(fontSize: 11))),
                pw.Text(
                  '${settings.statusLabel(g.status)}${g.status == GoalStatus.inProgress ? ' · ${g.progress}%' : ''}',
                  style: const pw.TextStyle(fontSize: 9, color: _soft),
                ),
              ],
            ),
          ),
        );
      }
    }
    if (options.includeBooks && books.isNotEmpty) {
      body.add(heading('Books I read'));
      for (final b in books) {
        body.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        '${b.title}${b.author.isEmpty ? '' : ' by ${b.author}'}',
                        style: pw.TextStyle(font: serifBold, fontSize: 11),
                      ),
                    ),
                    if (b.rating > 0) pw.Text('${b.rating}/5', style: const pw.TextStyle(fontSize: 9, color: _sage)),
                  ],
                ),
                for (final q in b.quotes.take(2))
                  pw.Text(
                    '"$q"',
                    style: pw.TextStyle(font: serifItalic, fontSize: 9, color: _soft),
                  ),
              ],
            ),
          ),
        );
      }
    }
    if (options.includeJournal && reflections.isNotEmpty) {
      body.add(heading('From my journal'));
      for (final j in reflections) {
        body.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 12),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  '${dateFmt.format(j.entryDate)}${j.mood == null ? '' : ' · feeling ${j.mood!.label.toLowerCase()}'}',
                  style: const pw.TextStyle(fontSize: 9, color: _soft),
                ),
                pw.Text(j.displayTitle, style: pw.TextStyle(font: serifBold, fontSize: 12)),
                pw.SizedBox(height: 2),
                pw.Text(j.body.trim(), style: const pw.TextStyle(fontSize: 10)),
              ],
            ),
          ),
        );
      }
    }
    if (body.isEmpty) {
      body.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 40),
          child: pw.Text(
            'Your story is just beginning. Come back and export again anytime.',
            style: pw.TextStyle(font: serifItalic, fontSize: 14, color: _soft),
          ),
        ),
      );
    }

    doc.addPage(
      pw.MultiPage(
        theme: theme,
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(44, 40, 44, 40),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            '${settings.appName} · ${context.pageNumber}',
            style: const pw.TextStyle(fontSize: 8, color: _soft),
          ),
        ),
        build: (_) => body,
      ),
    );
    return doc.save();
  }

  pw.Widget _stat(String value, String label, pw.Font font) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        value,
        style: pw.TextStyle(font: font, fontSize: 28, color: _sage),
      ),
      pw.Text(label, style: const pw.TextStyle(fontSize: 10, color: _soft)),
    ],
  );
}
