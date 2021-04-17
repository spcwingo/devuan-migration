

#!/bin/sh 
#############################################################
# Buster with Gnome DE to Beowulf migrator v.1.2            #
#                                                           #
# farmatito (c) 2021 <farmatito@tiscali.it> GPLv2           #
# Script to migrate a standard debian buster 10.9 setup     #
# with gnome desktop to devuan beowulf 3.x.                 #
#############################################################

# CURRENT DEVUAN KEYRING PACKAGE
DEVUAN_KEYRING="devuan-keyring_2017.10.03_all.deb"

# DISCLAIMER #
echo "WARNING USE AT YOUR OWN RISK."
echo "THIS SCRIPT CAN BREAK YOUR SYSTEM"
echo "AND YOU WILL LOOSE YOUR DATA."
echo "Are you sure? [y|N]"
read -r ANS
if test "x$ANS" != "xy" ; then
	exit 0
fi

# SET PATH
export PATH=$PATH:/bin:/sbin:/usr/bin:/usr/sbin

# ADD BEOWULF REPOS
{ echo "deb http://deb.devuan.org/merged beowulf main"; \
  echo "deb http://deb.devuan.org/merged beowulf-updates main"; \
  echo "deb http://deb.devuan.org/merged beowulf-security main"; } >> /etc/apt/sources.list

# PIN PREFERENCE FOR BEOWULF PACKGES
{ echo "Package: *"; \
  echo "Pin: origin \"deb.devuan.org\""; \
  echo "Pin-Priority: 900"; } > /etc/apt/preferences.d/beowulf

# INSTALL WGET IF NEEDED
if test -x /usr/bin/wget ; then
	/usr/bin/apt install wget
fi

# DOWNLOAD DEVUAN KEYRING
/usr/bin/wget http://deb.devuan.org/devuan/pool/main/d/devuan-keyring/"$DEVUAN_KEYRING"

# INSTALL DEVUAN KEYRING
/usr/bin/dpkg -i "$DEVUAN_KEYRING"
/bin/rm -f "$DEVUAN_KEYRING"
# UPDATE
/usr/bin/apt update

# INSTALL BEOWULF PACKAGES TO INIT MIGRATION
/usr/bin/apt install task-gnome-desktop debian-pulseaudio-config-override -y

# DISABLE GDM3 TO AVOID BLACK SCREEN AT REBOOT
/usr/bin/systemctl disable gdm3
# DOWNLOAD PACKAGES FOR LATER USE
/usr/bin/apt-get download util-linux
/usr/bin/apt-get download libelogind0
/usr/bin/apt-get download libpam-elogind
/usr/bin/apt-get download elogind
/usr/bin/apt-get download init
/usr/bin/apt-get download sysvinit-core
/usr/bin/apt-get download initscripts
/usr/bin/apt-get download sysv-rc
/usr/bin/apt-get download insserv
/usr/bin/apt-get download startpar
/usr/bin/apt-get download util-linux
/usr/bin/apt-get download eudev
/usr/bin/apt-get download libeudev1
# REMOVE SOME SYSTEMD RELATED PACKAGES THAT GET IN THE WAY
/usr/bin/dpkg --purge --force-all dbus-user-session
/usr/bin/dpkg --purge --force-all iio-sensor-proxy
/usr/bin/dpkg --purge --force-all libnss-systemd
/usr/bin/dpkg --purge --force-all libpam-systemd
/usr/bin/dpkg --purge --force-all plymouth-label
/usr/bin/dpkg --purge --force-all plymouth
/usr/bin/dpkg --purge --force-all udev
/usr/bin/dpkg --purge --force-all libudev1
# DETECT LIBSYSTEMD AND SAVE A COPY TO KEEP APT HAPPY
LIBSYSTEMD=$(/usr/bin/dpkg -L libsystemd0 | /usr/bin/grep ".so.0.")
/usr/bin/cp "$LIBSYSTEMD" "$LIBSYSTEMD".bak
# START OF REMOVING SYSTEMD
/usr/bin/dpkg --purge --force-all systemd-sysv
#/usr/bin/dpkg --purge --force-all systemd
/usr/bin/dpkg --purge --force-all libsystemd0
/usr/bin/cp "$LIBSYSTEMD".bak "$LIBSYSTEMD"

