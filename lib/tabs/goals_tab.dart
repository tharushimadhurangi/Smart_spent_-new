import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/goal_model.dart';
import '../providers/goal_provider.dart';

class GoalsTab extends StatefulWidget {
  const GoalsTab({super.key});

  @override
  State<GoalsTab> createState() => _GoalsTabState();
}

class _GoalsTabState extends State<GoalsTab> {
  static const green = Color(0xFF65AD42);
  static const darkGreen = Color(0xFF24492F);
  static const lightGreen = Color(0xFFCDE8BD);
  static const secondaryGreen = Color(0xFF477A3C);
  static const softGreen = Color(0xFFEAF5E3);

  final formatter = NumberFormat('#,##0.00');

  String selectedFilter = 'All';

  final categories = [
    'Emergency Fund',
    'Education',
    'Travel',
    'Vehicle',
    'House',
    'Electronics',
    'Wedding',
    'Other',
  ];

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  Color get backgroundColor =>
      isDark ? const Color(0xFF111B15) : const Color(0xFFF3F7EF);

  Color get cardColor => isDark ? const Color(0xFF202C24) : Colors.white;

  Color get textColor => isDark ? Colors.white : const Color(0xFF243329);

  Color get mutedColor =>
      isDark ? const Color(0xFFABB9AD) : const Color(0xFF84927F);

  String money(double amount) {
    return 'Rs. ${formatter.format(amount)}';
  }

  IconData categoryIcon(String category) {
    switch (category) {
      case 'Emergency Fund':
        return Icons.health_and_safety_outlined;
      case 'Education':
        return Icons.school_outlined;
      case 'Travel':
        return Icons.flight_takeoff_rounded;
      case 'Vehicle':
        return Icons.directions_car_outlined;
      case 'House':
        return Icons.home_outlined;
      case 'Electronics':
        return Icons.laptop_mac_rounded;
      case 'Wedding':
        return Icons.favorite_border_rounded;
      default:
        return Icons.savings_outlined;
    }
  }

  // ==========================================
  // MAIN GOALS PAGE
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GoalProvider>();

