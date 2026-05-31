// ignore_for_file: argument_type_not_assignable, undefined_method, undefined_function, missing_required_argument, extra_positional_arguments_could_be_named, undefined_named_parameter
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

Future<void> ensureLocalTimeZone() async {
  tzdata.initializeTimeZones();
  try {
    final info = await getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(info.identifier));
  } catch (_) {
    tz.setLocalLocation(tz.getLocation('UTC'));
  }
}
