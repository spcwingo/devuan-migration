#!/bin/sh
#############################################################
# Buster to Beowulf migrator v.1.7 for desktops             #
#                                                           #
# farmatito (c) 2021 <farmatito@tiscali.it> GPLv2           #
# Script to migrate a standard debian buster 10.9 desktop   #
# to devuan beowulf 3.x                                     #
# Supported DE's:                                           #
# 1) GNOME                                                  #
# 2) LXDE                                                   #
# 3) LXQT                                                   #
# 4) XFCE                                                   #
# 5) KDE                                                    #
# 6) MATE                                                   #
#############################################################

FOUND_DE=0
GNOME=0
LXDE=0
LXQT=0
XFCE=0
KDE=0
MATE=0
INSTALL_SLIM=0
INSTALL_DBUS=0
_CONTRIB=""
_NONFREE=""

# CURRENT DEVUAN KEYRING PACKAGE
DEVUAN_KEYRING="devuan-keyring_2017.10.03_all.deb"

# DISCLAIMER #
echo "Warning use at your own risk. BACKUP YOUR DATA FIRST!!!"
echo "Are you sure? [y|n]"
read -r ANS
if test "x$ANS" != "xy" -a "x$ANS" != "xY"; then
	exit 0
fi

# CHECK FOR ROOT
ID=$(/usr/bin/id -u)
if test $ID -ne 0 ; then
	echo "You need root permissions to run this script. Exiting..."
	exit 1
fi

# SET PATH
export PATH=$PATH:/usr/bin:/bin:/usr/sbin:/sbin

# INSTALL BEOWULF PACKAGES TO INIT MIGRATION
/usr/bin/dpkg -L task-gnome-desktop > /dev/null 2>&1
if test $? -eq 0 ; then
	echo "Detected GNOME DE"
	GNOME=1
	FOUND_DE=1
	INSTALL_SLIM=1
else
	/usr/bin/dpkg -L task-lxde-desktop > /dev/null 2>&1
	if test $? -eq 0 ; then
		echo "Detected LXDE DE"
		LXDE=1
		FOUND_DE=1
		INSTALL_DBUS=1
	else
		/usr/bin/dpkg -L task-lxqt-desktop > /dev/null 2>&1
		if test $? -eq 0 ; then
			echo "Detected LXQT DE"
			LXQT=1
			FOUND_DE=1
			INSTALL_DBUS=1
		else
			/usr/bin/dpkg -L task-xfce-desktop > /dev/null 2>&1
			if test $? -eq 0 ; then
				echo "Detected XFCE DE"
				XFCE=1
				FOUND_DE=1
				INSTALL_DBUS=1
			else
				/usr/bin/dpkg -L task-kde-desktop > /dev/null 2>&1
				if test $? -eq 0 ; then
					echo "Detected KDE DE"
					KDE=1
					FOUND_DE=1
					INSTALL_DBUS=1
				else
					/usr/bin/dpkg -L task-mate-desktop > /dev/null 2>&1
					if test $? -eq 0 ; then
						echo "Detected MATE DE"
						MATE=1
						FOUND_DE=1
						INSTALL_DBUS=1
					fi
				fi
			fi
		fi
	fi
fi
if test $FOUND_DE -eq 0 ; then
	echo "No supported Desktop Environment detected!"
	#echo "Is this a server?"
	echo "Are you sure you want to continue? [y|n]"
	read -r ANS
	if test "x$ANS" != "xy" -a "x$ANS" != "xY"; then
		exit 0
	fi
fi

# RESTORE OLD SU BEHAVIOUR - no keep as before
#echo "ALWAYS_SET_PATH yes" > /etc/default/su

echo "Do you want contrib repos to be added to your apt sources? [y|n]"
read -r ANS
if test "x$ANS" = "xy" -o "x$ANS" = "xY"; then
	_CONTRIB=" contrib"
fi

echo "Do you want non-free repos to be added to your apt sources? [y|n]"
read -r ANS
if test "x$ANS" = "xy" -o "x$ANS" = "xY"; then
	_NONFREE=" non-free"
fi

# ADD BEOWULF REPOS
{ echo "deb http://deb.devuan.org/merged beowulf main$_CONTRIB$_NONFREE"; \
  echo "deb http://deb.devuan.org/merged beowulf-updates main$_CONTRIB$_NONFREE"; \
  echo "deb http://deb.devuan.org/merged beowulf-security main$_CONTRIB$_NONFREE"; } >> /etc/apt/sources.list

