import 'package:flutter/material.dart';

import '../date_utils.dart';

/// Date + time (with seconds) picker; returns UTC instant in Beirut semantics.
Future<DateTime?> pickBeirutDateTime(
  BuildContext context, {
  required DateTime initialUtc,
}) async {
  final local = AppDateUtils.toBeirut(initialUtc);

  final pickedDate = await showDatePicker(
    context: context,
    initialDate: DateTime(local.year, local.month, local.day),
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
  );
  if (pickedDate == null || !context.mounted) return null;

  final time = await showDialog<({int hour, int minute, int second})>(
    context: context,
    builder: (ctx) => _TimeWithSecondsDialog(
      hour: local.hour,
      minute: local.minute,
      second: local.second,
    ),
  );
  if (time == null) return null;

  return AppDateUtils.utcFromBeirut(
    pickedDate.year,
    pickedDate.month,
    pickedDate.day,
    time.hour,
    time.minute,
    time.second,
  );
}

class _TimeWithSecondsDialog extends StatefulWidget {
  const _TimeWithSecondsDialog({
    required this.hour,
    required this.minute,
    required this.second,
  });

  final int hour;
  final int minute;
  final int second;

  @override
  State<_TimeWithSecondsDialog> createState() => _TimeWithSecondsDialogState();
}

class _TimeWithSecondsDialogState extends State<_TimeWithSecondsDialog> {
  late int _hour;
  late int _minute;
  late int _second;

  @override
  void initState() {
    super.initState();
    _hour = widget.hour;
    _minute = widget.minute;
    _second = widget.second;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Time (Beirut)'),
      content: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _SpinnerColumn(
            label: 'Hour',
            value: _hour,
            max: 23,
            onChanged: (v) => setState(() => _hour = v),
          ),
          _SpinnerColumn(
            label: 'Min',
            value: _minute,
            max: 59,
            onChanged: (v) => setState(() => _minute = v),
          ),
          _SpinnerColumn(
            label: 'Sec',
            value: _second,
            max: 59,
            onChanged: (v) => setState(() => _second = v),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(
            context,
            (hour: _hour, minute: _minute, second: _second),
          ),
          child: const Text('OK'),
        ),
      ],
    );
  }
}

class _SpinnerColumn extends StatelessWidget {
  const _SpinnerColumn({
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        IconButton(
          icon: const Icon(Icons.keyboard_arrow_up),
          onPressed: () => onChanged(value >= max ? 0 : value + 1),
        ),
        Text(
          value.toString().padLeft(2, '0'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        IconButton(
          icon: const Icon(Icons.keyboard_arrow_down),
          onPressed: () => onChanged(value <= 0 ? max : value - 1),
        ),
      ],
    );
  }
}
