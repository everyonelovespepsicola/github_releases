import 'package:fluent_ui/fluent_ui.dart';
import '../models/repository_info.dart';
import '../services/github_api_service.dart';
import '../theme.dart';

class SecretsWorkflowsPage extends StatefulWidget {
  final RepositoryInfo? activeRepo;
  const SecretsWorkflowsPage({Key? key, this.activeRepo}) : super(key: key);

  @override
  State<SecretsWorkflowsPage> createState() => _SecretsWorkflowsPageState();
}

class _SecretsWorkflowsPageState extends State<SecretsWorkflowsPage> {
  int _selectedTab = 0;
  bool _isLoadingSecrets = false;
  bool _isLoadingWorkflows = false;
  List<String> _secretNames = [];
  List<Map<String, dynamic>> _runs = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant SecretsWorkflowsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeRepo?.fullName != oldWidget.activeRepo?.fullName) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    if (widget.activeRepo == null) return;
    final owner = widget.activeRepo!.owner;
    final repo = widget.activeRepo!.repo;

    setState(() {
      _isLoadingSecrets = true;
      _isLoadingWorkflows = true;
    });

    final secrets = await GitHubApiService.fetchSecretNames(owner, repo);
    final runs = await GitHubApiService.fetchWorkflowRuns(owner, repo);

    if (mounted) {
      setState(() {
        _secretNames = secrets;
        _runs = runs;
        _isLoadingSecrets = false;
        _isLoadingWorkflows = false;
      });
    }
  }

  Future<void> _deleteSecret(String name) async {
    if (widget.activeRepo == null) return;
    final ok = await GitHubApiService.deleteSecret(widget.activeRepo!.owner, widget.activeRepo!.repo, name);
    if (ok && mounted) {
      setState(() => _secretNames.remove(name));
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
            Icon(FluentIcons.lock, color: AppTheme.pastelYellow, size: 20),
            const SizedBox(width: 10),
            Text(
              'Secrets & Actions Workflows',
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
                  _buildTabButton(0, 'Repository Secrets (${_secretNames.length})', FluentIcons.lock),
                  _buildTabButton(1, 'Actions Runs (${_runs.length})', FluentIcons.play),
                ],
              ),
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(20.0),
        child: _selectedTab == 0 ? _buildSecretsTab() : _buildWorkflowsTab(),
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

  Widget _buildSecretsTab() {
    if (_isLoadingSecrets) {
      return const Center(child: ProgressRing());
    }

    if (_secretNames.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(FluentIcons.lock, size: 48, color: AppTheme.textSecondary),
            const SizedBox(height: 12),
            Text('No Repository Secrets Found', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
            const SizedBox(height: 6),
            Text('Actions secrets will appear here when configured.', style: TextStyle(color: AppTheme.textSecondary)),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _secretNames.length,
      itemBuilder: (context, index) {
        final name = _secretNames[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          child: Card(
            backgroundColor: AppTheme.darkCardSurface,
            child: ListTile(
              leading: Icon(FluentIcons.lock, color: AppTheme.pastelYellow),
              title: Text(name, style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
              subtitle: Text('Encrypted Secret (Actions)', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              trailing: IconButton(
                icon: Icon(FluentIcons.delete, size: 14, color: Colors.red),
                onPressed: () => _deleteSecret(name),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildWorkflowsTab() {
    if (_isLoadingWorkflows) {
      return const Center(child: ProgressRing());
    }

    if (_runs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(FluentIcons.play, size: 48, color: AppTheme.textSecondary),
            const SizedBox(height: 12),
            Text('No Recent Workflow Runs', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
            const SizedBox(height: 6),
            Text('GitHub Actions CI/CD runs will display here.', style: TextStyle(color: AppTheme.textSecondary)),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _runs.length,
      itemBuilder: (context, index) {
        final r = _runs[index];
        final name = r['name'] ?? 'Workflow';
        final status = r['status'] ?? '';
        final conclusion = r['conclusion'] ?? 'in_progress';
        final event = r['event'] ?? '';

        final isSuccess = conclusion == 'success';
        final color = isSuccess ? AppTheme.pastelGreen : (conclusion == 'failure' ? Colors.red : AppTheme.pastelYellow);

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          child: Card(
            backgroundColor: AppTheme.darkCardSurface,
            child: ListTile(
              leading: Icon(isSuccess ? FluentIcons.check_mark : FluentIcons.error_badge, color: color),
              title: Text('$name ($status)', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
              subtitle: Text('Triggered by $event • Conclusion: $conclusion', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            ),
          ),
        );
      },
    );
  }
}
