```dart
import 'package:even_edge/even_edge.dart';
import 'package:flutter/material.dart';

void main() => runApp(
  const MaterialApp(
    home: Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: EvenEdgeText(
            'The piano on platform two had been out of tune since the floods. '
            'People played it anyway. In the morning it was scales, at lunch '
            'it was love songs, and late at night, when the last train had '
            'gone, it was the cleaner, Mr. Duarte, who only knew one tune.',
            style: TextStyle(fontSize: 18, height: 1.5),
          ),
        ),
      ),
    ),
  ),
);
```

The rest of this folder is the web demo.
