Name:       harbour-timerecord
Summary:    Time recording with tasks, day notes and automatic breaks
Version:    0.11.1
Release:    1
License:    GPL-3.0-or-later
BuildArch:  noarch
Source0:    %{name}-%{version}.tar.bz2
Requires:   sailfishsilica-qt5 >= 1.0
Requires:   libsailfishapp-launcher
Requires:   pyotherside-qml-plugin-python3-qt5 >= 1.5
Requires:   python3-sqlite
Requires:   nemo-qml-plugin-notifications-qt5
Requires:   libkeepalive
Requires:   nemo-qml-plugin-dbus-qt5
BuildRequires: qt5-qttools-linguist

%description
Check in and out, tasks, day notes, automatic break rules, punch rounding,
undo/redo and JSON backups.

%prep
%setup -q -n %{name}-%{version}

%build
# Id-based catalogues; unfinished entries keep their //% English text (no -nounfinished).
lrelease -idbased translations/*.ts

%install
rm -rf %{buildroot}
install -d %{buildroot}%{_datadir}/%{name}
cp -r qml python %{buildroot}%{_datadir}/%{name}/
find %{buildroot}%{_datadir}/%{name} -name '__pycache__' -prune -exec rm -rf {} +
# The About page shows the release of a test build (D-035).
sed -i 's/^RELEASE = ""$/RELEASE = "%{release}"/' %{buildroot}%{_datadir}/%{name}/python/timerecord/version.py
grep -q '^RELEASE = "%{release}"$' %{buildroot}%{_datadir}/%{name}/python/timerecord/version.py
install -d %{buildroot}%{_datadir}/%{name}/translations
install -m 644 translations/*.qm %{buildroot}%{_datadir}/%{name}/translations/
install -D -m 644 %{name}.desktop %{buildroot}%{_datadir}/applications/%{name}.desktop
install -D -m 644 dbus/org.timerecord.%{name}.service \
    %{buildroot}%{_datadir}/dbus-1/services/org.timerecord.%{name}.service
for size in 86 108 128 172; do
    install -D -m 644 icons/${size}x${size}/%{name}.png \
        %{buildroot}%{_datadir}/icons/hicolor/${size}x${size}/apps/%{name}.png
done

%post
# With the background add-on installed, its stand-in runs this package's QML: restart it so it
# uses the new files (D-037).
if [ -x %{_prefix}/libexec/harbour-timerecord/harbour-timerecord-background ]; then
    systemctl-user try-restart harbour-timerecord-background.service >/dev/null 2>&1 || :
fi

%files
%defattr(-,root,root,-)
%license LICENSE
%{_datadir}/%{name}
%{_datadir}/applications/%{name}.desktop
%{_datadir}/dbus-1/services/org.timerecord.%{name}.service
%{_datadir}/icons/hicolor/*/apps/%{name}.png

%changelog
* Fri Dec 11 2026 NearlyYearly - 0.11.1-1
- Week, month and year: worked time counts every recorded day; the plus or
  minus counts from the flexitime start and says from when
- A row below the totals leads from the week to its month and from the month
  to its year; CSV export in the week and year menus too, set to that period

* Sat Dec 05 2026 NearlyYearly - 0.11.0-1
- Backups and CSV exports in their own folder, Documents/timerecord; the
  files of earlier versions move there at the first start
- Switching the task or checking out right after checking in leaves no
  0:00 line
- Screenshots and a Harpoon note in the README

* Sun Nov 29 2026 NearlyYearly - 0.10.0-1
- Optional add-on harbour-timerecord-background: reminders with the app closed
  and after a restart of the phone
- German translation
- Select several lines and delete them at once
- The year at a glance; the CSV export of a week
- The cover shows the next task before it switches to it
- About page; the export is the CSV export everywhere, its file
  timerecord-<YYYY-MM>.csv
- Restoring a backup and the Android import check what they bring in; the data
  can only be read by its owner

* Thu Nov 26 2026 NearlyYearly - 0.9.0-1
- Export of one or several months as a CSV, with business trips and on-call
  standby
- Check in at a later time
- Menus with at most four items; Undo above the day's lines
- Texts are translatable

* Sat Oct 17 2026 NearlyYearly - 0.8.3-1
- First release on GitHub: check in and out with tasks, day notes and day
  types, automatic breaks, rounding, undo and redo, week and month views,
  flexitime, vacation per year, templates and several days at once, reminders
  while the app runs, the cover, backups, import from Time Recording (Android)
