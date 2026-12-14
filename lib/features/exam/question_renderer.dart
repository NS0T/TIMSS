import 'package:material_ui/material_ui.dart';

import '../../domain/exam_question_models.dart';

const examNavy = Color(0xFF112A78);

class QuestionRenderer extends StatefulWidget {
  const QuestionRenderer({
    super.key,
    required this.question,
    required this.onChanged,
    this.initialValue,
  });

  final Question question;
  final ValueChanged<Answer> onChanged;

  /// Previously saved answer value, used when returning to a question or
  /// restoring an interrupted attempt.
  final dynamic initialValue;

  @override
  State<QuestionRenderer> createState() => _QuestionRendererState();
}

class _QuestionRendererState extends State<QuestionRenderer> {
  String? singleValue;
  final Set<String> multipleValues = {};
  final Map<String, String> matchingValues = {};
  final Map<String, TextEditingController> blankControllers = {};
  final textController = TextEditingController();
  final numericController = TextEditingController();
  late List<String> orderValues;

  @override
  void initState() {
    super.initState();
    orderValues = [...widget.question.orderItems];
    for (final blank in widget.question.blanks) {
      blankControllers[blank] = TextEditingController();
    }
    _applyInitialValue(widget.initialValue);
  }

  void _applyInitialValue(dynamic value) {
    if (value == null) return;
    switch (widget.question.type) {
      case QuestionType.singleChoice:
      case QuestionType.trueFalse:
      case QuestionType.imageChoice:
        singleValue = value is String ? value : '$value';
        break;
      case QuestionType.multipleChoice:
        if (value is List) {
          multipleValues
            ..clear()
            ..addAll(value.map((item) => '$item'));
        }
        break;
      case QuestionType.shortText:
      case QuestionType.longText:
        textController.text = '$value';
        break;
      case QuestionType.numeric:
        numericController.text = '$value';
        break;
      case QuestionType.fillBlank:
        if (value is Map) {
          final answers = value.map<String, String>(
            (key, item) => MapEntry('$key', '$item'),
          );
          for (final entry in blankControllers.entries) {
            entry.value.text = answers[entry.key] ?? '';
          }
        }
        break;
      case QuestionType.matching:
        if (value is Map) {
          matchingValues.addAll(
            value.map<String, String>((key, item) => MapEntry('$key', '$item')),
          );
        }
        break;
      case QuestionType.ordering:
        if (value is List && value.isNotEmpty) {
          final restored = value.map((item) => '$item').toList();
          final known = <String>[];
          for (final item in restored) {
            if (widget.question.orderItems.contains(item) &&
                !known.contains(item)) {
              known.add(item);
            }
          }
          for (final item in widget.question.orderItems) {
            if (!known.contains(item)) known.add(item);
          }
          orderValues = known;
        }
        break;
    }
  }

  @override
  void dispose() {
    textController.dispose();
    numericController.dispose();
    for (final controller in blankControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void emit(dynamic value) =>
      widget.onChanged(Answer(questionId: widget.question.id, value: value));

  /// Option ids are numeric in the backend. Selection state stays
  /// string-based for the UI, but submitted answer values must be
  /// numbers so the guest submit endpoint accepts them (it rejects
  /// JSON strings), whatever the student picked.
  Object _answerId(String id) => int.tryParse(id) ?? id;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.question.description?.isNotEmpty == true)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              widget.question.description!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        if (widget.question.imageUrl != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                widget.question.imageUrl!,
                fit: BoxFit.contain,
              ),
            ),
          ),
        switch (widget.question.type) {
          QuestionType.singleChoice => _choiceList(multi: false),
          QuestionType.multipleChoice => _choiceList(multi: true),
          QuestionType.trueFalse => _trueFalse(),
          QuestionType.shortText => _textAnswer(maxLines: 2),
          QuestionType.longText => _textAnswer(maxLines: 7),
          QuestionType.numeric => _numericAnswer(),
          QuestionType.fillBlank => _fillBlank(),
          QuestionType.matching => _matching(),
          QuestionType.ordering => _ordering(),
          QuestionType.imageChoice => _choiceList(
            multi: false,
            showImages: true,
          ),
        },
      ],
    );
  }

  Widget _choiceList({required bool multi, bool showImages = false}) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: widget.question.options.map((option) {
        final selected = multi
            ? multipleValues.contains(option.id)
            : singleValue == option.id;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              setState(() {
                if (multi) {
                  selected
                      ? multipleValues.remove(option.id)
                      : multipleValues.add(option.id);
                  emit(multipleValues.map(_answerId).toList());
                } else {
                  singleValue = option.id;
                  emit(_answerId(option.id));
                }
              });
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: selected
                    ? colors.primaryContainer
                    : colors.surfaceContainerHighest,
                border: Border.all(
                  color: selected ? colors.primary : colors.outlineVariant,
                  width: selected ? 1.5 : 1,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    multi
                        ? (selected
                              ? Icons.check_box
                              : Icons.check_box_outline_blank)
                        : (selected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked),
                    color: selected
                        ? colors.onPrimaryContainer
                        : colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  if (showImages && option.imageUrl != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 10),
                      child: Image.network(
                        option.imageUrl!,
                        width: 54,
                        height: 54,
                        fit: BoxFit.cover,
                      ),
                    ),
                  Expanded(
                    child: Text(
                      option.text,
                      style: TextStyle(
                        fontSize: 15,
                        color: selected
                            ? colors.onPrimaryContainer
                            : colors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _trueFalse() => _choiceList(multi: false);

  Widget _textAnswer({required int maxLines}) => TextField(
    controller: textController,
    maxLines: maxLines,
    textDirection: TextDirection.ltr,
    onChanged: emit,
    decoration: _decoration('Type your answer here...'),
  );

  Widget _numericAnswer() => TextField(
    controller: numericController,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    onChanged: emit,
    decoration: _decoration('Enter a number'),
  );

  Widget _fillBlank() => Column(
    children: widget.question.blanks.map((blank) {
      final controller = blankControllers[blank]!;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: controller,
          onChanged: (_) => emit({
            for (final item in blankControllers.entries)
              item.key: item.value.text,
          }),
          decoration: _decoration('Blank answer'),
        ),
      );
    }).toList(),
  );

  Widget _matching() => Column(
    children: widget.question.matchingPairs.map((pair) {
      final choices = widget.question.matchingPairs
          .map((item) => item.right)
          .toList();
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Expanded(child: Text(pair.left)),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: matchingValues[pair.left],
                items: choices
                    .map(
                      (choice) =>
                          DropdownMenuItem(value: choice, child: Text(choice)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => matchingValues[pair.left] = value);
                  emit(matchingValues);
                },
                decoration: _decoration('Select a match'),
              ),
            ),
          ],
        ),
      );
    }).toList(),
  );

  Widget _ordering() => Column(
    children: [
      for (var index = 0; index < orderValues.length; index++)
        Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: Icon(
              Icons.drag_handle,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(orderValues[index]),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_up),
                  onPressed: index == 0 ? null : () => _move(index, index - 1),
                ),
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_down),
                  onPressed: index == orderValues.length - 1
                      ? null
                      : () => _move(index, index + 1),
                ),
              ],
            ),
          ),
        ),
    ],
  );

  void _move(int from, int to) {
    setState(() {
      final item = orderValues.removeAt(from);
      orderValues.insert(to, item);
      emit(orderValues);
    });
  }

  InputDecoration _decoration(String hint) {
    final colors = Theme.of(context).colorScheme;
    return InputDecoration(
      hintText: hint,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: colors.primary, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }
}
