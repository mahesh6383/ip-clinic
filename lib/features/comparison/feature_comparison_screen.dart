import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import 'feature_comparison.dart';

class FeatureComparisonScreen extends StatefulWidget {
  const FeatureComparisonScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<FeatureComparisonScreen> createState() =>
      _FeatureComparisonScreenState();
}

class _FeatureComparisonScreenState extends State<FeatureComparisonScreen> {
  late FeatureComparison _comparison;

  @override
  void initState() {
    super.initState();
    _comparison =
        (widget.controller.featureComparison.features.isEmpty &&
                    widget.controller.featureComparison.sources.isEmpty
                ? const FeatureComparison()
                : widget.controller.featureComparison)
            .mergePaperSources(widget.controller.retrievedPapers);
  }

  void _update(FeatureComparison next, {bool persist = true}) {
    setState(() => _comparison = next);
    if (persist) widget.controller.saveFeatureComparison(next);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final confirmedCount = _comparison.features
        .where((feature) => feature.confirmed && feature.text.trim().isNotEmpty)
        .length;
    final canCompare = _comparison.canCompare;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Feature comparison'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF211B4D),
                        Color(0xFF5848B9),
                        Color(0xFF376B82),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: const Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Color(0x33FFFFFF),
                        child: Icon(Icons.compare_arrows, color: Colors.white),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'FEATURE COMPARISON',
                              style: TextStyle(
                                color: Color(0xFFD7D0FF),
                                fontSize: 10,
                                letterSpacing: 1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Check the text you have',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Compare your confirmed features with selected source passages.',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE8C994)),
                  ),
                  child: const Text(
                    'This table records what appears in the text checked. “Not found” is not proof of novelty. Keyword matches are only candidates; you confirm every passage.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: Color(0xFF684817),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _sectionTitle(
                  context,
                  '1',
                  'Your idea features',
                  '$confirmedCount confirmed · 4 to 8 needed',
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _comparison.features.length >= 8
                            ? null
                            : _addFeature,
                        icon: const Icon(Icons.add, size: 17),
                        label: const Text('Add feature'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _comparison.features.length >= 8
                            ? null
                            : _draftFeaturesFromReport,
                        icon: const Icon(Icons.auto_awesome_outlined, size: 17),
                        label: const Text('Draft from report'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < _comparison.features.length; i++)
                  _featureEditor(i, cs),
                if (_comparison.features.isNotEmpty)
                  TextButton.icon(
                    onPressed: _comparison.features.isEmpty
                        ? null
                        : _clearFeatures,
                    icon: const Icon(Icons.restart_alt, size: 17),
                    label: const Text('Clear feature list'),
                  ),
                const SizedBox(height: 8),
                _sectionTitle(
                  context,
                  '2',
                  'Sources to check',
                  '${_comparison.sources.length} attached · no source is fetched here',
                ),
                const SizedBox(height: 7),
                if (_comparison.sources.isEmpty)
                  _emptySourcesCard()
                else
                  for (final source in _comparison.sources) _sourceCard(source),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    onPressed: _addPatentSource,
                    icon: const Icon(Icons.add_link, size: 18),
                    label: const Text('Paste a patent source'),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: canCompare
                      ? () =>
                            widget.controller.saveFeatureComparison(_comparison)
                      : null,
                  icon: const Icon(Icons.grid_view_rounded),
                  label: Text(
                    canCompare
                        ? 'Save confirmed comparison'
                        : 'Confirm 4–8 features and attach a source',
                  ),
                ),
                if (canCompare) ...[
                  const SizedBox(height: 16),
                  _comparisonTable(cs),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(
    BuildContext context,
    String number,
    String title,
    String subtitle,
  ) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 27,
          height: 27,
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: TextStyle(color: cs.primary, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }

  Widget _featureEditor(int index, ColorScheme cs) {
    final feature = _comparison.features[index];
    return Card(
      key: ValueKey('feature-${feature.id}'),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(
          color: feature.confirmed
              ? cs.primary.withValues(alpha: 0.45)
              : cs.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 6, 8),
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  'F${index + 1}',
                  style: TextStyle(
                    color: cs.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                if (feature.modelSuggested)
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Text(
                      'Draft suggestion',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                IconButton(
                  tooltip: 'Remove feature',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _removeFeature(feature.id),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
            TextFormField(
              key: ValueKey('feature-text-${feature.id}'),
              initialValue: feature.text,
              minLines: 1,
              maxLines: 3,
              onChanged: (text) => _replaceFeature(
                feature.copyWith(text: text.trimRight(), confirmed: false),
                persist: false,
              ),
              decoration: const InputDecoration(
                hintText: 'Describe one feature in plain language',
                isDense: true,
              ),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              value: feature.confirmed && feature.text.trim().isNotEmpty,
              onChanged: feature.text.trim().isEmpty
                  ? null
                  : (value) => _replaceFeature(
                      feature.copyWith(confirmed: value ?? false),
                    ),
              title: const Text(
                'I confirm this feature is accurate',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addFeature() {
    if (_comparison.features.length >= 8) return;
    final id = 'feature:${DateTime.now().microsecondsSinceEpoch}';
    _update(
      _comparison.copyWith(
        features: [
          ..._comparison.features,
          ComparisonFeature(id: id, text: '', confirmed: false),
        ],
      ),
    );
  }

  void _draftFeaturesFromReport() {
    final suggestions = <String>[];
    final concepts =
        widget.controller.stageResults['clarify']?.data['concepts'];
    if (concepts is List) {
      for (final concept in concepts.whereType<Map>()) {
        final name = (concept['name'] ?? concept['concept'] ?? '')
            .toString()
            .trim();
        final terms = concept['terms'];
        final suffix = terms is List
            ? terms
                  .map((term) => term.toString().trim())
                  .where((term) => term.isNotEmpty)
                  .take(2)
                  .join(', ')
            : '';
        if (name.isNotEmpty) {
          suggestions.add(suffix.isEmpty ? name : '$name ($suffix)');
        }
      }
    }
    if (widget.controller.idea.solution.trim().isNotEmpty) {
      suggestions.add(widget.controller.idea.solution.trim());
    }
    final existing = _comparison.features
        .map((item) => item.text.toLowerCase())
        .toSet();
    final additions = suggestions
        .map((text) => text.trim())
        .where(
          (text) => text.isNotEmpty && !existing.contains(text.toLowerCase()),
        )
        .take(8 - _comparison.features.length)
        .map(
          (text) => ComparisonFeature(
            id: 'suggestion:${DateTime.now().microsecondsSinceEpoch}:${text.hashCode}',
            text: text,
            confirmed: false,
            modelSuggested: true,
          ),
        )
        .toList();
    if (additions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No report feature drafts are available yet.'),
        ),
      );
      return;
    }
    _update(
      _comparison.copyWith(features: [..._comparison.features, ...additions]),
    );
  }

  void _replaceFeature(ComparisonFeature feature, {bool persist = true}) {
    _update(
      _comparison.copyWith(
        features: [
          for (final old in _comparison.features)
            if (old.id == feature.id) feature else old,
        ],
      ),
      persist: persist,
    );
  }

  void _removeFeature(String id) {
    _update(
      _comparison.copyWith(
        features: _comparison.features
            .where((feature) => feature.id != id)
            .toList(),
        cells: _comparison.cells.where((cell) => cell.featureId != id).toList(),
      ),
    );
  }

  void _clearFeatures() =>
      _update(_comparison.copyWith(features: const [], cells: const []));

  Widget _emptySourcesCard() {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(15),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Text(
        'Retrieved papers appear here when available. You can paste a patent record below; nothing will be fetched automatically.',
        style: TextStyle(fontSize: 12.5, height: 1.4),
      ),
    );
  }

  Widget _sourceCard(ComparisonSource source) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: ListTile(
        dense: true,
        leading: CircleAvatar(
          radius: 17,
          backgroundColor: source.kind == 'patent'
              ? cs.tertiaryContainer
              : cs.secondaryContainer,
          child: Icon(
            source.kind == 'patent'
                ? Icons.description_outlined
                : Icons.article_outlined,
            size: 17,
          ),
        ),
        title: Text(source.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${source.kind == 'patent' ? source.number : source.citation} · ${source.scope.label} checked',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10.5),
        ),
        trailing: source.kind == 'patent'
            ? IconButton(
                tooltip: 'Remove pasted source',
                onPressed: () => _removeSource(source.id),
                icon: const Icon(Icons.close, size: 18),
              )
            : const Icon(Icons.lock_outline, size: 16),
      ),
    );
  }

  Future<void> _addPatentSource() async {
    final number = TextEditingController();
    final title = TextEditingController();
    final link = TextEditingController();
    final text = TextEditingController();
    var scope = ComparisonScope.fullText;
    final result = await showDialog<ComparisonSource>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Paste patent source'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: number,
                    decoration: const InputDecoration(
                      labelText: 'Patent number',
                    ),
                  ),
                  const SizedBox(height: 9),
                  TextField(
                    controller: title,
                    decoration: const InputDecoration(labelText: 'Title'),
                  ),
                  const SizedBox(height: 9),
                  TextField(
                    controller: link,
                    decoration: const InputDecoration(labelText: 'Link'),
                    keyboardType: TextInputType.url,
                  ),
                  const SizedBox(height: 9),
                  DropdownButtonFormField<ComparisonScope>(
                    initialValue: scope,
                    decoration: const InputDecoration(labelText: 'Text scope'),
                    items: ComparisonScope.values
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setDialogState(
                      () => scope = value ?? ComparisonScope.fullText,
                    ),
                  ),
                  const SizedBox(height: 9),
                  TextField(
                    controller: text,
                    minLines: 5,
                    maxLines: 9,
                    decoration: const InputDecoration(
                      labelText: 'Paste text to check',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'The pasted text stays on this device. This form never opens the link.',
                    style: TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final uri = Uri.tryParse(link.text.trim());
                if (number.text.trim().isEmpty ||
                    title.text.trim().isEmpty ||
                    text.text.trim().isEmpty ||
                    uri == null ||
                    !{'http', 'https'}.contains(uri.scheme)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Add a number, title, http(s) link, and text.',
                      ),
                    ),
                  );
                  return;
                }
                Navigator.pop(
                  dialogContext,
                  ComparisonSource(
                    id: 'patent:${DateTime.now().microsecondsSinceEpoch}',
                    kind: 'patent',
                    number: number.text.trim(),
                    title: title.text.trim(),
                    link: uri.toString(),
                    citation: '${number.text.trim()} — ${title.text.trim()}',
                    text: text.text.trim(),
                    scope: scope,
                  ),
                );
              },
              child: const Text('Add source'),
            ),
          ],
        ),
      ),
    );
    number.dispose();
    title.dispose();
    link.dispose();
    text.dispose();
    if (result == null) return;
    _update(_comparison.copyWith(sources: [..._comparison.sources, result]));
  }

  void _removeSource(String id) => _update(
    _comparison.copyWith(
      sources: _comparison.sources.where((source) => source.id != id).toList(),
      cells: _comparison.cells.where((cell) => cell.sourceId != id).toList(),
    ),
  );

  Widget _comparisonTable(ColorScheme cs) => Card(
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(17),
      side: BorderSide(color: cs.outlineVariant),
    ),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '3. Evidence table',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 3),
          const Text(
            'Tap a cell to review candidate passages and choose a status.',
            style: TextStyle(fontSize: 11.5),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              horizontalMargin: 8,
              columnSpacing: 10,
              headingRowHeight: 74,
              dataRowMinHeight: 55,
              dataRowMaxHeight: 76,
              columns: [
                const DataColumn(
                  label: SizedBox(width: 170, child: Text('Idea feature')),
                ),
                for (final source in _comparison.sources)
                  DataColumn(
                    label: SizedBox(
                      width: 140,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            source.kind == 'patent'
                                ? 'Patent ${source.number}'
                                : 'Paper',
                            style: TextStyle(
                              color: cs.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            source.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${source.scope.label} checked',
                            style: const TextStyle(fontSize: 9.5),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
              rows: [
                for (final feature in _comparison.features)
                  DataRow(
                    cells: [
                      DataCell(
                        SizedBox(
                          width: 170,
                          child: Text(
                            feature.text,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      for (final source in _comparison.sources)
                        DataCell(
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => _reviewCell(feature, source),
                            child: _cellBadge(
                              _comparison.cellFor(feature.id, source.id).status,
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _cellBadge(ComparisonCellStatus status) {
    final cs = Theme.of(context).colorScheme;
    final color = switch (status) {
      ComparisonCellStatus.found => const Color(0xFF2B796D),
      ComparisonCellStatus.partly => const Color(0xFF8B621B),
      ComparisonCellStatus.notFoundInText => const Color(0xFF8E4951),
      ComparisonCellStatus.notChecked => cs.onSurfaceVariant,
    };
    return Container(
      width: 128,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status.label,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Future<void> _reviewCell(
    ComparisonFeature feature,
    ComparisonSource source,
  ) async {
    final old = _comparison.cellFor(feature.id, source.id);
    final candidates = KeywordPassageMatcher.find(feature.text, source.text);
    final selection =
        await showModalBottomSheet<(ComparisonCellStatus, String)>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (context) => _EvidenceReviewSheet(
            feature: feature,
            source: source,
            candidates: candidates,
            current: old,
          ),
        );
    if (selection == null) return;
    if (!mounted) return;
    try {
      _update(
        _comparison.updateCell(
          featureId: feature.id,
          sourceId: source.id,
          status: selection.$1,
          confirmedPassage: selection.$2,
        ),
      );
    } on ArgumentError catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message.toString())));
    }
  }
}

class _EvidenceReviewSheet extends StatefulWidget {
  const _EvidenceReviewSheet({
    required this.feature,
    required this.source,
    required this.candidates,
    required this.current,
  });

  final ComparisonFeature feature;
  final ComparisonSource source;
  final List<CandidatePassage> candidates;
  final ComparisonCell current;

  @override
  State<_EvidenceReviewSheet> createState() => _EvidenceReviewSheetState();
}

class _EvidenceReviewSheetState extends State<_EvidenceReviewSheet> {
  String _selectedPassage = '';

  @override
  void initState() {
    super.initState();
    _selectedPassage = widget.current.confirmedPassage;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          0,
          18,
          MediaQuery.viewInsetsOf(context).bottom + 18,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Review this source',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 5),
              Text(widget.feature.text, style: const TextStyle(fontSize: 12.5)),
              const SizedBox(height: 8),
              Text(
                '${widget.source.title} · ${widget.source.scope.label} checked',
                style: TextStyle(
                  color: cs.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),
              if (widget.candidates.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'No keyword candidate passage found. You may read the checked text and mark “Not found in text checked” if that matches your review.',
                    style: TextStyle(fontSize: 12, height: 1.35),
                  ),
                )
              else ...[
                const Text(
                  'Candidate passages · tap one to review',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
                const SizedBox(height: 5),
                for (final candidate in widget.candidates)
                  _candidateTile(candidate, cs),
              ],
              const SizedBox(height: 9),
              const Text(
                'A candidate is not evidence until you confirm it. “Not found” only describes this text and scope; it is not proof of novelty.',
                style: TextStyle(fontSize: 11, height: 1.35),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: _selectedPassage.isEmpty
                        ? null
                        : () => Navigator.pop(context, (
                            ComparisonCellStatus.found,
                            _selectedPassage,
                          )),
                    child: const Text('Found'),
                  ),
                  FilledButton.tonal(
                    onPressed: _selectedPassage.isEmpty
                        ? null
                        : () => Navigator.pop(context, (
                            ComparisonCellStatus.partly,
                            _selectedPassage,
                          )),
                    child: const Text('Partly found'),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context, (
                      ComparisonCellStatus.notFoundInText,
                      '',
                    )),
                    child: const Text('Not found in checked text'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, (
                      ComparisonCellStatus.notChecked,
                      '',
                    )),
                    child: const Text('Clear check'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _candidateTile(CandidatePassage passage, ColorScheme cs) {
    final selected = _selectedPassage == passage.text;
    return Card(
      elevation: 0,
      color: selected ? cs.primaryContainer.withValues(alpha: 0.65) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: selected ? cs.primary : cs.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _selectedPassage = passage.text),
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Text.rich(
            _highlightPassage(passage.text, passage.matchedTerms, cs.primary),
            style: const TextStyle(fontSize: 12, height: 1.4),
          ),
        ),
      ),
    );
  }
}

TextSpan _highlightPassage(String text, List<String> terms, Color color) {
  final matches = <(int, int)>[];
  for (final term in terms) {
    final pattern = RegExp(RegExp.escape(term), caseSensitive: false);
    for (final match in pattern.allMatches(text)) {
      matches.add((match.start, match.end));
    }
  }
  matches.sort((a, b) => a.$1.compareTo(b.$1));
  final spans = <TextSpan>[];
  var cursor = 0;
  for (final match in matches) {
    if (match.$1 < cursor) {
      continue;
    }
    if (match.$1 > cursor) {
      spans.add(TextSpan(text: text.substring(cursor, match.$1)));
    }
    spans.add(
      TextSpan(
        text: text.substring(match.$1, match.$2),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          backgroundColor: color.withValues(alpha: 0.12),
        ),
      ),
    );
    cursor = match.$2;
  }
  if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));
  return TextSpan(children: spans);
}
