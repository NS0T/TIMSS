import 'package:material_ui/material_ui.dart';

import '../../domain/exam_question_models.dart';

class AddQuestionPage extends StatefulWidget {
  const AddQuestionPage({super.key, required this.onSubmit});

  final Future<void> Function(Map<String, dynamic> questionPayload) onSubmit;

  @override
  State<AddQuestionPage> createState() => _AddQuestionPageState();
}

class _AddQuestionPageState extends State<AddQuestionPage> {
  QuestionType selectedType = QuestionType.singleChoice;
  final promptController = TextEditingController();
  final descriptionController = TextEditingController();
  final optionsController = TextEditingController();
  final itemsController = TextEditingController();
  bool requiredQuestion = true;
  bool saving = false;
  int correctOptionIndex = 0;

  /// Single-answer types are scored against one correct option key.
  bool get needsCorrectOption =>
      selectedType == QuestionType.singleChoice ||
      selectedType == QuestionType.trueFalse ||
      selectedType == QuestionType.imageChoice;

  List<String> _optionLines() => optionsController.text
      .split('\n')
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();

  @override
  void dispose() {
    promptController.dispose();
    descriptionController.dispose();
    optionsController.dispose();
    itemsController.dispose();
    super.dispose();
  }

  bool get needsOptions =>
      selectedType == QuestionType.singleChoice ||
      selectedType == QuestionType.multipleChoice ||
      selectedType == QuestionType.imageChoice ||
      selectedType == QuestionType.trueFalse;
  bool get needsItems =>
      selectedType == QuestionType.ordering ||
      selectedType == QuestionType.matching ||
      selectedType == QuestionType.fillBlank;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add question')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Question type',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<QuestionType>(
            initialValue: selectedType,
            items: QuestionType.values
                .map(
                  (type) =>
                      DropdownMenuItem(value: type, child: Text(type.label)),
                )
                .toList(),
            onChanged: (value) =>
                setState(() => selectedType = value ?? selectedType),
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: promptController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Question text',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: descriptionController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Additional description (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          if (needsOptions)
            TextField(
              controller: optionsController,
              maxLines: 6,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Options, one option per line',
                border: OutlineInputBorder(),
              ),
            ),
          if (needsCorrectOption) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              key: ValueKey(_optionLines().length),
              initialValue: correctOptionIndex.clamp(
                0,
                _optionLines().isEmpty ? 0 : _optionLines().length - 1,
              ),
              decoration: const InputDecoration(
                labelText: 'Correct option',
                border: OutlineInputBorder(),
              ),
              items: [
                for (
                  var i = 0;
                  i < (_optionLines().isEmpty ? 1 : _optionLines().length);
                  i++
                )
                  DropdownMenuItem(
                    value: i,
                    child: Text(
                      _optionLines().isEmpty
                          ? 'Option 1'
                          : 'Option ${i + 1}: ${_optionLines()[i]}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => correctOptionIndex = value);
              },
            ),
          ],
          if (needsItems)
            TextField(
              controller: itemsController,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Items, one item per line',
                border: OutlineInputBorder(),
              ),
            ),
          SwitchListTile(
            title: const Text('Required question'),
            value: requiredQuestion,
            onChanged: (value) => setState(() => requiredQuestion = value),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: saving ? null : _submit,
              child: saving
                  ? const CircularProgressIndicator()
                  : const Text('Save question'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (promptController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter the question text first')),
      );
      return;
    }
    List<String> lines(String value) => value
        .split('\n')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    final optionTexts = lines(optionsController.text);
    if (needsCorrectOption && optionTexts.length < 2) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Add at least two options')));
      return;
    }
    setState(() => saving = true);
    final options = optionTexts
        .asMap()
        .entries
        .map((entry) => {'id': 'option_${entry.key + 1}', 'text': entry.value})
        .toList();
    final correctIndex = correctOptionIndex.clamp(
      0,
      optionTexts.isEmpty ? 0 : optionTexts.length - 1,
    );
    final payload = {
      'question_type': questionTypeToJson(selectedType),
      'prompt': promptController.text.trim(),
      'description': descriptionController.text.trim().isEmpty
          ? null
          : descriptionController.text.trim(),
      'options': options,
      'correct_option_key': needsCorrectOption
          ? String.fromCharCode(65 + correctIndex)
          : '',
      'items': lines(itemsController.text),
      'required': requiredQuestion,
    };
    try {
      await widget.onSubmit(payload);
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }
}
