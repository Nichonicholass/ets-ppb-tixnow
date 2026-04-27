import 'package:flutter/material.dart';
import '../../../data/models/schedule_model.dart';

class ScheduleFormDialog extends StatefulWidget {
  final ScheduleModel? schedule;
  final String movieId;
  
  const ScheduleFormDialog({super.key, this.schedule, required this.movieId});

  @override
  State<ScheduleFormDialog> createState() => _ScheduleFormDialogState();
}

class _ScheduleFormDialogState extends State<ScheduleFormDialog> {
  late TextEditingController _dateCtrl;
  late TextEditingController _timeCtrl;
  late TextEditingController _cinemaCtrl;
  late TextEditingController _priceCtrl;

  @override
  void initState() {
    super.initState();
    _dateCtrl = TextEditingController(text: widget.schedule?.date ?? '');
    _timeCtrl = TextEditingController(text: widget.schedule?.time ?? '');
    _cinemaCtrl = TextEditingController(text: widget.schedule?.cinema ?? '');
    _priceCtrl = TextEditingController(text: widget.schedule?.price.toString() ?? '');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.schedule == null ? 'Add Schedule' : 'Edit Schedule'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _dateCtrl, decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)')),
            TextField(controller: _timeCtrl, decoration: const InputDecoration(labelText: 'Time (HH:MM)')),
            TextField(controller: _cinemaCtrl, decoration: const InputDecoration(labelText: 'Cinema (e.g., Cinema XXI Hall 1)')),
            TextField(controller: _priceCtrl, decoration: const InputDecoration(labelText: 'Price'), keyboardType: TextInputType.number),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            final schedule = ScheduleModel(
              id: widget.schedule?.id ?? '',
              movieId: widget.movieId,
              date: _dateCtrl.text,
              time: _timeCtrl.text,
              cinema: _cinemaCtrl.text,
              price: int.tryParse(_priceCtrl.text) ?? 0,
            );
            Navigator.pop(context, schedule);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
