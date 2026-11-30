import 'package:material_ui/material_ui.dart';

import '../../../domain/forum/policies.dart';
import '../../design_system/components/input_counter.dart';

/// How close to [kMaxCommentLength] the counter of a comment field appears.
const kCommentCounterWithin = 200;

/// Whether [text] fits in a comment (an older, longer comment being edited
/// has to be shortened first).
bool fitsInComment(String text) => text.characters.length <= kMaxCommentLength;

/// `buildCounter` of comment fields: nothing (and no space) until the text is
/// within [kCommentCounterWithin] characters of the limit, then `n/2000`, in
/// the error colour when over it.
final InputCounterWidgetBuilder commentLengthCounter =
    nearLimitCounter(within: kCommentCounterWithin);
