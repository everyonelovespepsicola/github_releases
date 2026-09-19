import 'package:fluent_ui/fluent_ui.dart';
import '../models/repository_info.dart';
import '../services/github_api_service.dart';
import '../theme.dart';

class DeploymentsPage extends StatefulWidget {
  final RepositoryInfo? activeRepo;
  const DeploymentsPage({Key? key, this.activeRepo}) : super(key: key);

  @override
  State<DeploymentsPage> createState() => _DeploymentsPageState();
}

class _DeploymentsPageState extends State<DeploymentsPage> {
  int _selectedTab = 0;
  bool _isLoadingPages = false;
  bool _isLoadingDeployments = false;
  Map<String, dynamic>? _pagesInfo;
  List<Map<String, dynamic>> _deployments = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant DeploymentsPage oldWidget) {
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
      _isLoadingPages = true;
      _isLoadingDeployments = true;
    });

    final pInfo = await GitHubApiService.fetchPagesInfo(owner, repo);
    final dList = await GitHubApiService.fetchDeployments(owner, repo);

    if (mounted) {
      setState(() {
        _pagesInfo = pInfo;
        _deployments = dList;
        _isLoadingPages = false;
        _isLoadingDeployments = false;
      });
    }
  }

  Future<void> _deletePages() async {
    if (widget.activeRepo == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => ContentDialog(
        title: const Text('Unpublish GitHub Pages?'),
        content: const Text('This will delete the active GitHub Pages site for this repository.'),
        actions: [
          Button(child: const Text('Cancel'), onPressed: () => Navigator.of(ctx).pop(false)),
          FilledButton(
            style: ButtonStyle(backgroundColor: WidgetStateProperty.all(Colors.red)),
            child: const Text('Unpublish'),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await GitHubApiService.deletePagesSite(widget.activeRepo!.owner, widget.activeRepo!.repo);
      if (mounted && success) {
        setState(() => _pagesInfo = null);
      }
    }
  }

  Future<void> _deleteDeploymentItem(int id) async {
    if (widget.activeRepo == null) return;
    await GitHubApiService.markDeploymentInactive(widget.activeRepo!.owner, widget.activeRepo!.repo, id);
    final ok = await GitHubApiService.deleteDeployment(widget.activeRepo!.owner, widget.activeRepo!.repo, id);
    if (ok && mounted) {
      setState(() {
        _deployments.removeWhere((d) => d['id'] == id);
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
            Icon(FluentIcons.globe, color: AppTheme.pastelTeal, size: 20),
            const SizedBox(width: 10),
            Text(
              'Pages & Deployment Control',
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
                  _buildTabButton(0, 'GitHub Pages', FluentIcons.globe),
                  _buildTabButton(1, 'Deployments (${_deployments.length})', FluentIcons.history),
                ],
              ),
            ),
          ],
        ),
      ),
      content: Padding(
        padding: const EdgeInsets.all(20.0),
        child: _selectedTab == 0 ? _buildPagesTab() : _buildDeploymentsTab(),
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

  Widget _buildPagesTab() {
    if (_isLoadingPages) {
      return const Center(child: ProgressRing());
    }

    if (_pagesInfo == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(FluentIcons.globe, size: 48, color: AppTheme.textSecondary),
            const SizedBox(height: 12),
            Text('No Active GitHub Pages Site', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
            const SizedBox(height: 6),
            Text('This repository does not currently have a published GitHub Pages site.', style: TextStyle(color: AppTheme.textSecondary)),
          ],
        ),
      );
    }

    final htmlUrl = _pagesInfo!['html_url'] ?? '';
    final status = _pagesInfo!['status'] ?? 'active';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          backgroundColor: AppTheme.darkCardSurface,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Icon(FluentIcons.check_mark, color: AppTheme.pastelGreen, size: 32),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('GitHub Pages is Live', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
                      const SizedBox(height: 4),
                      Text(htmlUrl, style: TextStyle(color: AppTheme.pastelTeal, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text('Status: $status', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
                Button(
                  style: ButtonStyle(backgroundColor: WidgetStateProperty.all(const Color(0x33FF0000))),
                  onPressed: _deletePages,
                  child: Text('Unpublish Pages', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDeploymentsTab() {
    if (_isLoadingDeployments) {
      return const Center(child: ProgressRing());
    }

    if (_deployments.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(FluentIcons.history, size: 48, color: AppTheme.textSecondary),
            const SizedBox(height: 12),
            Text('No Active Deployments', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
            const SizedBox(height: 6),
            Text('Deployment records will appear here as builds occur.', style: TextStyle(color: AppTheme.textSecondary)),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _deployments.length,
      itemBuilder: (context, index) {
        final d = _deployments[index];
        final id = d['id'] as int;
        final env = d['environment'] ?? 'production';
        final created = d['created_at'] ?? '';

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          child: Card(
            backgroundColor: AppTheme.darkCardSurface,
            child: ListTile(
              leading: Icon(FluentIcons.server_enviroment, color: AppTheme.pastelLavender),
              title: Text('Deployment #$id ($env)', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary)),
              subtitle: Text('Created: $created', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              trailing: IconButton(
                icon: Icon(FluentIcons.delete, size: 14, color: Colors.red),
                onPressed: () => _deleteDeploymentItem(id),
              ),
            ),
          ),
        );
      },
    );
  }
}
