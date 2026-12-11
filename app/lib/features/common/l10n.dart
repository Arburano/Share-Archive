import 'package:flutter/widgets.dart';

import '../../core/dates.dart';
import '../../l10n/gen/app_localizations.dart';

export '../../l10n/gen/app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// Language code for date formatting: `en`, `uk`.
  String get lang => Localizations.localeOf(this).languageCode;

  String dayLabelOf(DateTime day) => dayLabel(
    day,
    DateTime.now(),
    locale: lang,
    today: l10n.today,
    yesterday: l10n.yesterday,
  );

  String dateLabelOf(DateTime day) =>
      dateLabel(day, DateTime.now(), locale: lang);
}
