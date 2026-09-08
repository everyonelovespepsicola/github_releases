import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:fluent_ui/fluent_ui.dart';
import '../models/github_release.dart';
import '../models/repository_info.dart';
import '../services/github_api_service.dart';
import '../theme.dart';

class ReleaseHistoryView extends StatefulWidget {
  final RepositoryInfo? activeRepo;

  const ReleaseHistoryView({
    Key? key,
    required this.activeRepo,
  }) : super(key: key);

  @override
  State<ReleaseHistoryView> createState() => _ReleaseHistoryViewState();
}

class _ReleaseHistoryViewState extends State<ReleaseHistoryView> {
  List<GitHubRelease> _releases = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadReleases();
  }

  @override
  void didUpdateWidget(covariant ReleaseHistoryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeRepo?.fullName != widget.activeRepo?.fullName) {
      _loadReleases();
    }
  }

  Future<void> _loadReleases() async {
    final repo = widget.activeRepo;
    if (repo == null || !repo.isValid) {
      setState(() {
        _releases = [];
        _errorMessage = 'No valid repository selected. Please select a repository above.';
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await GitHubApiService.fetchReleases(repo.owner, repo.repo);
      if (mounted) {
        setState(() {
          _releases = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _editRelease(GitHubRelease release) async {
    final repo = widget.activeRepo;
    if (repo == null) return;

    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) => _EditReleaseDialog(
        activeRepo: repo,
        release: release,
      ),
    );

    if (updated == true) {
      _loadReleases();
    }
  }

  Future<void> _deleteRelease(GitHubRelease release) async {
    final repo = widget.activeRepo;
    if (repo == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => ContentDialog(
        title: Text('Delete Release Confirmation', style: TextStyle(color: AppTheme.pastelCoral, fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete release "${release.tagName}"? This will also delete all attached asset binaries on GitHub.'),
        actions: [
          Button(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          FilledButton(
            style: ButtonStyle(backgroundColor: WidgetStateProperty.all(AppTheme.pastelCoral)),
            child: Text('DELETE RELEASE', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.onDangerRed)),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await GitHubApiService.deleteRelease(
        owner: repo.owner,
        repo: repo.repo,
        releaseId: release.id,
      );

      if (success) {
        _loadReleases();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.activeRepo;

    return ScaffoldPage.withPadding(
      header: PageHeader(
        title: Row(
          children: [
            Icon(FluentIcons.history, color: AppTheme.pastelLavender, size: 22),
            const SizedBox(width: 10),
            const Text('Release History & Assets'),
            const Spacer(),
            IconButton(
              icon: const Icon(FluentIcons.refresh, size: 16),
              onPressed: _loadReleases,
            ),
          ],
        ),
      ),
      content: _isLoading
          ? const Center(child: ProgressRing())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(FluentIcons.warning, color: AppTheme.pastelYellow, size: 36),
                      const SizedBox(height: 12),
                      Text(_errorMessage!, style: TextStyle(color: AppTheme.textSecondary), textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      Button(onPressed: _loadReleases, child: const Text('Retry Fetching Releases')),
                    ],
                  ),
                )
              : _releases.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(FluentIcons.open_folder_horizontal, color: AppTheme.pastelLavender, size: 40),
                          const SizedBox(height: 12),
                          Text('No published releases found for ${repo?.fullName ?? "this repository"}.', style: TextStyle(color: AppTheme.textSecondary)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _releases.length,
                      itemBuilder: (ctx, idx) {
                        final rel = _releases[idx];
                        final badgeColor = rel.isDraft ? AppTheme.pastelCoral : (rel.isPrerelease ? AppTheme.pastelYellow : AppTheme.pastelGreen);
                        final badgeLabel = rel.isDraft ? 'DRAFT' : (rel.isPrerelease ? 'PRE-RELEASE' : 'PUBLISHED');

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.darkCardSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.borderOutline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: badgeColor.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: badgeColor),
                                    ),
                                    child: Text(badgeLabel, style: TextStyle(color: badgeColor, fontSize: 10, fontWeight: FontWeight.bold)),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(rel.tagName, style: TextStyle(color: AppTheme.pastelTeal, fontWeight: FontWeight.bold, fontSize: 16)),
                                  const SizedBox(width: 10),
                                  Text(rel.title, style: TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
                                  const Spacer(),
                                  IconButton(
                                    icon: Icon(FluentIcons.edit, color: AppTheme.pastelTeal, size: 16),
                                    onPressed: () => _editRelease(rel),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: Icon(FluentIcons.delete, color: AppTheme.pastelCoral, size: 16),
                                    onPressed: () => _deleteRelease(rel),
                                  ),
                                ],
                              ),
                              if (rel.body.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppTheme.acrylicNavigationHeader,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    rel.body,
                                    style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                                    maxLines: 4,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                              if (rel.assets.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text('ATTACHED ASSETS:', style: TextStyle(color: AppTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: rel.assets.map((asset) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppTheme.obsidianBackground,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: AppTheme.borderOutline),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(FluentIcons.download, color: AppTheme.pastelTeal, size: 12),
                                          const SizedBox(width: 6),
                                          Text(asset.name, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                          const SizedBox(width: 6),
                                          Text('(${asset.formattedSize} • ${asset.downloadCount} downloads)', style: TextStyle(color: AppTheme.textSecondary, fontSize: 10)),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}

class _EditReleaseDialog extends StatefulWidget {
  final RepositoryInfo activeRepo;
  final GitHubRelease release;

  const _EditReleaseDialog({
    Key? key,
    required this.activeRepo,
    required this.release,
  }) : super(key: key);

  @override
  State<_EditReleaseDialog> createState() => _EditReleaseDialogState();
}

class _EditReleaseDialogState extends State<_EditReleaseDialog> {
  late TextEditingController _tagController;
  late TextEditingController _titleController;
  late TextEditingController _bodyController;
  late bool _isDraft;
  late bool _isPrerelease;

  List<GitHubReleaseAsset> _existingAssets = [];
  final List<File> _newAssetsToUpload = [];
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _tagController = TextEditingController(text: widget.release.tagName);
    _titleController = TextEditingController(text: widget.release.title);
    _bodyController = TextEditingController(text: widget.release.body);
    _isDraft = widget.release.isDraft;
    _isPrerelease = widget.release.isPrerelease;
    _existingAssets = List.from(widget.release.assets);
  }

  @override
  void dispose() {
    _tagController.dispose();
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _pickNewAssets() async {
    try {
      final result = await FilePicker.platform.pickFiles(allowMultiple: true);
      if (result != null && result.files.isNotEmpty) {
        setState(() {
          for (final path in result.paths) {
            if (path != null) {
              _newAssetsToUpload.add(File(path));
            }
          }
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error picking files: $e';
      });
    }
  }

  Future<void> _deleteExistingAsset(GitHubReleaseAsset asset) async {
    final success = await GitHubApiService.deleteAsset(
      owner: widget.activeRepo.owner,
      repo: widget.activeRepo.repo,
      assetId: asset.id,
    );

    if (success) {
      setState(() {
        _existingAssets.removeWhere((a) => a.id == asset.id);
      });
    } else {
      setState(() {
        _errorMessage = 'Failed to delete asset ${asset.name}';
      });
    }
  }

  Future<void> _saveChanges() async {
    final tagName = _tagController.text.trim();
    if (tagName.isEmpty) {
      setState(() {
        _errorMessage = 'Tag Name cannot be empty.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final updatedReleaseJson = await GitHubApiService.updateRelease(
        owner: widget.activeRepo.owner,
        repo: widget.activeRepo.repo,
        releaseId: widget.release.id,
        tagName: tagName,
        title: _titleController.text.trim(),
        body: _bodyController.text,
        isDraft: _isDraft,
        isPrerelease: _isPrerelease,
      );

      final uploadUrlTemplate = updatedReleaseJson['upload_url'] as String? ?? widget.release.uploadUrl;

      // Upload new assets if any
      if (_newAssetsToUpload.isNotEmpty && uploadUrlTemplate.isNotEmpty) {
        for (final file in _newAssetsToUpload) {
          final filename = file.path.split(Platform.pathSeparator).last;
          await GitHubApiService.uploadAsset(
            uploadUrlTemplate: uploadUrlTemplate,
            filePath: file.path,
            fileName: filename,
          );
        }
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ContentDialog(
      constraints: const BoxConstraints(maxWidth: 650, maxHeight: 700),
      title: Row(
        children: [
          Icon(FluentIcons.edit, color: AppTheme.pastelTeal, size: 20),
          const SizedBox(width: 8),
          Text('Edit Release: ${widget.release.tagName}', style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_errorMessage != null) ...[
              InfoBar(
                title: const Text('Error'),
                content: Text(_errorMessage!),
                severity: InfoBarSeverity.error,
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: InfoLabel(
                    label: 'Tag Name',
                    child: TextBox(
                      controller: _tagController,
                      placeholder: 'e.g. v1.0.0',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InfoLabel(
                    label: 'Release Title',
                    child: TextBox(
                      controller: _titleController,
                      placeholder: 'e.g. Version 1.0.0 Release',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            InfoLabel(
              label: 'Release Notes (Description)',
              child: TextBox(
                controller: _bodyController,
                maxLines: 6,
                enableInteractiveSelection: true,
                selectionControls: fluentTextSelectionControls,
                placeholder: 'Describe the changes, features, or fixes in this release...',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Checkbox(
                  checked: _isDraft,
                  onChanged: (val) => setState(() => _isDraft = val ?? false),
                  content: const Text('Save as Draft'),
                ),
                const SizedBox(width: 20),
                Checkbox(
                  checked: _isPrerelease,
                  onChanged: (val) => setState(() => _isPrerelease = val ?? false),
                  content: const Text('Set as Pre-release'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('ATTACHED ASSETS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.textSecondary)),
            const SizedBox(height: 8),
            if (_existingAssets.isEmpty && _newAssetsToUpload.isEmpty)
              Text('No asset binaries attached.', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12))
            else ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ..._existingAssets.map((asset) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.obsidianBackground,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppTheme.borderOutline),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(FluentIcons.download, color: AppTheme.pastelTeal, size: 12),
                            const SizedBox(width: 6),
                            Text(asset.name, style: const TextStyle(fontSize: 11)),
                            const SizedBox(width: 6),
                            IconButton(
                              icon: Icon(FluentIcons.cancel, color: AppTheme.pastelCoral, size: 12),
                              onPressed: () => _deleteExistingAsset(asset),
                            ),
                          ],
                        ),
                      )),
                  ..._newAssetsToUpload.map((file) {
                    final filename = file.path.split(Platform.pathSeparator).last;
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.pastelTeal.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppTheme.pastelTeal),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(FluentIcons.add, color: AppTheme.pastelTeal, size: 12),
                          const SizedBox(width: 6),
                          Text('$filename (NEW)', style: TextStyle(fontSize: 11, color: AppTheme.pastelTeal, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 6),
                          IconButton(
                            icon: Icon(FluentIcons.cancel, color: AppTheme.pastelCoral, size: 12),
                            onPressed: () => setState(() => _newAssetsToUpload.remove(file)),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Button(
              onPressed: _pickNewAssets,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(FluentIcons.attach, size: 14),
                  SizedBox(width: 6),
                  Text('Add New Asset Files'),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        Button(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _saveChanges,
          child: _isSubmitting
              ? const SizedBox(width: 16, height: 16, child: ProgressRing(strokeWidth: 2))
              : const Text('Save Release Changes'),
        ),
      ],
    );
  }
}
