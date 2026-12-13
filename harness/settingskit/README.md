# settingskit

Vesper's settings kit of 0.62.0.16, with the real code, on a settings page in a navigation stack:

- the restart bar (`Settings/SGRestartBar.m`): one glass bar counting the changes a restart has yet to apply, settings
  that apply at once left out, gone when every change is switched back;
- the before and after (`Settings/SGPreview.m`): two small screens under a switch, the ring following the switch;
- search (`App/SettingsSearch.m`): every word must match, any case or accent, with the other words people use;
- what a report says of the settings (`App/About/ReportText.m`): nothing about accounts, tokens or passwords;
- Home's greeting (`Redesigned/Home/HomeGreeting.m`): a line for the part of the day.

The screen is kept. Logs `settingskit checks: n of 6 right -- PASS`.
