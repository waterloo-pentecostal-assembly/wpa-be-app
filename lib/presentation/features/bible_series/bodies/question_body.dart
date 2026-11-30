import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../application/completions/content_detail_cubit.dart';
import '../../../../domain/bible_series/entities.dart';
import '../../../design_system/components.dart';

/// Reflection questions, each as a pale sage journal card with its answer
/// field.
class QuestionBodyView extends StatelessWidget {
  const QuestionBodyView({
    super.key,
    required this.body,
    required this.bodyIndex,
  });

  final QuestionBody body;
  final int bodyIndex;

  @override
  Widget build(BuildContext context) {
    final count = body.questions.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < count; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.md),
            child: _QuestionCard(
              number: i + 1,
              question: body.questions[i].question,
              bodyIndex: bodyIndex,
              questionIndex: i,
            ),
          ),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.number,
    required this.question,
    required this.bodyIndex,
    required this.questionIndex,
  });

  final int number;
  final String question;
  final int bodyIndex;
  final int questionIndex;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ContentDetailCubit>();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.colors.sagePale,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: context.colors.sageSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                number.toString().padLeft(2, '0'),
                style: context.text.titleLarge?.copyWith(
                  color: context.colors.amber,
                  height: 1.25,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(question, style: context.textStyles.quote),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            initialValue:
                cubit.state.responses.at(bodyIndex, questionIndex)?.response,
            style: context.textStyles.input,
            minLines: 3,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Share your thoughts ...',
            ),
            onChanged: (value) =>
                cubit.questionChanged(bodyIndex, questionIndex, value),
          ),
        ],
      ),
    );
  }
}
