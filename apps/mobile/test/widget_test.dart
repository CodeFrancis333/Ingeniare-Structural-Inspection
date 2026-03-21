import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:inspection_app/app/app.dart';
import 'package:inspection_app/core/providers.dart';
import 'package:inspection_app/features/projects/data/in_memory_project_repository.dart';
import 'package:inspection_app/features/projects/domain/project.dart';

void main() {
  testWidgets('App loads projects screen', (WidgetTester tester) async {
    final repo = InMemoryProjectRepository(
      seed: <Project>[
        Project(
          id: 'p1',
          name: 'Municipal Hall Inspection',
          location: 'San Isidro',
          client: 'LGU',
          structureType: 'RC Building',
          units: 'Metric',
          createdAt: DateTime(2026, 3, 10, 9),
          updatedAt: DateTime(2026, 3, 15, 11, 15),
          activeLevelId: null,
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectRepositoryProvider.overrideWithValue(repo),
        ],
        child: const InspectionApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Projects'), findsAtLeastNWidgets(1));
    expect(find.text('New Project'), findsOneWidget);
  });
}
