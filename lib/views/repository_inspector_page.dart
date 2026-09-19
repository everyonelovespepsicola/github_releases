import 'package:fluent_ui/fluent_ui.dart';
import '../models/repository_info.dart';
import '../services/github_api_service.dart';
import '../theme.dart';

class RepositoryInspectorPage extends StatefulWidget {
  final RepositoryInfo? activeRepo;
  const RepositoryInspectorPage({Key? key, this.activeRepo}) : super(key: key);

  @override
  State<RepositoryInspectorPage> createState() => _RepositoryInspectorPageState();
}

class _RepositoryInspectorPageState extends State<RepositoryInspectorPage> {
  int _selectedTab = 0;
  bool _isLoading = false;
  Map<String, dynamic>? _repoDetails;

  @override
  void initState() {
    super.initState();
    _loadRepoDetails();
  }

  @override
  void didUpdateWidget(covariant RepositoryInspectorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeRepo?.fullName != oldWidget.activeRepo?.fullName) {
      _loadRepoDetails();
    }
  }

  Future<void> _loadRepoDetails() async {
    if (widget.activeRepo == null) return;
    setState(() => _isLoading = true);

    final details = await GitHubApiService.fetchRepoInfo(widget.activeRepo!.owner, widget.activeRepo!.repo);
    if (mounted) {
      setState(() {
        _repoDetails = details;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldPage(
      padding: EdgeInsets.zero,
      header: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        color: AppTheme.obsidianBackground,
        child: Row(
          children: [
            Icon(FluentIcons.repo, color: AppTheme.pastelLavender, size: 20),
            const SizedBox(width: 10),
            Text(
              'Repository Inspector',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppTheme.darkCardSurface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppTheme.borderOutline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTabButton(0, 'Repo Metadata', FluentIcons.info),
                  _buildTabButton(1, 'GitHub Desktop Sync', FluentIcons.sync_folder),
                ],
              ),
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(20.0),
        child: _selectedTab == 0 ? _buildMetadataTab() : _buildDesktopSyncTab(),
      ),
    );
  }

  Widget _buildTabButton(int index, String label, IconData icon) {
    final isSelected = _selectedTab == index;
    return Button(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.all(
          isSelected ? AppTheme.acrylicNavigationHeader : Colors.transparent,
        ),
      ),
      onPressed: () => setState(() => _selectedTab = index),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: isSelected ? AppTheme.pastelTeal : AppTheme.textSecondary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppTheme.textPrimary : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetadataTab() {
    if (_isLoading) {
      return const Center(child: ProgressRing());
    }

    if (widget.activeRepo == null || _repoDetails == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(FluentIcons.repo, size: 48, color: AppTheme.textSecondary),
            const SizedBox(height: 12),
            Text('No Repository Selected', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
            const SizedBox(height: 6),
            Text('Select a repository using the top bar to inspect metadata.', style: TextStyle(color: AppTheme.textSecondary)),
          ],
        ),
      );
    }

    final isPrivate = _repoDetails!['private'] == true;
    final defaultBranch = _repoDetails!['default_branch'] ?? 'main';
    final desc = _repoDetails!['description'] ?? 'No description provided.';
    final stars = _repoDetails!['stargazers_count'] ?? 0;
    final forks = _repoDetails!['forks_count'] ?? 0;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            backgroundColor: AppTheme.darkCardSurface,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(widget.activeRepo!.fullName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: isPrivate ? const Color(0x33FF0000) : const Color(0x3322C55E),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          isPrivate ? 'Private' : 'Public',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isPrivate ? Colors.red : AppTheme.pastelGreen),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(desc, style: TextStyle(color: AppTheme.textSecondary)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(FluentIcons.branch_merge, size: 14, color: AppTheme.pastelTeal),
                      const SizedBox(width: 6),
                      Text('Default Branch: $defaultBranch', style: TextStyle(fontSize: 12, color: AppTheme.textPrimary)),
                      const SizedBox(width: 20),
                      Icon(FluentIcons.favorite_star, size: 14, color: AppTheme.pastelYellow),
                      const SizedBox(width: 6),
                      Text('Stars: $stars', style: TextStyle(fontSize: 12, color: AppTheme.textPrimary)),
                      const SizedBox(width: 20),
                      Icon(FluentIcons.repo, size: 14, color: AppTheme.pastelLavender),
                      const SizedBox(width: 6),
                      Text('Forks: $forks', style: TextStyle(fontSize: 12, color: AppTheme.textPrimary)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Repository Visibility Switcher Card
          Card(
            backgroundColor: AppTheme.darkCardSurface,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(FluentIcons.lock, size: 16, color: AppTheme.pastelLavender),
                      const SizedBox(width: 8),
                      Text(
                        'Repository Visibility Settings',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Switching repository visibility affects access control, public forks, and security permissions.',
                    style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      // Radio Button Option 1: Public
                      GestureDetector(
                        onTap: isPrivate ? () => _confirmAndSwitchVisibility(makePrivate: false) : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: !isPrivate ? AppTheme.pastelGreen.withValues(alpha: 0.15) : AppTheme.obsidianBackground,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: !isPrivate ? AppTheme.pastelGreen : AppTheme.borderOutline,
                              width: !isPrivate ? 1.5 : 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: !isPrivate ? AppTheme.pastelGreen : const Color(0xFF8A8A8A),
                                    width: !isPrivate ? 5 : 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                FluentIcons.globe,
                                size: 14,
                                color: !isPrivate ? AppTheme.pastelGreen : const Color(0xFF8A8A8A),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Public',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: !isPrivate ? AppTheme.pastelGreen : const Color(0xFF8A8A8A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),

                      // Radio Button Option 2: Private
                      GestureDetector(
                        onTap: !isPrivate ? () => _confirmAndSwitchVisibility(makePrivate: true) : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isPrivate ? AppTheme.pastelGreen.withValues(alpha: 0.15) : AppTheme.obsidianBackground,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isPrivate ? AppTheme.pastelGreen : AppTheme.borderOutline,
                              width: isPrivate ? 1.5 : 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isPrivate ? AppTheme.pastelGreen : const Color(0xFF8A8A8A),
                                    width: isPrivate ? 5 : 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                FluentIcons.lock,
                                size: 14,
                                color: isPrivate ? AppTheme.pastelGreen : const Color(0xFF8A8A8A),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Private',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: isPrivate ? AppTheme.pastelGreen : const Color(0xFF8A8A8A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAndSwitchVisibility({required bool makePrivate}) async {
    if (widget.activeRepo == null) return;
    final repoName = widget.activeRepo!.fullName;
    final targetVisibility = makePrivate ? 'PRIVATE' : 'PUBLIC';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => ContentDialog(
        title: Row(
          children: [
            Icon(FluentIcons.warning, color: Colors.warningSecondaryColor, size: 20),
            const SizedBox(width: 8),
            Text('Change Visibility to $targetVisibility?'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to change the visibility of "$repoName" to $targetVisibility?',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              makePrivate
                  ? 'Making a repository private will hide it from the public internet, restrict access to collaborators, and disable public pages.'
                  : 'Making a repository public will make all source code, commit history, and releases visible to EVERYONE on the internet.',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
          ],
        ),
        actions: [
          Button(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          FilledButton(
            style: ButtonStyle(
              backgroundColor: WidgetStateProperty.all(
                makePrivate ? AppTheme.pastelLavender : AppTheme.pastelGreen,
              ),
              foregroundColor: WidgetStateProperty.all(Colors.black),
            ),
            child: Text(
              'Confirm Change to $targetVisibility',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      final success = await GitHubApiService.updateRepoVisibility(
        widget.activeRepo!.owner,
        widget.activeRepo!.repo,
        makePrivate,
      );

      if (mounted) {
        if (success) {
          await _loadRepoDetails();
        } else {
          setState(() => _isLoading = false);
          await showDialog(
            context: context,
            builder: (ctx) => ContentDialog(
              title: const Text('Visibility Change Failed'),
              content: const Text('Could not update repository visibility. Please verify gh CLI or Personal Access Token permissions.'),
              actions: [
                Button(child: const Text('OK'), onPressed: () => Navigator.of(ctx).pop()),
              ],
            ),
          );
        }
      }
    }
  }

  Widget _buildDesktopSyncTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          backgroundColor: AppTheme.darkCardSurface,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Icon(FluentIcons.sync_folder, color: AppTheme.pastelTeal, size: 32),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('GitHub Desktop Auto-Sync Active', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                      const SizedBox(height: 4),
                      Text('Repositories and auth tokens are dynamically resolved from your local GitHub Desktop configuration.', style: TextStyle(color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
