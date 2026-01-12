import 'dart:async';
import 'package:flutter/material.dart';

class QuickFocusPage extends StatefulWidget {
  @override
  _QuickFocusPageState createState() => _QuickFocusPageState();
}

class _QuickFocusPageState extends State<QuickFocusPage> {
  static const int defaultMinutes = 25;
  int remainingSeconds = defaultMinutes * 60;
  Timer? _timer;
  bool running = false;

  void _start() {
    if (running) return;
    setState(() => running = true);
    _timer = Timer.periodic(Duration(seconds: 1), (t) {
      if (remainingSeconds <= 0) {
        t.cancel();
        setState(() => running = false);
        // show done
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Focus session finished')));
        return;
      }
      setState(() => remainingSeconds -= 1);
    });
  }

  void _pause() {
    _timer?.cancel();
    setState(() => running = false);
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      running = false;
      remainingSeconds = defaultMinutes * 60;
    });
  }

  String _format(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pct = 1 - (remainingSeconds / (defaultMinutes * 60));
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text('Quick Focus')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 180,
              height: 180,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(value: pct, strokeWidth: 12, color: cs.primary),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_format(remainingSeconds), style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                      SizedBox(height: 6),
                      Text('Focus', style: TextStyle(color: Colors.grey[700])),
                    ],
                  )
                ],
              ),
            ),
            SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(onPressed: running ? _pause : _start, icon: Icon(running ? Icons.pause : Icons.play_arrow), label: Text(running ? 'Pause' : 'Start')),
                SizedBox(width: 12),
                OutlinedButton(onPressed: _reset, child: Text('Reset')),
              ],
            ),
            SizedBox(height: 20),
            Text('A simple Pomodoro-style quick focus timer. Use it to start a 25-min session.', style: TextStyle(color: Colors.grey[700]), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
