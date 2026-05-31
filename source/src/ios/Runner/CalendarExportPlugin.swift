import EventKit
import Flutter
import UIKit

/// EventKit 直写系统日历 / 提醒事项，避免 add_2_calendar 在 iOS 17+ 上 completion 不回调等问题。
final class CalendarExportPlugin {
  private static var channel: FlutterMethodChannel?

  static func register(engineBridge: FlutterImplicitEngineBridge) {
    let messenger = engineBridge.applicationRegistrar.messenger()
    let ch = FlutterMethodChannel(
      name: "till365/calendar_export",
      binaryMessenger: messenger
    )
    ch.setMethodCallHandler { call, result in
      switch call.method {
      case "export":
        guard let args = call.arguments as? [String: Any] else {
          result(
            FlutterError(code: "INVALID_ARGS", message: "Expected map", details: nil)
          )
          return
        }
        export(args: args, result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    channel = ch
  }

  private static func export(args: [String: Any], result: @escaping FlutterResult) {
    guard let title = args["title"] as? String else {
      finish(result: result, calendarSaved: false, remindersSaved: false, errorCode: "INVALID_ARGS")
      return
    }

    let startMs = doubleArg(args["startDateMs"])
    let endMs = doubleArg(args["endDateMs"])
    guard startMs != nil, endMs != nil else {
      finish(result: result, calendarSaved: false, remindersSaved: false, errorCode: "INVALID_ARGS")
      return
    }

    let notes = args["notes"] as? String
    let allDay = args["allDay"] as? Bool ?? true
    let syncReminders = args["syncReminders"] as? Bool ?? false
    let reminderHour = args["reminderHour"] as? Int ?? 9
    let reminderMinute = args["reminderMinute"] as? Int ?? 0
    let recurrenceMap = args["recurrence"] as? [String: Any]

    let store = EKEventStore()
    let start = Date(timeIntervalSince1970: startMs! / 1000.0)
    let end = Date(timeIntervalSince1970: endMs! / 1000.0)

    requestCalendarWriteAccess(store) { granted, _ in
      if !granted {
        finish(
          result: result,
          calendarSaved: false,
          remindersSaved: false,
          errorCode: "CALENDAR_PERMISSION_DENIED"
        )
        return
      }
      do {
        try saveCalendarEvent(
          store: store,
          title: title,
          notes: notes,
          start: start,
          end: end,
          allDay: allDay,
          recurrence: recurrenceMap
        )
      } catch {
        finish(
          result: result,
          calendarSaved: false,
          remindersSaved: false,
          errorCode: "CALENDAR_SAVE_FAILED"
        )
        return
      }

      if !syncReminders {
        finish(result: result, calendarSaved: true, remindersSaved: false, errorCode: nil)
        return
      }

      requestRemindersAccess(store) { grantedR, _ in
        if !grantedR {
          finish(
            result: result,
            calendarSaved: true,
            remindersSaved: false,
            errorCode: "REMINDERS_PERMISSION_DENIED"
          )
          return
        }
        do {
          try saveReminder(
            store: store,
            title: title,
            notes: notes,
            day: start,
            recurrence: recurrenceMap,
            hour: reminderHour,
            minute: reminderMinute
          )
          finish(result: result, calendarSaved: true, remindersSaved: true, errorCode: nil)
        } catch {
          finish(
            result: result,
            calendarSaved: true,
            remindersSaved: false,
            errorCode: "REMINDERS_SAVE_FAILED"
          )
        }
      }
    }
  }

  private static func doubleArg(_ value: Any?) -> Double? {
    if let n = value as? NSNumber { return n.doubleValue }
    if let i = value as? Int { return Double(i) }
    if let d = value as? Double { return d }
    return nil
  }

  private static func requestCalendarWriteAccess(
    _ store: EKEventStore,
    completion: @escaping (Bool, Error?) -> Void
  ) {
    if #available(iOS 17.0, *) {
      store.requestWriteOnlyAccessToEvents { ok, err in
        DispatchQueue.main.async {
          completion(ok, err)
        }
      }
    } else {
      store.requestAccess(to: .event) { ok, err in
        DispatchQueue.main.async {
          completion(ok, err)
        }
      }
    }
  }

  private static func requestRemindersAccess(
    _ store: EKEventStore,
    completion: @escaping (Bool, Error?) -> Void
  ) {
    if #available(iOS 17.0, *) {
      store.requestFullAccessToReminders { ok, err in
        DispatchQueue.main.async {
          completion(ok, err)
        }
      }
    } else {
      store.requestAccess(to: .reminder) { ok, err in
        DispatchQueue.main.async {
          completion(ok, err)
        }
      }
    }
  }

  private static func recurrenceRule(from map: [String: Any]?) -> EKRecurrenceRule? {
    guard let map = map else { return nil }
    let t = map["type"] as? String ?? "single"
    if t == "single" { return nil }
    let frequency: EKRecurrenceFrequency
    switch t {
    case "yearly": frequency = .yearly
    case "monthly": frequency = .monthly
    case "weekly": frequency = .weekly
    case "daily": frequency = .daily
    default: return nil
    }
    return EKRecurrenceRule(recurrenceWith: frequency, interval: 1, end: nil)
  }

  private static func saveCalendarEvent(
    store: EKEventStore,
    title: String,
    notes: String?,
    start: Date,
    end: Date,
    allDay: Bool,
    recurrence: [String: Any]?
  ) throws {
    let event = EKEvent(eventStore: store)
    event.title = title
    event.notes = notes
    event.isAllDay = allDay
    event.startDate = start
    event.endDate = end

    guard let cal = store.defaultCalendarForNewEvents else {
      throw NSError(
        domain: "CalendarExport",
        code: 1,
        userInfo: [NSLocalizedDescriptionKey: "No default calendar"]
      )
    }
    event.calendar = cal

    if let rr = recurrenceRule(from: recurrence) {
      event.recurrenceRules = [rr]
    }

    try store.save(event, span: .thisEvent)
  }

  private static func saveReminder(
    store: EKEventStore,
    title: String,
    notes: String?,
    day: Date,
    recurrence: [String: Any]?,
    hour: Int,
    minute: Int
  ) throws {
    let reminder = EKReminder(eventStore: store)
    reminder.title = title
    reminder.notes = notes
    let cal = Calendar.current
    var dc = cal.dateComponents([.year, .month, .day], from: day)
    dc.hour = hour
    dc.minute = minute
    reminder.dueDateComponents = dc

    guard let listCal = store.defaultCalendarForNewReminders() else {
      throw NSError(
        domain: "CalendarExport",
        code: 2,
        userInfo: [NSLocalizedDescriptionKey: "No reminders list"]
      )
    }
    reminder.calendar = listCal

    if let rr = recurrenceRule(from: recurrence) {
      reminder.recurrenceRules = [rr]
    }

    try store.save(reminder, commit: true)
  }

  private static func finish(
    result: @escaping FlutterResult,
    calendarSaved: Bool,
    remindersSaved: Bool,
    errorCode: String?
  ) {
    DispatchQueue.main.async {
      var dict: [String: Any] = [
        "calendarSaved": calendarSaved,
        "remindersSaved": remindersSaved,
      ]
      if let errorCode = errorCode {
        dict["errorCode"] = errorCode
      }
      result(dict)
    }
  }
}
