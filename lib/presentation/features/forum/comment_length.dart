import 'package:material_ui/material_ui.dart';

import '../../../domain/forum/policies.dart';
import '../../design_system/tokens.dart';

/// How close to [kMaxCommentLength] the counter of a comment field appears.
const kCommentCounterWithin = 200;

/// Whether [text] fits in a comment (an older, longer comment being edited
/// has to be shortened first).
bool fitsInComment(String text) => text.characters.length <= kMaxCommentLength;

/// `buildCounter` of comment fields: nothing (and no space) until the text is
/// within [kCommentCounterWithin] characters of the limit, then `n/2000`, in
/// the error colour when over it.
Widget? commentLengthCounter(
  BuildContext context, {
  required int currentLength,
  required int? maxLength,
  required bool isFocused,
}) {
  if (maxLength == null || currentLength < maxLength - kCommentCounterWithin) {
    return null;
  }
  return Text(
    '$currentLength/$maxLength',
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color:
              currentLength > maxLength ? AppColors.error : AppColors.inkSoft,
        ),
  );
}
