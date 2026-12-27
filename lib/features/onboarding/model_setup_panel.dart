import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/llm/model_manifest.dart';

/// Reusable one-tap local model download & auto-setup panel.
class ModelSetupPanel extends StatefulWidget {
  const ModelSetupPanel({super.key, required this.controller});
  final AppController controller;

  @override
  State<ModelSetupPanel> createState() => _ModelSetupPanelState();
}

class _ModelSetupPanelState extends State<ModelSetupPanel> {
  final TextEditingController _hfTokenCtrl = TextEditingController();
  late ModelSpec _chosen = widget.controller.selectedModelSpec;

  @override
  void dispose() {
    _hfTokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmAndDownload() async {
    final spec = _chosen;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Download ${spec.name}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Size: ${spec.formattedSize}'),
            const SizedBox(height: 6),
            Text('Saved inside the private app sandbox (resumable if interrupted).'),
            const SizedBox(height: 6),
            Text('Licence: ${spec.licenceName}'),
            if (spec.requiresHfToken) ...[
              const SizedBox(height: 10),
              Text(
                'Note: Gemma repos are gated on Hugging Face. Accept the license once on Hugging Face and paste a free read-only token below (used only for this download, never saved or shared).',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _hfTokenCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'HF read token (required for Gemma)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.download),
            label: Text('Download (${spec.formattedSize})'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await widget.controller.downloadAndSetupModel(
        spec: spec,
        userConfirmed: true,
        optionalHfToken: spec.requiresHfToken ? _hfTokenCtrl.text : null,
      );
      _hfTokenCtrl.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final cs = Theme.of(context).colorScheme;
    final progress = ctrl.downloadProgress;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final spec in ModelCatalog.all) ...[
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: ctrl.isDownloadingModel
                ? null
                : () => setState(() => _chosen = spec),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _chosen.id == spec.id ? cs.primary : cs.outlineVariant,
                  width: _chosen.id == spec.id ? 2 : 1,
                ),
                color: _chosen.id == spec.id
                    ? cs.primaryContainer.withValues(alpha: 0.25)
                    : cs.surface,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _chosen.id == spec.id
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: _chosen.id == spec.id ? cs.primary : cs.outline,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              spec.name,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            _Badge(text: spec.formattedSize, color: cs.primary),
                            if (!spec.requiresHfToken)
                              const _Badge(text: 'One-tap • No login', color: Colors.green),
                            if (spec.tier == ModelTier.standard)
                              const _Badge(text: 'Best quality', color: Colors.deepPurple),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          spec.limitationsNote,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (ctrl.isDownloadingModel && progress != null) ...[
          const SizedBox(height: 6),
          Text(
            '${progress.stageLabel}  ${progress.formattedProgress}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(value: progress.fraction, minHeight: 8),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: ctrl.pauseModelDownload,
              icon: const Icon(Icons.pause),
              label: const Text('Pause download'),
            ),
          ),
        ] else ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: ctrl.isModelLoading ? null : _confirmAndDownload,
                icon: const Icon(Icons.download_for_offline),
                label: Text('Download & Auto-Setup ${_chosen.name}'),
              ),
              if (ctrl.isRealModelInstalled)
                OutlinedButton.icon(
                  onPressed: ctrl.isModelLoading
                      ? null
                      : () async {
                          final path = await ctrl.modelDownloader.localPathFor(_chosen);
                          await ctrl.loadLocalLiteRtModel(path);
                        },
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Load installed'),
                ),
            ],
          ),
        ],
        if (ctrl.downloadError != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: cs.errorContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              ctrl.downloadError!,
              style: TextStyle(color: cs.onErrorContainer, fontSize: 12.5),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          ctrl.modelLoadStatus,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
