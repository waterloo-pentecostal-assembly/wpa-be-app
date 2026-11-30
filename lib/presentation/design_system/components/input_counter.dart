import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// `buildCounter` for a field with a `maxLength`: nothing (and no space)
/// until the text is within [within] characters of the limit, then
/// `n/max`, in the error colour when over it (older, longer text being
/// edited).
InputCounterWidgetBuilder nearLimitCounter({required int within}) => (
      context, {
      required currentLength,
      required maxLength,
      required isFocused,
    }) {
      if (maxLength == null || currentLength < maxLength - within) return null;
      return Text(
        '$currentLength/$maxLength',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: currentLength > maxLength
                  ? context.colors.error
                  : context.colors.inkSoft,
            ),
      );
    };