    final goals = provider.filterGoals(selectedFilter);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: provider.isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: green,
                ),
              )
            : RefreshIndicator(
                color: green,
                onRefresh: () async {
                  provider.loadGoals();
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(18),
                  children: [
                    _buildHeader(provider),
                    const SizedBox(height: 22),
                    if (provider.error != null) _buildError(provider),
                    _buildSummary(provider),
                    const SizedBox(height: 18),
                    _buildStatistics(provider),
                    const SizedBox(height: 26),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Savings Goals',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                        ),
                        Text(
                          '${goals.length} Goals',
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    _buildFilters(),
                    const SizedBox(height: 18),
                    if (goals.isEmpty)
                      _buildEmptyState(provider)
                    else
                      ...goals.map(
                        (goal) => _buildGoalCard(goal, provider),
                      ),
                    const SizedBox(height: 25),
                  ],
                ),
              ),
      ),
    );
  }

  // ==========================================
  // HEADER
  // ==========================================

  Widget _buildHeader(GoalProvider provider) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Goals',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Small savings. Big dreams.',
                style: TextStyle(
                  fontSize: 13,
                  color: mutedColor,
                ),
              ),
            ],
          ),
        ),
        ElevatedButton.icon(
          onPressed: provider.isSaving ? null : () => _showGoalForm(),
          style: ElevatedButton.styleFrom(
            backgroundColor: green,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.add_rounded),
          label: const Text('New Goal'),
        ),
      ],
    );
  }

  // ==========================================
  // TOTAL SAVINGS SUMMARY
  // ==========================================

  Widget _buildSummary(GoalProvider provider) {
    final progress = provider.totalProgress;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            darkGreen,
            secondaryGreen,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: darkGreen.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total Savings',
                  style: TextStyle(
                    color: lightGreen,
                    fontSize: 15,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(
                    alpha: 0.12,
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                  size: 25,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              money(provider.totalSaved),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Target: ${money(provider.totalTarget)}',
                  style: const TextStyle(
                    color: lightGreen,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: 0,
              end: progress,
            ),
            duration: const Duration(milliseconds: 600),
            builder: (context, value, child) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 10,
                  backgroundColor: Colors.white.withValues(alpha: 0.18),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    lightGreen,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          Divider(
            color: Colors.white.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _summaryItem(
                  'Remaining',
                  money(provider.totalRemaining),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _summaryItem(
                  'Active Goals',
                  '${provider.activeCount}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: lightGreen,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // STATISTICS CARDS
  // ==========================================

  Widget _buildStatistics(GoalProvider provider) {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            'Total Goals',
            provider.totalGoals,
            Icons.flag_outlined,
            'All',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            'Active',
            provider.activeCount,
            Icons.track_changes_rounded,
            'Active',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            'Completed',
            provider.completedCount,
            Icons.check_circle_outline,
            'Completed',
          ),
        ),
      ],
    );
  }

  Widget _statCard(
    String title,
    int count,
    IconData icon,
    String filter,
  ) {
    final selected = selectedFilter == filter;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        setState(() {
          selectedFilter = filter;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 17,
        ),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? green : green.withValues(alpha: 0.12),
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: green.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: green,
                size: 24,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                title,
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // FILTER BUTTONS
  // ==========================================

  Widget _buildFilters() {
    final filters = [
      'All',
      'Active',
      'Completed',
    ];

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: filters.map((filter) {
          final selected = selectedFilter == filter;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  selectedFilter = filter;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: selected ? darkGreen : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    filter,
                    style: TextStyle(
                      color: selected ? Colors.white : mutedColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ==========================================
  // INDIVIDUAL GOAL CARD
  // ==========================================

  Widget _buildGoalCard(
    GoalModel goal,
    GoalProvider provider,
  ) {
    final progress = goal.progress;
    final completed = goal.isCompleted;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: green.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 53,
                height: 53,
                decoration: BoxDecoration(
                  color: green.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  categoryIcon(goal.category),
                  color: green,
                  size: 27,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      goal.category,
                      style: TextStyle(
                        color: mutedColor,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('dd MMM yyyy').format(goal.targetDate),
                      style: TextStyle(
                        color: mutedColor,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              _buildCircularProgress(progress),
              PopupMenuButton<String>(
                enabled: !provider.isSaving,
                color: cardColor,
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: mutedColor,
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    _showGoalForm(existingGoal: goal);
                  }

                  if (value == 'delete') {
                    _deleteGoal(goal);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 18,
                        ),
                        SizedBox(width: 10),
                        Text('Edit Goal'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                          size: 18,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Delete Goal',
                          style: TextStyle(
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _amountItem(
                  'Saved Amount',
                  money(goal.savedAmount),
                  green,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _amountItem(
                  'Target Amount',
                  money(goal.targetAmount),
                  textColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: 0,
              end: progress,
            ),
            duration: const Duration(milliseconds: 500),
            builder: (context, value, child) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: green.withValues(alpha: 0.12),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    green,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${money(goal.remainingAmount)} remaining',
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 12,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  completed ? 'Completed' : 'In Progress',
                  style: const TextStyle(
                    color: green,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (!completed) ...[
            const SizedBox(height: 15),
            _buildMonthlySuggestion(goal),
          ],
          const SizedBox(height: 16),
          if (completed)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: green.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.emoji_events_outlined,
                    color: green,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Goal Achieved!',
                    style: TextStyle(
                      color: green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: provider.isSaving ? null : () => _addSavings(goal),
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: green.withValues(alpha: 0.13),
                  foregroundColor: isDark ? lightGreen : darkGreen,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text(
                  'Add Savings',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _amountItem(
    String label,
    String amount,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: mutedColor,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            amount,
            style: TextStyle(
              color: color,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // CIRCULAR PROGRESS
  // ==========================================

  Widget _buildCircularProgress(double progress) {
    return SizedBox(
      width: 54,
      height: 54,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 50,
            height: 50,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: 0,
                end: progress,
              ),
              duration: const Duration(milliseconds: 600),
              builder: (context, value, child) {
                return CircularProgressIndicator(
                  value: value,
                  strokeWidth: 5,
                  strokeCap: StrokeCap.round,
                  backgroundColor: green.withValues(alpha: 0.12),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    green,
                  ),
                );
              },
            ),
          ),
          Text(
            '${(progress * 100).toStringAsFixed(0)}%',
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MONTHLY SAVINGS SUGGESTION
  // ==========================================

  Widget _buildMonthlySuggestion(GoalModel goal) {
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final deadline = DateTime(
      goal.targetDate.year,
      goal.targetDate.month,
      goal.targetDate.day,
    );

    final days = deadline.difference(today).inDays;

    final months = days > 0 ? (days / 30).ceil() : 1;

    final monthlyAmount = goal.remainingAmount / months;

    final message = days < 0
        ? 'Target date passed. Consider updating your goal.'
        : days == 0
            ? 'Your goal is due today.'
            : 'Save approximately ${money(monthlyAmount)} per month.';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: green.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lightbulb_outline,
            color: green,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: isDark ? lightGreen : darkGreen,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // CREATE / EDIT GOAL FORM
  // ==========================================

  Future<void> _showGoalForm({
    GoalModel? existingGoal,
  }) async {
    final result = await showDialog<_GoalFormResult>(
      context: context,
      builder: (dialogContext) {
        return _GoalFormDialog(
          existingGoal: existingGoal,
          categories: categories,
        );
      },
    );

    if (!mounted || result == null) return;

    final provider = context.read<GoalProvider>();

    bool success;

    if (existingGoal == null) {
      // Save new goal to Firebase.

      success = await provider.addGoal(
        name: result.name,
        category: result.category,
        targetAmount: result.targetAmount,
        targetDate: result.targetDate,
      );
    } else {
      // Update existing Firebase goal.

      success = await provider.updateGoal(
        existingGoal.copyWith(
          name: result.name,
          category: result.category,
          targetAmount: result.targetAmount,
          targetDate: result.targetDate,
        ),
      );
    }

    if (!mounted) return;

    if (success) {
      setState(() {
        selectedFilter = 'All';
      });
    }

    _showMessage(
      success
          ? existingGoal == null
              ? 'Goal created successfully'
              : 'Goal updated successfully'
          : provider.error ?? 'Unable to save goal',
      success,
    );
  }

  // ==========================================
  // ADD SAVINGS - FIREBASE
  // ==========================================

  Future<void> _addSavings(GoalModel goal) async {
    final amount = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        return _SavingsDialog(goal: goal);
      },
    );

    if (!mounted || amount == null) return;

    final provider = context.read<GoalProvider>();

    final success = await provider.addSavings(
      goal.id,
      amount,
    );

    if (!mounted) return;

    _showMessage(
      success
          ? 'Savings added successfully'
          : provider.error ?? 'Unable to add savings',
      success,
    );
  }

  // ==========================================
  // DELETE GOAL - FIREBASE
  // ==========================================

  Future<void> _deleteGoal(GoalModel goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text('Delete Goal'),
          content: Text(
            'Are you sure you want to delete '
            '${goal.name}? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    final provider = context.read<GoalProvider>();

    final success = await provider.deleteGoal(goal.id);

    if (!mounted) return;

    _showMessage(
      success
          ? 'Goal deleted successfully'
          : provider.error ?? 'Unable to delete goal',
      success,
    );
  }

  // ==========================================
  // SNACKBAR
  // ==========================================

  void _showMessage(
    String message,
    bool success,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: success ? darkGreen : Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        content: Text(message),
      ),
    );
  }

  // ==========================================
  // FIREBASE ERROR
  // ==========================================

  Widget _buildError(GoalProvider provider) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.error_outline,
                color: Colors.red,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Unable to complete operation',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            provider.error ?? 'Unknown error',
            style: TextStyle(
              color: textColor,
              fontSize: 12,
            ),
          ),
          TextButton(
            onPressed: provider.loadGoals,
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // EMPTY STATE
  // ==========================================

  Widget _buildEmptyState(GoalProvider provider) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Container(
            width: 85,
            height: 85,
            decoration: BoxDecoration(
              color: green.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.savings_outlined,
              color: green,
              size: 43,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            selectedFilter == 'All'
                ? 'No Goals Yet'
                : 'No $selectedFilter Goals',
            style: TextStyle(
              color: textColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            selectedFilter == 'All'
                ? 'Start saving for something important.'
                : 'Your matching goals will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedColor,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),
          if (selectedFilter == 'All')
            ElevatedButton.icon(
              onPressed: provider.isSaving ? null : () => _showGoalForm(),
              style: ElevatedButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 13,
                ),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create First Goal'),
            )
          else
            TextButton(
              onPressed: () {
                setState(() {
                  selectedFilter = 'All';
                });
              },
              child: const Text('View All Goals'),
            ),
        ],
      ),
    );
  }
}

// ==========================================
// GOAL FORM RESULT MODEL
// ==========================================

class _GoalFormResult {
  final String name;
  final String category;
  final double targetAmount;
  final DateTime targetDate;

  const _GoalFormResult({
    required this.name,
    required this.category,
    required this.targetAmount,
    required this.targetDate,
  });
}

// ==========================================
// CREATE / EDIT GOAL DIALOG
// ==========================================

class _GoalFormDialog extends StatefulWidget {
  final GoalModel? existingGoal;
  final List<String> categories;

  const _GoalFormDialog({
    required this.existingGoal,
    required this.categories,
  });

  @override
  State<_GoalFormDialog> createState() => _GoalFormDialogState();
}

class _GoalFormDialogState extends State<_GoalFormDialog> {
  static const green = Color(0xFF65AD42);

  final formKey = GlobalKey<FormState>();

  late final TextEditingController nameController;
  late final TextEditingController targetController;

  late String category;
  late DateTime targetDate;

  @override
  void initState() {
    super.initState();

    final goal = widget.existingGoal;

    nameController = TextEditingController(
      text: goal?.name ?? '',
    );

    targetController = TextEditingController(
      text: goal?.targetAmount.toStringAsFixed(2) ?? '',
    );

    category = goal?.category ?? widget.categories.first;

    if (!widget.categories.contains(category)) {
      category = widget.categories.first;
    }

    targetDate =
        goal?.targetDate ?? DateTime.now().add(const Duration(days: 30));
  }

  @override
  void dispose() {
    nameController.dispose();
    targetController.dispose();

    super.dispose();
  }

  InputDecoration decoration(
    String label,
    IconData icon,
  ) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(
        icon,
        color: green,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: green,
          width: 1.5,
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final firstDate = targetDate.isBefore(today) ? targetDate : today;

    final defaultLastDate = DateTime(now.year + 30);

    final lastDate =
        targetDate.isAfter(defaultLastDate) ? targetDate : defaultLastDate;

    final selected = await showDatePicker(
      context: context,
      initialDate: targetDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (!mounted || selected == null) return;

    setState(() {
      targetDate = selected;
    });
  }

  void _submit() {
    if (!formKey.currentState!.validate()) return;

    final amount = double.parse(
      targetController.text.trim().replaceAll(',', ''),
    );

    Navigator.pop(
      context,
      _GoalFormResult(
        name: nameController.text.trim(),
        category: category,
        targetAmount: amount,
        targetDate: targetDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existingGoal != null;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      title: Row(
        children: [
          const Icon(
            Icons.flag_outlined,
            color: green,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              editing ? 'Edit Goal' : 'Create New Goal',
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: decoration(
                    'Goal Name',
                    Icons.flag_outlined,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter goal name';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: decoration(
                    'Category',
                    Icons.category_outlined,
                  ),
                  isExpanded: true,
                  items: widget.categories.map((item) {
                    return DropdownMenuItem<String>(
                      value: item,
                      child: Text(item),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        category = value;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: targetController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: decoration(
                    'Target Amount (Rs.)',
                    Icons.account_balance_wallet_outlined,
                  ),
                  validator: (value) {
                    final amount = double.tryParse(
                      (value ?? '').trim().replaceAll(',', ''),
                    );

                    if (amount == null || !amount.isFinite || amount <= 0) {
                      return 'Enter a valid target amount';
                    }

                    final saved = widget.existingGoal?.savedAmount ?? 0;

                    if (amount < saved) {
                      return 'Target cannot be less than savings';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _selectDate,
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: decoration(
                      'Target Date',
                      Icons.calendar_month_outlined,
                    ),
                    child: Text(
                      DateFormat('dd MMM yyyy').format(targetDate),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: green,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            editing ? 'Update Goal' : 'Create Goal',
          ),
        ),
      ],
    );
  }
}

// ==========================================
// ADD SAVINGS DIALOG
// ==========================================

class _SavingsDialog extends StatefulWidget {
  final GoalModel goal;

  const _SavingsDialog({
    required this.goal,
  });

  @override
  State<_SavingsDialog> createState() => _SavingsDialogState();
}

class _SavingsDialogState extends State<_SavingsDialog> {
  static const green = Color(0xFF65AD42);

  final controller = TextEditingController();
  final formKey = GlobalKey<FormState>();

  final formatter = NumberFormat('#,##0.00');

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final goal = widget.goal;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      title: const Row(
        children: [
          Icon(
            Icons.savings_outlined,
            color: green,
          ),
          SizedBox(width: 10),
          Text('Add Savings'),
        ],
      ),
      content: SizedBox(
        width: 380,
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                goal.name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Remaining: Rs. '
                '${formatter.format(goal.remainingAmount)}',
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: controller,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Savings Amount (Rs.)',
                  prefixIcon: const Icon(
                    Icons.payments_outlined,
                    color: green,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: green,
                      width: 1.5,
                    ),
                  ),
                ),
                validator: (value) {
                  final amount = double.tryParse(
                    (value ?? '').trim().replaceAll(',', ''),
                  );

                  if (amount == null || !amount.isFinite || amount <= 0) {
                    return 'Enter a valid amount';
                  }

                  if (amount > goal.remainingAmount) {
                    return 'Amount exceeds remaining target';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final amount in [
                    1000.0,
                    5000.0,
                    10000.0,
                  ])
                    if (amount <= goal.remainingAmount)
                      ActionChip(
                        label: Text(
                          'Rs. ${amount.toStringAsFixed(0)}',
                        ),
                        onPressed: () {
                          controller.text = amount.toStringAsFixed(0);
                        },
                      ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: green,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () {
            if (!formKey.currentState!.validate()) return;

            final amount = double.parse(
              controller.text.trim().replaceAll(',', ''),
            );

            Navigator.pop(context, amount);
          },
          child: const Text('Add Savings'),
        ),
      ],
    );
  }
}
