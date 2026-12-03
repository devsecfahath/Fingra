<p align="center">
  <img src="docs/images/profile.jpg" alt="FingerReminder project profile" width="180" />
</p>

<h1 align="center">FingerReminder</h1>

<p align="center">
  <strong>A quiet companion for your daily office attendance.</strong><br />
  Plan your shifts, confirm your scans, and keep your attendance history on your phone.
</p>

<p align="center">
  <strong>Android</strong> &nbsp;&middot;&nbsp; Flutter &amp; Dart &nbsp;&middot;&nbsp; Offline &nbsp;&middot;&nbsp; Local SQLite storage
</p>

---

## Why FingerReminder?

Forgetting to scan the office attendance machine is easy. FingerReminder gives you a deliberate way to record that you remembered, with quiet reminders when your shift starts and ends.

- **Hold to confirm:** press the fingerprint graphic for five seconds to record your arrival or departure.
- **Quiet reminders:** a single vibration notification is scheduled 10 minutes after each shift boundary; confirming cancels the corresponding reminder.
- **Flexible shifts:** set day or overnight shifts, custom hours, weekends, and days off.
- **Whole-cycle planning:** apply a schedule across a cycle running from the 26th to the 25th, then adjust individual days.
- **Attendance ledger:** review confirmation times, on-time or late status, and missed entries.
- **Local storage:** attendance records stay in a SQLite database on your device. No account is required.

The on-screen fingerprint is a manual confirmation gesture. It does not read biometric data or connect to your employer's attendance system. Scan the office machine first, then confirm in the app.

## App preview

### Confirm your attendance

Choose **Morning In** or **Evening Out**, then hold for five seconds. Releasing early resets the gesture.

<table>
  <tr>
    <th width="50%">Ready to confirm</th>
    <th width="50%">Hold in progress</th>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/attendance-scanner.jpg" alt="Scanner screen with arrival and departure options" width="260" /></td>
    <td align="center"><img src="docs/images/attendance-hold.jpg" alt="Five-second attendance confirmation gesture in progress" width="260" /></td>
  </tr>
</table>

### Plan your shifts

Review the cycle, edit a single day, or apply day and night shift presets across the entire cycle.

<table>
  <tr>
    <th width="50%">Shift planner</th>
    <th width="50%">Cycle setup</th>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/shift-planner.jpg" alt="Shift planner listing workdays and days off" width="260" /></td>
    <td align="center"><img src="docs/images/cycle-shift-setup.jpg" alt="Cycle shift setup with night shift and weekend options" width="260" /></td>
  </tr>
</table>

### Review your history

Open a day in the ledger to inspect its scheduled shift and arrival and departure records.

<table>
  <tr>
    <th width="50%">Confirmed attendance</th>
    <th width="50%">Missed or pending attendance</th>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/attendance-confirmed-details.jpg" alt="Attendance ledger showing on-time arrival and late departure" width="260" /></td>
    <td align="center"><img src="docs/images/attendance-missed-details.jpg" alt="Attendance ledger showing missed or pending confirmations" width="260" /></td>
  </tr>
</table>

## Run locally

Install Flutter with a bundled Dart SDK compatible with `^3.13.7`, the Android SDK, and an Android device or emulator. From the project directory:

```sh
flutter pub get
flutter run
```

Allow notifications and exact alarms when prompted so the app can schedule attendance reminders.

To build an APK locally:

```sh
flutter build apk --release
```

The APK is generated at `build/app/outputs/flutter-apk/app-release.apk`. The current Android configuration uses debug signing for release builds; configure your own release signing before distributing a production build, and keep signing credentials private.

## Open-source development

FingerReminder is open-source software released under the [MIT License](LICENSE). Bug reports, feature ideas, documentation improvements, and pull requests are welcome. Keep contributions focused, describe the change, and include relevant verification. Use sample data when sharing screenshots or bug reports.

You may use, modify, and distribute the software, including commercially, under the terms of the MIT License. Retain the copyright and license notice in copies or substantial portions of the software.
