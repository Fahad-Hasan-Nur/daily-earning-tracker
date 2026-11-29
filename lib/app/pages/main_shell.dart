import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/record_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/transaction_form.dart';
import 'analytics_page.dart';
import 'home_page.dart';
import 'loans_page.dart';
import 'profile_page.dart';

/// The signed-in app: four tabs, a bottom nav bar and a quick-add button.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _dashboardTab = 0;
  static const _analyticsTab = 1;
  static const _loansTab = 2;
  static const _profileTab = 3;

  int _tab = _dashboardTab;
  ReportPeriod _period = ReportPeriod.monthly;

  /// Bumped after a quick add, so a report on screen fetches its data again.
  int _dataVersion = 0;

  @override
  void initState() {
    super.initState();
    Get.put(RecordController());
  }

  @override
  void dispose() {
    // The shell only goes away on sign-out. The controller's data and
    // listeners belong to that user, so whoever signs in next needs a fresh one.
    Get.delete<RecordController>();
    super.dispose();
  }

  void _openTab(int tab) => setState(() => _tab = tab);

  void _openReport(ReportPeriod period) {
    setState(() {
      _tab = _analyticsTab;
      _period = period;
    });
  }

  void _openProfile() => _openTab(_profileTab);

  Future<void> _quickAdd() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: TransactionForm(
            onSubmitted: () => Navigator.of(sheetContext).pop(),
            onSaved: () {
              if (mounted) setState(() => _dataVersion++);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: switch (_tab) {
        _dashboardTab => HomePage(
          onOpenReport: _openReport,
          onOpenLoans: () => _openTab(_loansTab),
          onOpenProfile: _openProfile,
        ),
        _analyticsTab => AnalyticsPage(
          key: ValueKey(_dataVersion),
          period: _period,
          onPeriodChanged: (period) => setState(() => _period = period),
          onOpenProfile: _openProfile,
        ),
        _loansTab => LoansPage(embedded: true, onOpenProfile: _openProfile),
        _ => const ProfilePage(),
      },
      floatingActionButton: _QuickAddButton(onPressed: _quickAdd),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _NavBar(selected: _tab, onSelected: _openTab),
    );
  }
}

class _QuickAddButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _QuickAddButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.indigoGlow.withValues(alpha: 0.45),
            blurRadius: 24,
            spreadRadius: -2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: FloatingActionButton(
        onPressed: onPressed,
        tooltip: 'Add transaction',
        elevation: 0,
        highlightElevation: 0,
        shape: const CircleBorder(),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        child: const Icon(Icons.add_rounded, size: 30),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelected;

  const _NavBar({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceLowest,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _item(0, Icons.dashboard_outlined, 'Dashboard'),
              _item(1, Icons.insights_rounded, 'Analytics'),
              // Room for the quick-add button.
              const SizedBox(width: 72),
              _item(2, Icons.handshake_outlined, 'Loans'),
              _item(3, Icons.manage_accounts_outlined, 'Profile'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int index, IconData icon, String label) {
    final isSelected = index == selected;
    final color = isSelected ? AppColors.primary : AppColors.onSurfaceVariant;

    return Expanded(
      child: Semantics(
        selected: isSelected,
        button: true,
        child: InkResponse(
          onTap: () => onSelected(index),
          radius: 36,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                style: AppText.labelXs(
                  color: color,
                  weight: isSelected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
