import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../domain/entities/acclimatization.dart';
import '../../controllers/acclimatization_controller.dart';

class LogCheckInSheet extends StatefulWidget {
  final String tripId;

  const LogCheckInSheet({super.key, required this.tripId});

  @override
  State<LogCheckInSheet> createState() => _LogCheckInSheetState();
}

class _LogCheckInSheetState extends State<LogCheckInSheet> {
  final _formKey = GlobalKey<FormState>();
  final _checkpointController = TextEditingController();
  final _altitudeController = TextEditingController();
  final _spo2Controller = TextEditingController(text: '92');
  final _hrController = TextEditingController(text: '78');
  final _hydrationController = TextEditingController(text: '3.5');
  final _notesController = TextEditingController();

  int _headacheScore = 0;
  int _giScore = 0;
  int _fatigueScore = 0;
  int _dizzinessScore = 0;
  final Set<EmergencySymptomFlag> _redFlags = {};

  @override
  void initState() {
    super.initState();
    final ctrl = Get.find<AcclimatizationController>();
    _altitudeController.text = ctrl.liveAltitudeMeters.value.toStringAsFixed(0);
  }

  @override
  void dispose() {
    _checkpointController.dispose();
    _altitudeController.dispose();
    _spo2Controller.dispose();
    _hrController.dispose();
    _hydrationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  int get _liveLlsScore =>
      _headacheScore + _giScore + _fatigueScore + _dizzinessScore;

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ctrl = Get.find<AcclimatizationController>();
    final alt = double.tryParse(_altitudeController.text.trim()) ?? 0.0;
    final spo2 = int.tryParse(_spo2Controller.text.trim()) ?? 95;
    final hr = int.tryParse(_hrController.text.trim()) ?? 75;
    final hydration = double.tryParse(_hydrationController.text.trim()) ?? 3.0;

    final ok = await ctrl.logCheckIn(
      tripId: widget.tripId,
      checkpointName: _checkpointController.text.trim(),
      altitudeMeters: alt,
      spo2Percent: spo2,
      heartRateBpm: hr,
      headacheScore: _headacheScore,
      giScore: _giScore,
      fatigueScore: _fatigueScore,
      dizzinessScore: _dizzinessScore,
      redFlags: _redFlags.toList(),
      hydrationLiters: hydration,
      notes: _notesController.text.trim(),
    );

    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<AcclimatizationController>();
    final colorScheme = Theme.of(context).colorScheme;
    final hasEmergency = _redFlags.isNotEmpty;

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
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Log Altitude Check-In',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: hasEmergency
                            ? colorScheme.errorContainer
                            : colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        hasEmergency ? 'EMERGENCY' : 'LLS $_liveLlsScore/12',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: hasEmergency
                              ? colorScheme.onErrorContainer
                              : colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _checkpointController,
                  decoration: const InputDecoration(
                    labelText: 'Checkpoint / Camp Name',
                    hintText: 'e.g. Base Camp Alpha',
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Enter checkpoint name';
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
                        controller: _altitudeController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Altitude (m)',
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) {
                          final parsed = double.tryParse(val?.trim() ?? '');
                          if (parsed == null || parsed < 0 || parsed > 9000) {
                            return '0 to 9000 m';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 4,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            _altitudeController.text = ctrl
                                .liveAltitudeMeters
                                .value
                                .toStringAsFixed(0);
                          });
                        },
                        icon: const Icon(Icons.sensors, size: 15),
                        label: const Text(
                          'Live Alt',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _spo2Controller,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'SpO2 (%)',
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) {
                          final parsed = int.tryParse(val?.trim() ?? '');
                          if (parsed == null || parsed < 40 || parsed > 100) {
                            return '40-100';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _hrController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'HR (bpm)',
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) {
                          final parsed = int.tryParse(val?.trim() ?? '');
                          if (parsed == null || parsed < 30 || parsed > 220) {
                            return '30-220';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _hydrationController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Water (L)',
                          border: OutlineInputBorder(),
                        ),
                        validator: (val) {
                          final parsed = double.tryParse(val?.trim() ?? '');
                          if (parsed == null || parsed < 0 || parsed > 12) {
                            return '0-12 L';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  '2018 Lake Louise AMS Symptoms (0 = None, 3 = Severe)',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                _buildSymptomSelector(
                  label: 'Headache (required >= 1 for AMS)',
                  value: _headacheScore,
                  onChanged: (v) => setState(() => _headacheScore = v),
                  colorScheme: colorScheme,
                ),
                _buildSymptomSelector(
                  label: 'GI Distress (Nausea / Loss of Appetite)',
                  value: _giScore,
                  onChanged: (v) => setState(() => _giScore = v),
                  colorScheme: colorScheme,
                ),
                _buildSymptomSelector(
                  label: 'Fatigue / Weakness',
                  value: _fatigueScore,
                  onChanged: (v) => setState(() => _fatigueScore = v),
                  colorScheme: colorScheme,
                ),
                _buildSymptomSelector(
                  label: 'Dizziness / Lightheadedness',
                  value: _dizzinessScore,
                  onChanged: (v) => setState(() => _dizzinessScore = v),
                  colorScheme: colorScheme,
                ),
                const SizedBox(height: 10),
                Text(
                  'HACE / HAPE Emergency Red Flags',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.error,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: EmergencySymptomFlag.values.map((flag) {
                    final selected = _redFlags.contains(flag);
                    return FilterChip(
                      label: Text(
                        flag.shortTag,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? colorScheme.onErrorContainer
                              : colorScheme.onSurface,
                        ),
                      ),
                      selected: selected,
                      selectedColor: colorScheme.errorContainer,
                      visualDensity: VisualDensity.compact,
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            _redFlags.add(flag);
                          } else {
                            _redFlags.remove(flag);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Field Notes (Optional)',
                    hintText: 'Sleep quality, medication, acclimatization walk',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                  ),
                  child: const Text(
                    'Save Altitude Check-In',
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

  Widget _buildSymptomSelector({
    required String label,
    required int value,
    required ValueChanged<int> onChanged,
    required ColorScheme colorScheme,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Wrap(
            spacing: 4,
            children: List.generate(4, (score) {
              final selected = value == score;
              return ChoiceChip(
                label: Text('$score'),
                selected: selected,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                selectedColor: colorScheme.primary,
                labelStyle: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? colorScheme.onPrimary
                      : colorScheme.onSurface,
                ),
                onSelected: (_) => onChanged(score),
              );
            }),
          ),
        ],
      ),
    );
  }
}
