// ignore_for_file: avoid_print

import 'dart:ui';

import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(),
      showSemanticsDebugger: false,
      debugShowCheckedModeBanner: false,
      home: DrawingScreen(),
    );
  }
}

class DrawingScreen extends StatefulWidget {
  const DrawingScreen({super.key});

  @override
  DrawingController createState() => DrawingController();
}

class DrawingController extends State<DrawingScreen> {
  Color selectedColor = Colors.black;
  List<DrawSegment> segments = [];
  List<Command> commands = [];
  bool drawDots = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Drawing App [${commands.length}]"),
        actions: [
          IconButton(icon: const Icon(Icons.restore), onPressed: _clear),
          IconButton(icon: const Icon(Icons.undo), onPressed: _undo),
          IconButton(
            icon: Icon(Icons.color_lens, color: selectedColor),
            onPressed: _pickColor,
          ),
          Switch(
            value: drawDots,
            onChanged: (value) => setState(() => drawDots = value),
          ),
        ],
      ),
      body: Container(
        color: Colors.grey,

        child: GestureDetector(
          onPanStart: (DragStartDetails details) {
            setState(() {
              final painter = drawDots ? const DrawDots() : const DrawLine();
              final segment = DrawSegment(
                path: [details.localPosition],
                color: selectedColor,
                painter: painter,
              );
              segments.add(segment);
            });
          },
          onPanUpdate: (DragUpdateDetails details) {
            setState(() {
              segments.last.path.add(details.localPosition);
            });
          },
          onPanEnd: (_) {
            final command = DrawCommand(segments, segments.last);
            commands.add(command);
          },
          child: CustomPaint(
            painter: DrawingPainter(segments),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }

  void _clear() {
    setState(() {
      for (var c in commands.reversed) {
        c.undo();
      }
      commands.clear();
      segments.clear();
    });
  }

  void _undo() {
    if (commands.isNotEmpty) {
      setState(() {
        final command = commands.removeLast();
        command.undo();
      });
    }
  }

  void _pickColor() async {
    final color = await ColorPickerModal.show(context);

    if (color != null) {
      setState(() {
        final command = ChangeColorCommand(
          apply: (color) {
            setState(() {
              selectedColor = color;
            });
          },
          newColor: color,
          oldColor: selectedColor,
        );

        command.execute();
        commands.add(command);
      });
    }
  }
}

abstract class DrawerStrategy {
  void draw(Canvas canvas, Paint paint, List<Offset> path);
}

class DrawLine implements DrawerStrategy {
  const DrawLine();
  @override
  void draw(Canvas canvas, Paint paint, List<Offset> path) {
    for (int j = 0; j < path.length - 1; j++) {
      canvas.drawLine(path[j], path[j + 1], paint);
    }
  }
}

class DrawDots implements DrawerStrategy {
  const DrawDots();

  @override
  void draw(Canvas canvas, Paint paint, List<Offset> path) {
    canvas.drawPoints(PointMode.lines, path, paint);
  }
}

class DrawSegment {
  final List<Offset> path;
  final Color color;
  final DrawerStrategy painter;

  DrawSegment({
    this.path = const [],
    this.color = Colors.black,
    required this.painter,
  });

  Paint getPaint() {
    return Paint()
      ..color = color
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;
  }

  void draw(Canvas canvas) {
    final paint = getPaint();
    painter.draw(canvas, paint, path);
  }
}

class DrawingPainter extends CustomPainter {
  final List<DrawSegment> segments;

  DrawingPainter(this.segments);

  @override
  void paint(Canvas canvas, Size size) {
    for (var segment in segments) {
      segment.draw(canvas);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

class ColorPickerModal extends StatelessWidget {
  const ColorPickerModal({super.key});

  static Future<Color?> show(BuildContext context) async {
    Color? pickedColor = await showDialog<Color>(
      context: context,
      builder: (context) => ColorPickerModal(),
    );

    return pickedColor;
  }

  @override
  Widget build(BuildContext context) {
    final colors = [
      Colors.black,
      Colors.red,
      Colors.green,
      Colors.blue,
      Colors.orange,
      Colors.purple,
      Colors.brown,
      Colors.grey,
      Colors.pink,
      Colors.yellow,
      Colors.cyan,
      Colors.teal,
      Colors.lime,
      Colors.indigo,
      Colors.amber,
    ];

    final items = colors.map((e) => _colorSelectorItem(context, e)).toList();

    return AlertDialog(
      title: const Text("Pick a color"),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [Wrap(spacing: 8, runSpacing: 8, children: items)],
        ),
      ),
    );
  }

  Widget _colorSelectorItem(BuildContext context, Color color) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context, color);
      },
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black, width: 1),
        ),
      ),
    );
  }
}

abstract class Command {
  void execute();
  void undo();
}

class ChangeColorCommand implements Command {
  Color newColor;
  Color oldColor;
  Function(Color) apply;

  ChangeColorCommand({
    required this.apply,
    required this.newColor,
    required this.oldColor,
  });

  @override
  void execute() {
    apply(newColor);
  }

  @override
  void undo() {
    apply(oldColor);
  }
}

class DrawCommand implements Command {
  final List<DrawSegment> segments;
  final DrawSegment segment;

  DrawCommand(this.segments, this.segment);

  @override
  void execute() {
    segments.add(segment);
  }

  @override
  void undo() {
    segments.removeLast();
  }
}
