import 'package:material_ui/material_ui.dart';

import 'diagram_view.dart';
import 'domain_model.dart';

const String initialYaml = '''domain:
  value_objects:
    Color:
      behaviors:
        can_never_be_blue:
          raise an exception if color
          tries to transition to blue
        validate:
          always check can_never_be_blue
  entities:
    Car:
      attributes:
        - color: Color
    Customer:
      attributes:
        - name: String
application:
  use_cases:
    Customer Wants To Buy A New Car:
      behavior:
        check if Customer name starts with z if so raise an exception
''';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Clean Lang Visual Builder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const EditorPage(),
    );
  }
}

class EditorPage extends StatefulWidget {
  const EditorPage({super.key});

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  final _controller = TextEditingController(text: initialYaml);
  late DomainModel _model;
  String? _error;

  @override
  void initState() {
    super.initState();
    _model = parseDomain(initialYaml);
    _controller.addListener(_reparse);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _reparse() {
    try {
      final model = parseDomain(_controller.text);
      if (_error != null || !identical(model, _model)) {
        setState(() {
          _model = model;
          _error = null;
        });
      }
    } on DomainParseException catch (e) {
      if (_error != e.message) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: TextField(
                        controller: _controller,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        keyboardType: TextInputType.multiline,
                        autocorrect: false,
                        enableSuggestions: false,
                        style: const TextStyle(
                            fontFamily: 'monospace', fontSize: 14, height: 1.4),
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          hintText: 'domain:',
                        ),
                      ),
                    ),
                  ),
                  if (_error != null)
                    Container(
                      color: scheme.errorContainer,
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        _error!,
                        style: TextStyle(
                            color: scheme.onErrorContainer,
                            fontFamily: 'monospace',
                            fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: DiagramView(model: _model)),
          ],
        ),
      ),
    );
  }
}
