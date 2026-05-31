import 'package:till365/infra/repositories/day_events_repository.dart';
import 'package:till365/l10n/gen/app_localizations.dart';

/// 将 [DayEventsRepository.lastErrorMessage] 稳定码转为当前语言文案。
String localizeRepoLastError(String? code, AppLocalizations l10n) {
  if (code == null || code.isEmpty) return '';
  switch (code) {
    case DayEventsRepository.errNotLoggedInList:
      return l10n.repoErrNotLoggedInList;
    case DayEventsRepository.errNotLoggedInWrite:
      return l10n.repoErrNotLoggedInWrite;
    case DayEventsRepository.errNotLoggedIn:
      return l10n.repoErrNotLoggedIn;
    case DayEventsRepository.errLocalDupId:
      return l10n.repoErrLocalDupId;
    case DayEventsRepository.errLocalNotFound:
      return l10n.repoErrLocalNotFound;
    case DayEventsRepository.errDbSchema:
      return l10n.repoErrDbSchema;
    default:
      return code;
  }
}
