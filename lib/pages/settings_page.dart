import 'package:flutter/material.dart';
import '../services/settings_service.dart';
import '../services/ai_service.dart';

class SettingsPage extends StatefulWidget {
  @override
  _SettingsPageState createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late PlannerSettings s;

  @override
  void initState() {
    super.initState();
    s = SettingsService.instance?.settings ?? PlannerSettings();
  }

  Future<void> _save() async {
    SettingsService.instance?.settings = s;
    await SettingsService.instance?.save();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Settings saved')));
    setState(() {});
  }

  Future<void> _testEndpoint() async {
    // save settings so override is applied
    await _save();
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Center(child: CircularProgressIndicator()));
    try {
      final resp = await AiService.generateSchedule({
        'tasks': [],
        'availability': [],
        'userPreferences': {'maxDailyWorkMinutes': 240}
      });
      Navigator.of(context).pop();
      showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) {
            final h = MediaQuery.of(context).size.height * 0.6;
            return SizedBox(
                height: h,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('AI endpoint response',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                      SizedBox(height: 8),
                      Text(resp.toString(), style: TextStyle(fontSize: 12)),
                      SizedBox(height: 12),
                      Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: Text('Close')))
                    ]),
                  ),
                ));
          });
    } catch (e) {
      Navigator.of(context).pop();
      showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) {
            final h = MediaQuery.of(context).size.height * 0.5;
            return SizedBox(
                height: h,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('AI endpoint test failed',
                          style:
                              TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      SizedBox(height: 8),
                      Text(e.toString(), style: TextStyle(color: Colors.red)),
                      SizedBox(height: 12),
                      Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: Text('Close')))
                    ]),
                  ),
                ));
          });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Settings')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            ListTile(
                title: Text('Theme'), subtitle: Text('Light / Dark (future)')),
            SizedBox(height: 12),
            Text('Availability', style: TextStyle(fontWeight: FontWeight.w700)),
            SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: Text('Start hour')),
                DropdownButton<int>(
                  value: s.availableStartHour,
                  items: List.generate(24, (i) => i)
                      .map((h) =>
                          DropdownMenuItem(value: h, child: Text(h.toString())))
                      .toList(),
                  onChanged: (v) => setState(
                      () => s.availableStartHour = v ?? s.availableStartHour),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(child: Text('End hour')),
                DropdownButton<int>(
                  value: s.availableEndHour,
                  items: List.generate(24, (i) => i)
                      .map((h) =>
                          DropdownMenuItem(value: h, child: Text(h.toString())))
                      .toList(),
                  onChanged: (v) => setState(
                      () => s.availableEndHour = v ?? s.availableEndHour),
                ),
              ],
            ),
            SizedBox(height: 8),
            TextFormField(
              initialValue: s.dailyMealMinutes.toString(),
              decoration: InputDecoration(labelText: 'Daily meal minutes'),
              keyboardType: TextInputType.number,
              onChanged: (v) =>
                  s.dailyMealMinutes = int.tryParse(v) ?? s.dailyMealMinutes,
            ),
            SizedBox(height: 8),
            TextFormField(
              initialValue: s.aiServerUrl ?? '',
              decoration: InputDecoration(
                  labelText: 'AI server URL',
                  hintText:
                      'e.g. http://localhost:3000 or http://10.0.2.2:3000'),
              keyboardType: TextInputType.url,
              onChanged: (v) => s.aiServerUrl = v.isNotEmpty ? v : null,
            ),
            SizedBox(height: 8),
            ElevatedButton.icon(
                onPressed: _testEndpoint,
                icon: Icon(Icons.cloud_done),
                label: Text('Test AI endpoint')),
            TextFormField(
              initialValue: s.sleepHours.toString(),
              decoration: InputDecoration(labelText: 'Typical sleep hours'),
              keyboardType: TextInputType.number,
              onChanged: (v) => s.sleepHours = int.tryParse(v) ?? s.sleepHours,
            ),
            SizedBox(height: 16),
            ElevatedButton(onPressed: _save, child: Text('Save settings')),
          ],
        ),
      ),
    );
  }
}
