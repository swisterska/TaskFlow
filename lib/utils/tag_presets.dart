import 'package:flutter/material.dart';

// Preset tags and colors for the TaskFlow app.
// Add or tweak these as needed; colors are intentionally soft/pastel.

const List<String> presetTags = [
  'Exam',
  'Reading',
  'Assignment',
  'Group Study',
  'Urgent',
  'Backlog',
  'Personal',
  'Queue'
];

Color colorForTag(String tag) {
  final palettes = [
    Colors.pinkAccent.shade100,
    Colors.lightBlueAccent.shade100,
    Colors.lightGreenAccent.shade100,
    Colors.deepPurpleAccent.shade100,
    Colors.orangeAccent.shade100,
    Colors.cyanAccent.shade100,
    Colors.amberAccent.shade100,
    Colors.limeAccent.shade100,
  ];
  final idx = tag.hashCode.abs() % palettes.length;
  return palettes[idx];
}
