import 'package:flutter_test/flutter_test.dart';
import 'package:ip_clinic/core/research/research_client.dart';
import 'package:ip_clinic/features/checklist/filing_checklist.dart';
import 'package:ip_clinic/features/intake/idea_models.dart';

void main() {
  test('empty idea produces eight actionable file checklist items', () {
    final checklist = FilingChecklist.evaluate(
      idea: IdeaInput(),
      retrievedPapers: const [],
    );
    expect(checklist.items, hasLength(8));
    expect(
      checklist.completeCount,
      1,
    ); // The intake explicitly says no disclosure.
    expect(checklist.items.first.status, FileItemStatus.missing);
    expect(
      checklist.items
          .firstWhere((item) => item.id == 'inventors_collaborators')
          .status,
      FileItemStatus.needsAttention,
    );
  });

  test('filled data maps all eight items to complete', () {
    final checklist = FilingChecklist.evaluate(
      idea: IdeaInput(
        problem: 'A problem',
        solution: 'A solution',
        distinguishingFeatures: 'Passive sensing with no battery.',
        alreadyPublic: 'partly',
        disclosureDates: 'Poster shown on 2026-03-02.',
        coInventorsAndCollaborators: 'A. Student and B. Student.',
        ownershipNotes: 'College project; sponsor agreement reviewed.',
        evidenceAndTests: 'Bench notes and calibration readings attached.',
        searchesDone: 'Google Patents and OpenAlex, 2026-02-10.',
        softwareAndDatasetLicences: 'No external software or data used.',
      ),
      retrievedPapers: const [],
    );
    expect(checklist.completeCount, 8);
    expect(checklist.completion, 1);
    expect(
      checklist.items.every((item) => item.status == FileItemStatus.complete),
      isTrue,
    );
  });

  test('partial disclosures, ownership, evidence and search records need attention', () {
    final checklist = FilingChecklist.evaluate(
      idea: IdeaInput(
        solution: 'A solution',
        alreadyPublic: 'partly',
        applicantAndSupervisor: 'Student and supervisor',
        knownCloseWork: 'A related paper title',
      ),
      retrievedPapers: const [
        PaperRecord(
          title: 'A paper',
          year: 2025,
          authors: [],
          venue: '',
          doi: '',
          url: '',
        ),
      ],
    );
    final byId = {for (final item in checklist.items) item.id: item.status};
    expect(byId['distinguishing_features'], FileItemStatus.needsAttention);
    expect(byId['disclosures'], FileItemStatus.needsAttention);
    expect(byId['ownership'], FileItemStatus.needsAttention);
    expect(byId['evidence'], FileItemStatus.missing);
    expect(byId['searches'], FileItemStatus.needsAttention);
  });

  test('idea fields added by checklist edits survive serialization', () {
    final original = IdeaInput(
      distinguishingFeatures: 'Feature notes',
      ownershipNotes: 'Ownership details',
      evidenceAndTests: 'Test notes',
      searchesDone: 'Search notes',
    );
    final restored = IdeaInput.fromJson(original.toJson());
    expect(restored.distinguishingFeatures, original.distinguishingFeatures);
    expect(restored.ownershipNotes, original.ownershipNotes);
    expect(restored.evidenceAndTests, original.evidenceAndTests);
    expect(restored.searchesDone, original.searchesDone);
  });
}
