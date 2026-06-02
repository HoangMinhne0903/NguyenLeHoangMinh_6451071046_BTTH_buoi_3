import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ui_profile/file_picker_service.dart';
import 'package:ui_profile/main.dart';
import 'package:ui_profile/profile_store.dart';

void main() {
  testWidgets('profile screen expands work section', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MyApp(
        store: MemoryProfileStore(),
        resumePickerService: const MemoryResumePickerService(null),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nguyễn Lê Hoàng Minh'), findsOneWidget);
    expect(find.text('Amazon Inc'), findsNothing);

    await tester.tap(find.byKey(const Key('section-work')));
    await tester.pumpAndSettle();

    expect(find.text('Amazon Inc'), findsOneWidget);
  });

  testWidgets('resume section can add a picked file', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MyApp(
        store: MemoryProfileStore(
          ProfileData.defaults().copyWith(resumes: const []),
        ),
        resumePickerService: const MemoryResumePickerService(
          ResumeFileData(
            fileName: 'bang-cap.pdf',
            filePath: 'C:/docs/bang-cap.pdf',
            sizeBytes: 2048,
            addedAtIso: '2026-06-02T08:21:00.000',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('section-resume')));
    await tester.tap(find.byKey(const Key('section-resume')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('add-resume')));
    await tester.tap(find.byKey(const Key('add-resume')));
    await tester.pumpAndSettle();

    expect(find.text('bang-cap.pdf'), findsOneWidget);
  });
}
