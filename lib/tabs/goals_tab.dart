import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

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

  final NumberFormat formatter = NumberFormat('#,##0.00');

  final List<Map<String, dynamic>> goals = [];

  String selectedFilter = 'All';

  final List<String> categories = [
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

  double get totalSaved => goals.fold<double>(
        0,
        (sum, goal) => sum + (goal['saved'] as double),
      );

  double get totalTarget => goals.fold<double>(
        0,
        (sum, goal) => sum + (goal['target'] as double),
      );

  bool isCompleted(Map<String, dynamic> goal) {
    return goal['saved'] >= goal['target'];
  }

  int get completedCount => goals.where(isCompleted).length;

  int get activeCount => goals.length - completedCount;

  List<Map<String, dynamic>> get filteredGoals {
    switch (selectedFilter) {
      case 'Active':
        return goals.where((goal) => !isCompleted(goal)).toList();

      case 'Completed':
        return goals.where(isCompleted).toList();

      default:
        return goals;
    }
  }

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              _buildSummary(),
              const SizedBox(height: 16),
              _buildStatistics(),
              const SizedBox(height: 24),
              Text(
                'My Goals',
                style: TextStyle(
                  color: textColor,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              _buildFilters(),
              const SizedBox(height: 16),
              if (filteredGoals.isEmpty)
                _buildEmptyState()
              else
                ...filteredGoals.map(_buildGoalCard),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================
  // HEADER
  // =====================================

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Savings Goals',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Make your dreams a reality',
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        ElevatedButton.icon(
          onPressed: () => _showGoalForm(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('New Goal'),
          style: ElevatedButton.styleFrom(
            backgroundColor: green,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
      ],
    );
  }

  // =====================================
  // SUMMARY CARD
  // =====================================

  Widget _buildSummary() {
    final progress = totalTarget == 0
        ? 0.0
        : (totalSaved / totalTarget).clamp(0.0, 1.0).toDouble();

    return Container(
      width: double.infinity,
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
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Total Savings',
                  style: TextStyle(
                    color: lightGreen,
                    fontSize: 15,
                  ),
                ),
              ),
              Icon(
                Icons.savings_outlined,
                color: lightGreen,
                size: 30,
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              money(totalSaved),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 22),
          TweenAnimationBuilder<double>(
            tween: Tween(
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
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation(lightGreen),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Target: ${money(totalTarget)}',
                  style: const TextStyle(
                    color: lightGreen,
                    fontSize: 13,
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
        ],
      ),
    );
  }

  // =====================================
  // STATISTICS
  // =====================================

  Widget _buildStatistics() {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            'Total Goals',
            goals.length,
            Icons.flag_outlined,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            'Active',
            activeCount,
            Icons.track_changes_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            'Completed',
            completedCount,
            Icons.check_circle_outline,
          ),
        ),
      ],
    );
  }

  Widget _statCard(
    String title,
    int count,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 18,
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: green,
            size: 27,
          ),
          const SizedBox(height: 10),
          Text(
            '$count',
            style: TextStyle(
              color: textColor,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================
  // FILTERS
  // =====================================

  Widget _buildFilters() {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        'All',
        'Active',
        'Completed',
      ].map((filter) {
        final selected = selectedFilter == filter;

        return ChoiceChip(
          label: Text(filter),
          selected: selected,
          showCheckmark: false,
          selectedColor: green,
          backgroundColor: cardColor,
          labelStyle: TextStyle(
            color: selected ? Colors.white : textColor,
          ),
          onSelected: (_) {
            setState(() {
              selectedFilter = filter;
            });
          },
        );
      }).toList(),
    );
  }

  // =====================================
  // GOAL CARD
  // =====================================

  Widget _buildGoalCard(Map<String, dynamic> goal) {
    final saved = goal['saved'] as double;
    final target = goal['target'] as double;
    final completed = isCompleted(goal);

    final remaining = (target - saved).clamp(0.0, target).toDouble();

    final progress = (saved / target).clamp(0.0, 1.0).toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF304332) : softGreen,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  categoryIcon(goal['category']),
                  color: green,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal['name'],
                      style: TextStyle(
                        color: textColor,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Target: ${DateFormat('dd MMM yyyy').format(goal['date'] as DateTime)}',
                      style: TextStyle(
                        color: mutedColor,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _showGoalForm(existingGoal: goal);
                  }

                  if (value == 'delete') {
                    _deleteGoal(goal);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit Goal'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete Goal'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            money(saved),
            style: TextStyle(
              color: textColor,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'of ${money(target)}',
            style: TextStyle(color: mutedColor),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 11,
              backgroundColor: green.withValues(alpha: 0.15),
              valueColor: const AlwaysStoppedAnimation(green),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Remaining: ${money(remaining)}',
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                '${(progress * 100).toStringAsFixed(0)}%',
                style: const TextStyle(
                  color: green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (completed)
            const Center(
              child: Text(
                'Goal Completed!',
                style: TextStyle(
                  color: green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _addSavings(goal),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Savings'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // =====================================
  // ADD / EDIT GOAL
  // =====================================

  Future<void> _showGoalForm({
    Map<String, dynamic>? existingGoal,
  }) async {
    final nameController = TextEditingController(
      text: existingGoal?['name'] as String? ?? '',
    );

    final targetController = TextEditingController(
      text: existingGoal?['target']?.toString() ?? '',
    );

    String category = existingGoal?['category'] as String? ?? categories.first;

    DateTime targetDate = existingGoal?['date'] as DateTime? ??
        DateTime.now().add(const Duration(days: 30));

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              backgroundColor: cardColor,
              title: Text(
                existingGoal == null
                    ? 'Create Savings Goal'
                    : 'Edit Savings Goal',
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
                          decoration: _inputDecoration('Goal Name'),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Enter goal name';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          initialValue: category,
                          decoration: _inputDecoration('Category'),
                          items: categories.map((item) {
                            return DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              updateDialog(() {
                                category = value;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: targetController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: _inputDecoration('Target Amount'),
                          validator: (value) {
                            final amount = double.tryParse(value ?? '');

                            if (amount == null ||
                                !amount.isFinite ||
                                amount <= 0) {
                              return 'Enter a valid amount';
                            }

                            final saved =
                                existingGoal?['saved'] as double? ?? 0.0;

                            if (amount < saved) {
                              return 'Target cannot be below savings';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.calendar_month_outlined,
                            color: green,
                          ),
                          title: const Text('Target Date'),
                          subtitle: Text(
                            DateFormat('dd MMM yyyy').format(targetDate),
                          ),
                          onTap: () async {
                            final today = DateUtils.dateOnly(
                              DateTime.now(),
                            );

                            final firstDate =
                                targetDate.isBefore(today) ? targetDate : today;

                            final picked = await showDatePicker(
                              context: context,
                              initialDate: targetDate,
                              firstDate: firstDate,
                              lastDate: DateTime(2100),
                            );

                            if (picked != null && context.mounted) {
                              updateDialog(() {
                                targetDate = picked;
                              });
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    if (!formKey.currentState!.validate()) {
                      return;
                    }

                    Navigator.pop(dialogContext, {
                      'name': nameController.text.trim(),
                      'category': category,
                      'target': double.parse(targetController.text),
                      'saved': existingGoal?['saved'] ?? 0.0,
                      'date': targetDate,
                    });
                  },
                  child: Text(
                    existingGoal == null ? 'Create Goal' : 'Save Changes',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (mounted && result != null) {
      setState(() {
        if (existingGoal == null) {
          goals.add(result);
        } else {
          existingGoal.addAll(result);
        }

        selectedFilter = 'All';
      });
    }

    await Future<void>.delayed(
      const Duration(milliseconds: 300),
    );

    nameController.dispose();
    targetController.dispose();
  }

  // =====================================
  // ADD SAVINGS
  // =====================================

  Future<void> _addSavings(
    Map<String, dynamic> goal,
  ) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final remaining = (goal['target'] as double) - (goal['saved'] as double);

    final amount = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Text('Add Savings'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: _inputDecoration('Savings Amount'),
              validator: (value) {
                final amount = double.tryParse(value ?? '');

                if (amount == null || !amount.isFinite || amount <= 0) {
                  return 'Enter a valid amount';
                }

                if (amount > remaining) {
                  return 'Amount exceeds remaining target';
                }

                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(
                    dialogContext,
                    double.parse(controller.text),
                  );
                }
              },
              child: const Text('Add Savings'),
            ),
          ],
        );
      },
    );

    if (mounted && amount != null) {
      setState(() {
        goal['saved'] = ((goal['saved'] as double) + amount)
            .clamp(0.0, goal['target'] as double)
            .toDouble();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: darkGreen,
          content: Text(
            isCompleted(goal)
                ? 'Congratulations! Goal completed!'
                : 'Savings added successfully',
          ),
        ),
      );
    }

    await Future<void>.delayed(
      const Duration(milliseconds: 300),
    );

    controller.dispose();
  }

  // =====================================
  // DELETE GOAL
  // =====================================

  Future<void> _deleteGoal(
    Map<String, dynamic> goal,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Goal'),
          content: Text(
            'Do you want to delete ${goal['name']}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (mounted && confirmed == true) {
      setState(() {
        goals.remove(goal);
      });
    }
  }

  // =====================================
  // INPUT DECORATION
  // =====================================

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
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

  // =====================================
  // EMPTY STATE
  // =====================================

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.savings_outlined,
            color: green,
            size: 65,
          ),
          const SizedBox(height: 18),
          Text(
            'No goals found',
            style: TextStyle(
              color: textColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first savings goal',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedColor,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => _showGoalForm(),
            icon: const Icon(Icons.add),
            label: const Text('Create Goal'),
            style: ElevatedButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