# FORCE INSTALL BEOWULF PACKAGES TO BE SURE 
/usr/bin/dpkg -i --force-all ./libeudev1*.deb
/usr/bin/dpkg -i --force-all ./util-linux*.deb
/usr/bin/dpkg -i --force-all ./libelogind0*.deb
/usr/bin/dpkg -i --force-all ./elogind*.deb
/usr/bin/dpkg -i --force-all ./libpam-elogind*.deb
/usr/bin/dpkg -i --force-all ./eudev*.deb
/usr/bin/dpkg -i --force-all ./insserv*.deb
/usr/bin/dpkg -i --force-all ./startpar*.deb
/usr/bin/dpkg -i --force-all ./sysv-rc*.deb
/usr/bin/dpkg -i --force-all ./initscripts*.deb
/usr/bin/dpkg -i --force-all ./sysvinit-core*.deb
/usr/bin/dpkg -i --force-all ./init*.deb

# CLEANUP
/bin/rm -f util-linux*.deb
/bin/rm -f libelogind0*.deb
/bin/rm -f libpam-elogind*.deb
/bin/rm -f elogind*.deb
/bin/rm -f init*.deb
/bin/rm -f initscripts*.deb
/bin/rm -f sysv-rc*.deb
/bin/rm -f sysvinit-core*.deb
/bin/rm -f insserv*.deb
/bin/rm -f startpar*.deb
/bin/rm -f eudev*.deb
/bin/rm -f libeudev1*.deb

# DELETE FILES OF SYSTEMD PACKAGE BUT KEEP THOSE WITH SAME NAME
# INSTALLED BY ELOGIND PACKAGE. THIS IS RATHER UGLY.
for FILE in $(/usr/bin/dpkg -L systemd) 
do
	if test -f "$FILE" ; then
		if test "$FILE" = "/bin/loginctl" ; then
			continue
		fi
		if test "$FILE" = "/lib/udev/rules.d/70-uaccess.rules" ; then
			continue
		fi
		if test "$FILE" = "/lib/udev/rules.d/71-seat.rules" ; then
			continue
		fi
		if test "$FILE" = "/lib/udev/rules.d/73-seat-late.rules" ; then
			continue
		fi
		if test "$FILE" = "/usr/bin/busctl" ; then
			continue
		fi
		if test "$FILE" = "/usr/share/bash-completion/completions/loginctl" ; then
			continue
		fi
		if test "$FILE" = "/usr/share/dbus-1/system-services/org.freedesktop.login1.service" ; then
			continue
		fi
		if test "$FILE" = "/usr/share/dbus-1/system.d/org.freedesktop.login1.conf" ; then
			continue
		fi
		if test "$FILE" = "/usr/share/man/man1/busctl.1.gz" ; then
			continue
		fi
		if test "$FILE" = "/usr/share/man/man1/loginctl.1.gz" ; then
			continue
		fi
		if test "$FILE" = "/usr/share/man/man5/logind.conf.5.gz" ; then
			continue
		fi
		if test "$FILE" = "'/usr/share/polkit-1/actions/org.freedesktop.login1.policy" ; then
			continue
		fi
		/bin/rm "$FILE"
	fi
done

# CHECK FOR INITTAB AND INSTALL IF MISSING
if test -f /etc/inittab ; then
	echo "Checking for existence of /etc/inittab: found"
else
	/usr/bin/cp /usr/share/sysvinit/inittab /etc/inittab
fi

# INSTRUCTIONS 
echo "********************************************************************************"
echo "*  After reboot remove references to debian buster from /etc/apt/sources.list  *"
echo "*  and run: apt purge -y systemd                                               *"
echo "*  and run: apt install --reinstall elogind                                    *"
echo "*  and run: apt update                                                         *"
echo "*  and run: apt upgrade                                                        *"
echo "*  and run: apt dist-upgrade                                                   *"
echo "*  and run: apt autoremove                                                     *"
echo "*  and run: apt install slim  (and select slim as display manager)             *"
echo "*  and run: reboot                                                             *"
echo "********************************************************************************"

# CLEANUP
/bin/rm -f /etc/apt/preferences.d/beowulf
/bin/rm -f "$LIBSYSTEMD"

# DONE
echo "Hit Enter to reboot"
read DUMMY

# BOOM. THIS IS SUPER UGLY.
echo 1 > /proc/sys/kernel/sysrq
#echo r > /proc/sysrq-trigger
#echo e > /proc/sysrq-trigger
#echo i > /proc/sysrq-trigger
/usr/bin/killall -SIGTERM
/usr/bin/killall -SIGKILL
echo s > /proc/sysrq-trigger
echo u > /proc/sysrq-trigger
echo b > /proc/sysrq-trigger
