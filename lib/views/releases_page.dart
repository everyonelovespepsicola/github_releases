import 'package:fluent_ui/fluent_ui.dart';
import '../models/repository_info.dart';
import '../theme.dart';
import 'create_release_view.dart';
import 'release_history_view.dart';

class ReleasesPage extends StatefulWidget {
  final RepositoryInfo? activeRepo;
  const ReleasesPage({Key? key, this.activeRepo}) : super(key: key);

  @override
  State<ReleasesPage> createState() => _ReleasesPageState();
}

class _ReleasesPageState extends State<ReleasesPage> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return ScaffoldPage(
      padding: EdgeInsets.zero,
      header: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        color: AppTheme.obsidianBackground,
        child: Row(
          children: [
            Icon(FluentIcons.rocket, color: AppTheme.pastelGreen, size: 20),
            const SizedBox(width: 10),
            Text(
              'Releases & Asset Publishing',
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
                  _buildTabButton(0, 'Draft & Publish', FluentIcons.add),
                  _buildTabButton(1, 'Release History', FluentIcons.history),
                ],
              ),
            ),
          ],
        ),
      ),
      content: IndexedStack(
        index: _selectedTab,
        children: [
          CreateReleaseView(
            activeRepo: widget.activeRepo,
            onReleaseCreated: () => setState(() => _selectedTab = 1),
          ),
          ReleaseHistoryView(activeRepo: widget.activeRepo),
        ],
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
}
