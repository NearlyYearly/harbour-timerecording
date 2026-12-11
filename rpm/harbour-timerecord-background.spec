# SPDX-License-Identifier: GPL-3.0-or-later
Name:       harbour-timerecord-background
Summary:    Reminders of Time Recording with the app closed (optional add-on)
Version:    0.11.1
Release:    1
License:    GPL-3.0-or-later
URL:        https://github.com/NearlyYearly/harbour-timerecording
Source0:    %{name}-%{version}.tar.bz2
BuildRequires: pkgconfig(Qt5Gui)
BuildRequires: pkgconfig(Qt5Qml)
Requires:   harbour-timerecord = %{version}
Requires:   sailjail
Requires:   systemd

%define debug_package %{nil}

%description
Optional add-on for Time Recording (harbour-timerecord, D-037). A small program without a
window, started with the user session by a systemd user unit in a sandbox of its own, sends
the app's reminders while the app is closed and after the phone restarts. It steps aside as
soon as the app starts. Without it, reminders come only while the app is open.

%prep
%setup -q

%build
qmake harbour-timerecord-background.pro
make %{?_smp_mflags}

%install
rm -rf %{buildroot}
install -D -m 755 harbour-timerecord-background \
    %{buildroot}%{_prefix}/libexec/harbour-timerecord/harbour-timerecord-background
install -D -m 644 harbour-timerecord-background.desktop \
    %{buildroot}%{_datadir}/applications/harbour-timerecord-background.desktop
install -D -m 644 harbour-timerecord-background.profile \
    %{buildroot}%{_sysconfdir}/sailjail/permissions/harbour-timerecord-background.profile
install -D -m 644 harbour-timerecord-background.service \
    %{buildroot}%{_prefix}/lib/systemd/user/harbour-timerecord-background.service
install -d %{buildroot}%{_prefix}/lib/systemd/user/post-user-session.target.wants
ln -s ../harbour-timerecord-background.service \
    %{buildroot}%{_prefix}/lib/systemd/user/post-user-session.target.wants/harbour-timerecord-background.service

%post
# Start it for the logged-in user now, and with the new version after an update.
systemctl-user daemon-reload >/dev/null 2>&1 || :
systemctl-user restart harbour-timerecord-background.service >/dev/null 2>&1 || :

%preun
if [ $1 -eq 0 ]; then
    systemctl-user stop harbour-timerecord-background.service >/dev/null 2>&1 || :
    # Stopping the sandbox ends firejail with a non-zero code, which systemd keeps as
    # "failed" for the removed unit until the next reboot.
    systemctl-user reset-failed harbour-timerecord-background.service >/dev/null 2>&1 || :
fi

%postun
systemctl-user daemon-reload >/dev/null 2>&1 || :

%files
%defattr(-,root,root,-)
%license LICENSE
%{_prefix}/libexec/harbour-timerecord
%{_datadir}/applications/harbour-timerecord-background.desktop
%config %{_sysconfdir}/sailjail/permissions/harbour-timerecord-background.profile
%{_prefix}/lib/systemd/user/harbour-timerecord-background.service
%{_prefix}/lib/systemd/user/post-user-session.target.wants/harbour-timerecord-background.service

%changelog
* Fri Dec 11 2026 NearlyYearly - 0.11.1-1
- Goes with the app 0.11.1

* Sat Dec 05 2026 NearlyYearly - 0.11.0-1
- Goes with the app 0.11.0

* Sun Nov 29 2026 NearlyYearly - 0.10.0-1
- First release: the reminders of Time Recording with the app closed and after
  a restart of the phone
