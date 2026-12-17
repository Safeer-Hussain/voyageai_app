import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../domain/entities/group_settlement.dart';
import '../../controllers/group_settlement_controller.dart';

class AddGroupExpenseSheet extends StatefulWidget {
  final String tripId;

  const AddGroupExpenseSheet({super.key, required this.tripId});

  @override
  State<AddGroupExpenseSheet> createState() => _AddGroupExpenseSheetState();
}

class _AddGroupExpenseSheetState extends State<AddGroupExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final Map<String, TextEditingController> _exactControllers = {};

  String _selectedCategory = 'Food';
  late String _selectedCurrency;
  late String _paidById;
  SplitMode _splitMode = SplitMode.equal;
  final Set<String> _selectedParticipantIds = {};
  String? _splitErrorText;

  @override
  void initState() {
    super.initState();
    final ctrl = Get.find<GroupSettlementController>();
    _selectedCurrency = ctrl.displayCurrency.value;
    _paidById = ctrl.travelers.isNotEmpty ? ctrl.travelers.first.id : '';
    for (final t in ctrl.travelers) {
      _selectedParticipantIds.add(t.id);
      _exactControllers[t.id] = TextEditingController(text: '0');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    for (final c in _exactControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _splitErrorText = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ctrl = Get.find<GroupSettlementController>();
    if (_paidById.isEmpty) {
      setState(() => _splitErrorText = 'Please select a payer.');
      return;
    }

    final totalAmount = double.tryParse(_amountController.text.trim()) ?? 0.0;

    if (_splitMode == SplitMode.equal) {
      if (_selectedParticipantIds.isEmpty) {
        setState(
          () => _splitErrorText =
              'Select at least one participant to split the expense.',
        );
        return;
      }
      final ok = await ctrl.addEqualSharedExpense(
        tripId: widget.tripId,
        title: _titleController.text.trim(),
        category: _selectedCategory,
        paidByTravelerId: _paidById,
        originalAmount: totalAmount,
        currencyCode: _selectedCurrency,
        participantIds: _selectedParticipantIds.toList(),
      );
      if (ok && mounted) Navigator.of(context).pop();
    } else {
      final Map<String, double> sharesOriginal = {};
      double sum = 0.0;
      for (final t in ctrl.travelers) {
        final raw = double.tryParse(_exactControllers[t.id]?.text ?? '0') ?? 0;
        if (raw < 0) {
          setState(
            () => _splitErrorText = 'Exact share amounts cannot be negative.',
          );
          return;
        }
        if (raw > 0) {
          sharesOriginal[t.id] = raw;
          sum += raw;
        }
      }

      if (sharesOriginal.isEmpty) {
        setState(
          () => _splitErrorText = 'Enter at least one positive share amount.',
        );
        return;
      }

      if ((sum - totalAmount).abs() > 0.05) {
        setState(
          () => _splitErrorText =
              'Exact shares sum (${sum.toStringAsFixed(2)}) must equal ${totalAmount.toStringAsFixed(2)} $_selectedCurrency.',
        );
        return;
      }

      final ok = await ctrl.addExactSharedExpense(
        tripId: widget.tripId,
        title: _titleController.text.trim(),
        category: _selectedCategory,
        paidByTravelerId: _paidById,
        originalAmount: totalAmount,
        currencyCode: _selectedCurrency,
        participantSharesOriginal: sharesOriginal,
      );
      if (ok && mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<GroupSettlementController>();
    final colorScheme = Theme.of(context).colorScheme;
    final parsedTotal = double.tryParse(_amountController.text.trim()) ?? 0.0;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Log Shared Group Expense',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Expense Title',
                    hintText: 'e.g. Base Camp Supplies & Permits',
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter expense title';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: TextFormField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Total Amount',
                          hintText: '0.00',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => setState(() {}),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Enter amount';
                          }
                          final parsed = double.tryParse(val.trim());
                          if (parsed == null || parsed <= 0) {
                            return 'Enter amount > 0';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 4,
                      child: DropdownButtonFormField<String>(
                        value: _selectedCurrency,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Currency',
                          border: OutlineInputBorder(),
                        ),
                        items: AppConstants.supportedCurrencies.map((c) {
                          return DropdownMenuItem(value: c, child: Text(c));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedCurrency = val);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _paidById.isNotEmpty ? _paidById : null,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Paid By',
                          border: OutlineInputBorder(),
                        ),
                        items: ctrl.travelers.map((t) {
                          return DropdownMenuItem(
                            value: t.id,
                            child: Text(
                              t.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _paidById = val);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          border: OutlineInputBorder(),
                        ),
                        items: GroupSettlementController.expenseCategories.map((
                          cat,
                        ) {
                          return DropdownMenuItem(
                            value: cat,
                            child: Text(cat, overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedCategory = val);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Split Strategy',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('Equal Split'),
                      selected: _splitMode == SplitMode.equal,
                      showCheckmark: false,
                      onSelected: (_) =>
                          setState(() => _splitMode = SplitMode.equal),
                    ),
                    ChoiceChip(
                      label: const Text('Exact Custom Split'),
                      selected: _splitMode == SplitMode.exact,
                      showCheckmark: false,
                      onSelected: (_) =>
                          setState(() => _splitMode = SplitMode.exact),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_splitMode == SplitMode.equal) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Participants (${_selectedParticipantIds.length})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      if (parsedTotal > 0 && _selectedParticipantIds.isNotEmpty)
                        Flexible(
                          child: Text(
                            '${(parsedTotal / _selectedParticipantIds.length).toStringAsFixed(2)} $_selectedCurrency / person',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: ctrl.travelers.map((t) {
                      final selected = _selectedParticipantIds.contains(t.id);
                      return FilterChip(
                        label: Text(t.name),
                        selected: selected,
                        onSelected: (val) {
                          setState(() {
                            if (val) {
                              _selectedParticipantIds.add(t.id);
                            } else {
                              _selectedParticipantIds.remove(t.id);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ] else ...[
                  Text(
                    'Enter exact share per traveler in $_selectedCurrency:',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...ctrl.travelers.map((t) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              t.name,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 120,
                            child: TextFormField(
                              controller: _exactControllers[t.id],
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                isDense: true,
                                suffixText: _selectedCurrency,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                if (_splitErrorText != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _splitErrorText!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                  ),
                  child: const Text(
                    'Save & Recalculate Matrix',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
