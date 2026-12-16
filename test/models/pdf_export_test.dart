import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:thirty_before_thirty/core/constants/app_constants.dart';
import 'package:thirty_before_thirty/features/export/services/journey_pdf_builder.dart';
import 'package:thirty_before_thirty/features/goals/models/goal.dart';
import 'package:thirty_before_thirty/features/goals/models/goal_status.dart';
import 'package:thirty_before_thirty/features/journal/models/journal_entry.dart';
import 'package:thirty_before_thirty/features/settings/models/app_settings.dart';
import 'package:thirty_before_thirty/features/statistics/models/journey_snapshot.dart';

ByteData _font(String name) => ByteData.sublistView(File('assets/fonts/$name').readAsBytesSync());

void main() {
  test('builds a valid PDF keepsake offline with bundled fonts', () async {
    final t = DateTime(2026, 1, 1);
    final builder = JourneyPdfBuilder(
      fonts: PdfFonts(
        serif: _font('Lora-Regular.ttf'),
        serifBold: _font('Lora-SemiBold.ttf'),
        serifItalic: _font('Lora-Italic.ttf'),
        sans: _font('NunitoSans-Regular.ttf'),
      ),
      loadImage: (_) async => null,
    );
    final snapshot = JourneySnapshot(
      goals: [
        Goal(
          id: 'g',
          title: 'Learn to surf in La Union',
          status: GoalStatus.completed,
          completedAt: DateTime(2026, 4, 1),
          reflection: 'Falling is part of it.',
          createdAt: t,
          updatedAt: t,
        ),
        Goal(id: 'g2', title: 'Write a short story', status: GoalStatus.inProgress, progress: 40, createdAt: t, updatedAt: t),
      ],
      journal: [JournalEntry(id: 'j', body: 'Salamat sa lahat — grateful today.', mood: Mood.good, entryDate: t, createdAt: t, updatedAt: t)],
    );
    final bytes = await builder.build(snapshot, const AppSettings(displayName: 'Ada'), const ExportOptions(), t);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(2000));
  });
}
