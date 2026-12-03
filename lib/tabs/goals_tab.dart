
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class SavingsGoal {
  String name;
  double targetAmount;
  double savedAmount;
  DateTime targetDate;
  IconData icon;

  SavingsGoal({
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    required this.targetDate,
    required this.icon,
  });
}

class GoalsPage extends StatefulWidget {
  const GoalsPage({super.key});

  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  final List<SavingsGoal> _goals = [
    SavingsGoal(
      name: 'New Laptop',
      targetAmount: 250000,
      savedAmount: 150000,
      targetDate: DateTime(2027, 6, 30),
      icon: Icons.laptop_mac_rounded,
    ),
    SavingsGoal(
      name: 'Dream Vacation',
      targetAmount: 150000,
      savedAmount: 45000,
      targetDate: DateTime(2027, 8, 15),
      icon: Icons.flight_rounded,
    ),
    SavingsGoal(
      name: 'Emergency Fund',
      targetAmount: 100000,
      savedAmount: 75000,
      targetDate: DateTime(2027, 3, 31),
      icon: Icons.shield_rounded,
    ),
  ];

  double get totalSaved =>
      _goals.fold(0, (sum, goal) => sum + goal.savedAmount);

  double get totalTarget =>
      _goals.fold(0, (sum, goal) => sum + goal.targetAmount);

  String formatAmount(double amount) {
    return 'Rs. ${amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    )}';
  }

  void _showAddGoalDialog() {
    final nameController = TextEditingController();
    final targetController = TextEditingController();
    final savedController = TextEditingController();

    DateTime selectedDate = DateTime.now().add(
      const Duration(days: 90),
    );

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Theme.of(context).cardTheme.color,
              title: Text(
                'Create Savings Goal',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Goal Name',
                        hintText: 'e.g. Buy a Laptop',
                        prefixIcon: Icon(Icons.flag_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: targetController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Target Amount',
                        prefixIcon: Icon(Icons.currency_exchange),
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: savedController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Already Saved Amount',
                        prefixIcon: Icon(Icons.savings_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),

                    OutlinedButton.icon(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2035),
                        );

                        if (date != null) {
                          setDialogState(() {
                            selectedDate = date;
                          });
                        }
                      },
                      icon: const Icon(Icons.calendar_month),
                      label: Text(
                        'Target: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final target =
                        double.tryParse(targetController.text) ?? 0;

                    final saved =
                        double.tryParse(savedController.text) ?? 0;

                    if (nameController.text.trim().isEmpty ||
                        target <= 0 ||
                        saved < 0 ||
                        saved > target) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please enter valid goal details.',
                          ),
                        ),
                      );
                      return;
                    }

                    setState(() {
                      _goals.add(
                        SavingsGoal(
                          name: nameController.text.trim(),
                          targetAmount: target,
                          savedAmount: saved,
                          targetDate: selectedDate,
                          icon: Icons.savings_rounded,
                        ),
                      );
                    });

                    Navigator.pop(dialogContext);

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Savings goal created successfully!'),
                      ),
                    );
                  },
                  child: const Text('Create Goal'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _addSavings(SavingsGoal goal) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add Savings'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Amount',
              prefixIcon: Icon(Icons.add_circle_outline),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final amount = double.tryParse(controller.text);

                if (amount == null || amount <= 0 ||
                    goal.savedAmount + amount > goal.targetAmount) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a valid amount.'),
                    ),
                  );
                  return;
                }

                setState(() {
                  goal.savedAmount += amount;
                });

                Navigator.pop(dialogContext);
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSummaryCard() {
    final progress = totalTarget == 0
        ? 0.0
        : (totalSaved / totalTarget).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.savings_rounded, color: Colors.white),
              SizedBox(width: 9),
              Text(
                'Total Savings',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            formatAmount(totalSaved),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 29,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'of ${formatAmount(totalTarget)} target',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: Colors.white30,
              valueColor: const AlwaysStoppedAnimation<Color>(
                Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${(progress * 100).toStringAsFixed(1)}% of your total goals achieved',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(SavingsGoal goal) {
    final progress =
        (goal.savedAmount / goal.targetAmount).clamp(0.0, 1.0);

    final remaining = goal.targetAmount - goal.savedAmount;

    final completed = remaining == 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    goal.icon,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Target: ${goal.targetDate.day}/${goal.targetDate.month}/${goal.targetDate.year}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'delete') {
                      setState(() => _goals.remove(goal));
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete Goal'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 22),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Saved Amount',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  '${(progress * 100).toStringAsFixed(0)}%',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 9,
                backgroundColor: AppColors.border,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 14),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatAmount(goal.savedAmount),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Saved',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatAmount(goal.targetAmount),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Target',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 15),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                completed
                    ? 'Congratulations! Goal completed!'
                    : 'Remaining: ${formatAmount(remaining)}',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: 13),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: completed ? null : () => _addSavings(goal),
                icon: const Icon(Icons.add),
                label: const Text('Add Savings'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Savings Goals'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddGoalDialog,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Goal'),
      ),
      body: SafeArea(
        child: _goals.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.savings_outlined,
                      size: 65,
                      color: AppColors.mutedText,
                    ),
                    const SizedBox(height: 15),
                    Text(
                      'No Savings Goals Yet',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Create your first savings goal!',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(18, 15, 18, 90),
                children: [
                  _buildSummaryCard(),
                  const SizedBox(height: 25),

                  Text(
                    'My Goals',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Track your savings and achieve your dreams.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),

                  ..._goals.map(_buildGoalCard),
                ],
              ),
      ),
    );
  }
}