# PIN PREFERENCE FOR BEOWULF PACKGES
{ echo "Package: *"; \
  echo "Pin: origin \"deb.devuan.org\""; \
  echo "Pin-Priority: 900"; } > /etc/apt/preferences.d/beowulf

# INSTALL WGET IF NEEDED
if test -x /usr/bin/wget ; then
	echo "wget is already installed...good"
else
	/usr/bin/apt install wget
fi

# DOWNLOAD DEVUAN KEYRING AND IMPLICIT TEST FOR NETWORK
/usr/bin/wget http://deb.devuan.org/devuan/pool/main/d/devuan-keyring/"$DEVUAN_KEYRING"
if test $? -ne 0 ; then
	echo "Could not download Devuan Keyring: $DEVUAN_KEYRING"
	# DO CLEANUP HERE?
	# rm /etc/apt/preferences.d/beowulf
	# HOW TO REMOVE BUSTER REPOS FORM /etc/apt/sources.list?
	echo "Exiting..."
	exit 1
fi

# STOP THE TIMERS FOR APT TO AVOID INTERFERENCES (FILE LOCKS)
/usr/bin/systemctl stop apt-daily.timer
/usr/bin/systemctl stop apt-daily-upgrade.timer

# INSTALL DEVUAN KEYRING
/usr/bin/dpkg -i "$DEVUAN_KEYRING"
/bin/rm -f "$DEVUAN_KEYRING"

# UPDATE
/usr/bin/apt update

# INSTALL BEOWULF PACKAGES TO INIT MIGRATION
if test $GNOME -eq 1 ; then
	/usr/bin/apt install task-gnome-desktop debian-pulseaudio-config-override -y
	# DISABLE GDM3 TO AVOID BLACK SCREEN AT REBOOT
	/usr/bin/systemctl disable gdm3
fi

if test $LXDE -eq 1 ; then
	/usr/bin/apt install task-lxde-desktop debian-pulseaudio-config-override -y
fi

if test $LXQT -eq 1 ; then
	echo "* Select Lightdm as Display manager when prompted!                            *"
	echo "* Hit Enter to continue                                                       *"
	read -r DUMMY
	/usr/bin/apt install task-lxqt-desktop debian-pulseaudio-config-override -y
fi

if test $XFCE -eq 1 ; then
	# Don't install recommends for task-xfce-desktop as it sucks in wicd but
	# migrating user is used to network-manager and this will spoil his experience.
	/usr/bin/apt install task-xfce-desktop --no-install-recommends -y
	/usr/bin/apt install debian-pulseaudio-config-override -y
	# Set network-manager to manually installed or it will be autoremoved later.
	/usr/bin/apt install network-manager -y
	/usr/bin/apt install network-manager-gnome -y
fi

if test $KDE -eq 1 ; then
	echo "* Select slim as Display manager when prompted!                               *"
	echo "* Hit Enter to continue                                                       *"
	read -r DUMMY
	/usr/bin/apt install task-kde-desktop slim --no-install-recommends -y
	/usr/bin/apt install debian-pulseaudio-config-override -y
	/usr/bin/systemctl disable sddm
	/usr/bin/systemctl disable slim
	#/usr/bin/apt install network-manager -y
	#/usr/bin/apt install plasm-nm -y
fi

if test $MATE -eq 1 ; then
	# Don't install recommends for task-mate-desktop as it sucks in wicd but
	# migrating user is used to network-manager and this will spoil his experience.
	/usr/bin/apt install task-mate-desktop --no-install-recommends -y
	/usr/bin/apt install debian-pulseaudio-config-override -y
	# Set network-manager to manually installed or it will be autoremoved later.
	/usr/bin/apt install network-manager -y
	/usr/bin/apt install network-manager-gnome -y
fi


# DOWNLOAD PACKAGES FOR LATER USE
# TODO CHECK AND RETRY IF DOWNLOAD FAILED?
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
if test $INSTALL_DBUS -eq 1 ; then
	/usr/bin/apt-get download dbus
	/usr/bin/apt-get download dbus-x11
	/usr/bin/apt-get download libdbus-1-3
fi

