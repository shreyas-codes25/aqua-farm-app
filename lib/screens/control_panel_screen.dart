import 'package:flutter/material.dart';
import '../services/scheduler_service.dart';
import '../services/cloud_command_service.dart';

class ControlPanelScreen extends StatefulWidget {
  const ControlPanelScreen({super.key});

  @override
  State<ControlPanelScreen> createState() => _ControlPanelScreenState();
}

class _ControlPanelScreenState extends State<ControlPanelScreen> {
  final scheduler = SchedulerService.instance;
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Control Panel')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _manualControls(),
            const Divider(height: 40),

            _section('Feeder Scheduler'),
            _daySelector(scheduler.feedDays),
            _feedTimeList(),
            _addFeedTime(),


            const Divider(height: 40),

            _section('Pump Scheduler'),
            _daySelector(scheduler.pumpDays),
            _timeRow('Pump ON', scheduler.pumpOn, (v) {
              scheduler.pumpOn = v;
              scheduler.save();
              setState(() {});
            }),
            _timeRow('Pump OFF', scheduler.pumpOff, (v) {
              scheduler.pumpOff = v;
              scheduler.save();
              setState(() {});
            }),

            _saveButton(),
          ],
        ),
      ),
    );
  }

  // ---------- MANUAL ----------
  Widget _manualControls() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(8.0),
        child: _action('Pump ON / OFF', Icons.power, () => _send('pump')),
      ),
      Padding(
        padding: const EdgeInsets.all(8.0),
        child: _action('Feed Now', Icons.restaurant, () => _send('feed')),
      ),
      Padding(
        padding: const EdgeInsets.all(8.0),
        child: _action('Reset Feeder', Icons.restart_alt, () => _send('reset')),
      ),
    ],
  );

  // ---------- FEED ----------
  Widget _feedTimeList() => Column(
    children: scheduler.feedTimes
        .map(
          (t) => ListTile(
        title: Text('Feed at $t'),
        trailing: IconButton(
          icon: const Icon(Icons.delete),
          onPressed: () {
            scheduler.feedTimes.remove(t);
            scheduler.save();
            setState(() {});
          },
        ),
      ),
    )
        .toList(),
  );

  Widget _addFeedTime() => TextButton.icon(
    icon: const Icon(Icons.add),
    label: const Text('Add Feed Time'),
    onPressed: () async {
      final t =
      await showTimePicker(context: context, initialTime: TimeOfDay.now());
      if (t != null) {
        scheduler.feedTimes.add(_fmt(t));
        scheduler.save();
        setState(() {});
      }
    },
  );

  // ---------- UI HELPERS ----------
  Widget _section(String t) => Align(
    alignment: Alignment.centerLeft,
    child: Text(t,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
  );

  Widget _daySelector(List<bool> days) {
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Wrap(
      spacing: 6,
      children: List.generate(7, (i) {
        return ChoiceChip(
          label: Text(labels[i]),
          selected: days[i],
          onSelected: (v) {
            days[i] = v;
            scheduler.save();
            setState(() {});
          },
        );
      }),
    );
  }

  Widget _timeRow(String label, String? time, ValueChanged<String> onPick) =>
      ListTile(
        title: Text(label),
        subtitle: Text(time ?? '--:--'),
        trailing: IconButton(
          icon: const Icon(Icons.access_time),
          onPressed: () async {
            final t = await showTimePicker(
                context: context, initialTime: TimeOfDay.now());
            if (t != null) onPick(_fmt(t));
          },
        ),
      );

  Widget _saveButton() => ElevatedButton(
    onPressed: () async {
      await scheduler.save();
      _snack('Schedule saved');
    },
    child: const Text('Save Schedule'),
  );

  Widget _action(String label, IconData icon, VoidCallback onTap) =>
      SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton.icon(
          icon: Icon(icon),
          label: Text(label),
          onPressed: _loading ? null : onTap,
        ),
      );

  // ---------- COMMAND ----------
  Future<void> _send(String action) async {
    setState(() => _loading = true);
    await CloudCommandService.sendCommand(action);
    setState(() => _loading = false);
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}
