import '../intake/idea_models.dart';
import '../../core/research/research_client.dart';

enum FileItemStatus { complete, missing, needsAttention }

extension FileItemStatusLabel on FileItemStatus {
  String get label => switch (this) {
    FileItemStatus.complete => 'Complete',
    FileItemStatus.missing => 'Missing',
    FileItemStatus.needsAttention => 'Needs attention',
  };
}

class FilingChecklistItem {
  const FilingChecklistItem({
    required this.id,
    required this.title,
    required this.detail,
    required this.status,
  });

  final String id;
  final String title;
  final String detail;
  final FileItemStatus status;
}

class FilingChecklist {
  const FilingChecklist(this.items);

  final List<FilingChecklistItem> items;

  int get completeCount =>
      items.where((item) => item.status == FileItemStatus.complete).length;

  double get completion => items.isEmpty ? 0 : completeCount / items.length;

  static FilingChecklist evaluate({
    required IdeaInput idea,
    required List<PaperRecord> retrievedPapers,
  }) {
    final hasProblemSolution =
        idea.problem.trim().isNotEmpty && idea.solution.trim().isNotEmpty;
    final hasFeatures = idea.distinguishingFeatures.trim().isNotEmpty;
    final disclosuresComplete =
        idea.alreadyPublic == 'no' ||
        ((idea.alreadyPublic == 'yes' || idea.alreadyPublic == 'partly') &&
            idea.disclosureDates.trim().isNotEmpty);
    final collaborators = idea.coInventorsAndCollaborators.trim();
    final hasOwnership = idea.ownershipNotes.trim().isNotEmpty;
    final hasEvidence = idea.evidenceAndTests.trim().isNotEmpty;
    final hasSearches = idea.searchesDone.trim().isNotEmpty;
    final hasLicences = idea.softwareAndDatasetLicences.trim().isNotEmpty;

    return FilingChecklist([
      FilingChecklistItem(
        id: 'problem_solution',
        title: 'Problem and solution',
        status: hasProblemSolution
            ? FileItemStatus.complete
            : FileItemStatus.missing,
        detail: hasProblemSolution
            ? 'Both are described in the idea intake.'
            : 'Add both the problem and the proposed solution.',
      ),
      FilingChecklistItem(
        id: 'distinguishing_features',
        title: 'Distinguishing features',
        status: hasFeatures
            ? FileItemStatus.complete
            : (idea.solution.trim().isEmpty
                  ? FileItemStatus.missing
                  : FileItemStatus.needsAttention),
        detail: hasFeatures
            ? idea.distinguishingFeatures.trim()
            : 'Describe what differs from approaches or products you know.',
      ),
      FilingChecklistItem(
        id: 'disclosures',
        title: 'Public disclosures and dates',
        status: disclosuresComplete
            ? FileItemStatus.complete
            : (idea.alreadyPublic == 'no'
                  ? FileItemStatus.complete
                  : FileItemStatus.needsAttention),
        detail: idea.alreadyPublic == 'no'
            ? 'Intake says no public disclosure so far.'
            : (idea.disclosureDates.trim().isEmpty
                  ? 'Add dates or describe what was shared. If unsure, note that.'
                  : 'Disclosure status: ${idea.alreadyPublic}; dates: ${idea.disclosureDates.trim()}'),
      ),
      FilingChecklistItem(
        id: 'inventors_collaborators',
        title: 'Inventors and collaborators',
        status: collaborators.isEmpty
            ? FileItemStatus.needsAttention
            : FileItemStatus.complete,
        detail: collaborators.isEmpty
            ? 'List contributors or confirm that there were no additional contributors.'
            : collaborators,
      ),
      FilingChecklistItem(
        id: 'ownership',
        title: 'Ownership, college, employer, and funding',
        status: hasOwnership
            ? FileItemStatus.complete
            : (idea.courseworkOrFunding.trim().isNotEmpty ||
                      idea.resourcesAndSponsors.trim().isNotEmpty ||
                      idea.applicantAndSupervisor.trim().isNotEmpty
                  ? FileItemStatus.needsAttention
                  : FileItemStatus.missing),
        detail: hasOwnership ? idea.ownershipNotes.trim() : 'Record relevant agreements, organisation resources, and funding.',
      ),
      FilingChecklistItem(
        id: 'evidence',
        title: 'Evidence and test results',
        status: hasEvidence
            ? FileItemStatus.complete
            : (idea.stage == 'idea'
                  ? FileItemStatus.missing
                  : FileItemStatus.needsAttention),
        detail: hasEvidence ? idea.evidenceAndTests.trim() : 'Add measurements, test notes, or say that no results are available yet.',
      ),
      FilingChecklistItem(
        id: 'searches',
        title: 'Searches completed',
        status: hasSearches
            ? FileItemStatus.complete
            : (retrievedPapers.isNotEmpty ||
                      idea.knownCloseWork.trim().isNotEmpty
                  ? FileItemStatus.needsAttention
                  : FileItemStatus.missing),
        detail: hasSearches
            ? idea.searchesDone.trim()
            : (retrievedPapers.isNotEmpty ||
                      idea.knownCloseWork.trim().isNotEmpty
                  ? 'Related work is attached; record where and how you searched.'
                  : 'Record databases or sources searched, or note that no search is done yet.'),
      ),
      FilingChecklistItem(
        id: 'licences',
        title: 'Software and data licences',
        status: hasLicences ? FileItemStatus.complete : FileItemStatus.missing,
        detail: hasLicences ? idea.softwareAndDatasetLicences.trim() : 'List relevant software, datasets, and licences, or note not applicable.',
      ),
    ]);
  }
}