# REMOVE SOME SYSTEMD RELATED PACKAGES THAT GET IN THE WAY
/usr/bin/dpkg --purge --force-all dbus-user-session
/usr/bin/dpkg --purge --force-all iio-sensor-proxy
/usr/bin/dpkg --purge --force-all libnss-systemd
/usr/bin/dpkg --purge --force-all libpam-systemd
/usr/bin/dpkg --purge --force-all plymouth-label
/usr/bin/dpkg --purge --force-all plymouth
/usr/bin/dpkg --purge --force-all libplymouth4
# Don't remove breaks desktop-base
#/usr/bin/dpkg --purge --force-all fonts-quicksand
/usr/bin/dpkg --purge --force-all udev
/usr/bin/dpkg --purge --force-all libudev1

# DETECT LIBSYSTEMD AND SAVE A COPY TO KEEP APT HAPPY
LIBSYSTEMD=$(/usr/bin/dpkg -L libsystemd0 | /usr/bin/grep ".so.0.")
/usr/bin/cp "$LIBSYSTEMD" "$LIBSYSTEMD".bak
# BEGIN TO REMOVE SYSTEMD
/usr/bin/dpkg --purge --force-all systemd-sysv
# Don't remove it here we need it to reboot the box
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
if test $INSTALL_DBUS -eq 1 ; then
	/usr/bin/dpkg -i --force-all ./dbus_*.deb
	/usr/bin/dpkg -i --force-all ./dbus-x11*.deb
	/usr/bin/dpkg -i --force-all ./libdbus*.deb
fi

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
if test $INSTALL_DBUS -eq 1 ; then
	/bin/rm -f dbus_*.deb
	/bin/rm -f dbus-x11*.deb
	/bin/rm -f libdbus*.deb
fi

# CHECK FOR INITTAB AND INSTALL IF MISSING
if test -f /etc/inittab ; then
	echo "Checking for existence of /etc/inittab: found"
else
	/usr/bin/cp /usr/share/sysvinit/inittab /etc/inittab
fi

# INSTRUCTIONS FOR STAGE 2
echo "********************************************************************************"
if test $KDE -eq 1 -o $GNOME -eq 1 ; then
	echo "*  You will be rebooted to console.                                             *"
fi
echo "*  After reboot remove references to debian buster from /etc/apt/sources.list  *"
echo "*  and run in a root terminal: export PATH=\$PATH:/usr/sbin:/sbin               *"
echo "*  and run: dpkg --purge --force-all systemd                                   *"
if test $LXQT -eq 1 -o $LXDE -eq 1 ; then
	echo "*  reconfigure your /etc/network/interfaces file to use old-fashion network    *"
	echo "*  names e.g. eth0 or wlan0 (or add net.ifnames=1 to grub command line),       *"
	echo "*  you will be prompted to do it now if you like                               *"
fi
if test $LXDE -eq 1 ; then
	echo "*  also check and reconfigure your wicd preferences                            *"
fi
if test $LXQT -eq 1 ; then
	echo "*  also check and reconfigure your connman-ui preferences                      *"
fi
echo "*  and run: apt install --reinstall elogind                                    *"
echo "*  and run: apt update                                                         *"
echo "*  and run: apt upgrade                                                        *"
echo "*  and run: apt dist-upgrade                                                   *"
# Don't run apt autoremove --purge or we risk deleting some conf files from packages
# we erroneously removed 
echo "*  and run: apt autoremove                                                     *"
if test $INSTALL_SLIM -eq 1 ; then
	echo "*  and run: apt install slim  (and select slim as display manager)             *"
fi
if test $KDE -eq 1 ; then
	echo "*  and run: update-rc.d slim enable                                            *"
fi
echo "*  and run: reboot                                                             *"
echo "********************************************************************************"

if test $LXQT -eq 1 -o $LXDE -eq 1 ; then
	# WAIT FOR USER TO READ
	echo "Hit Enter to continue"
	read -r DUMMY

	echo "Do you want to edit /etc/network/interfaces now? [y|n]"
	read -r ANS
	if test "x$ANS" = "xy" -o "x$ANS" = "xY"; then
		cp /etc/network/interfaces /etc/network/interfaces.bak
		/usr/bin/nano /etc/network/interfaces
	fi
fi

# DONE
echo "Hit Enter to reboot"
read -r DUMMY

# CLEANUP
/bin/rm -f /etc/apt/preferences.d/beowulf
/bin/rm -f "$LIBSYSTEMD"

# SYSTEMD IS STILL RUNNING SO USE IT FOR A CLEANER REBOOT
/usr/bin/systemctl reboot
