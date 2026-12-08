#!/bin/bash

set -e

export BOX=$1
export NETWORK_PREFIX=${2}
export NETWORK_MASK=${3}
export NETWORK_SERVER_IP=${4}
export NETWORK_FRONTEND_IP=${5}
export NETWORK_BRIDGE=${6}
export HOSTS_COUNT=${7}
export OAR_FTP_HOST=${8}
export OAR_FTP_DISTRIB=${9}
export DEBIAN_EXTRA_DISTRIB=${10}
export DEBIAN_FRONTEND=noninteractive
export OAR_APT_OPTS=""
export PGSQL_VERSION=16
export STAMP_PATH_PREFIX=/var/lib/vagrant-provision/stamp

if [ -z "$BOX" -o -z "$NETWORK_PREFIX" -o -z "$NETWORK_MASK" -o -z "$NETWORK_SERVER_IP" -o -z "$NETWORK_FRONTEND_IP" -o -z "$NETWORK_BRIDGE" -o -z "$HOSTS_COUNT" -o -z "$OAR_FTP_HOST" ]; then
  echo "Error: usage is $0 BOX NETWORK_PREFIX NETWORK_MASK NETWORK_SERVER_IP NETWORK_FRONTEND_IP NETWORK_BRIDGE HOSTS_COUNT OAR_FTP_HOST [OAR_FTP_DISTRIB]" 1>&2
  exit 1
fi

mkdir -p ${STAMP_PATH_PREFIX%/*}

stamp="fix root ssh"
[ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
  echo -ne "##\n## $stamp\n##\n"
  set -x
  if [ ! -f /root/.ssh/id_rsa -a ! -f /root/.ssh/id_rsa.pub -a ! -f /root/.ssh/authorized_keys -a ! -f /root/.ssh/config ]; then
    ssh-keygen -t rsa -N "" -f /root/.ssh/id_rsa
    cat /root/.ssh/id_rsa.pub >>/root/.ssh/authorized_keys
    cat <<EOF >/root/.ssh/config
host *
  StrictHostKeyChecking no
EOF
  elif [ ! -f /root/.ssh/id_rsa -o ! -f /root/.ssh/id_rsa.pub -o ! -f /root/.ssh/authorized_keys ]; then
    echo "Error: one of the ssh key files is missing" 1>&2
    exit 1
  fi
  touch $STAMP_PATH_PREFIX.${stamp// /_}
)

stamp="fix box bugs"
[ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
  echo -ne "##\n## $stamp\n##\n"
  set -x
  rm -rfv /etc/udev/rules.d/70-persistent-net.rules
  #echo 'set grub-pc/install_devices /dev/sda' | debconf-communicate
  touch $STAMP_PATH_PREFIX.${stamp// /_}
)

stamp="provision etc hosts"
[ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
  echo -ne "##\n## $stamp\n##\n"
  set -x
  echo ${NETWORK_SERVER_IP} server >> /etc/hosts
  echo ${NETWORK_FRONTEND_IP} frontend >> /etc/hosts
  for ((i=1;i<=$HOSTS_COUNT;i++)); do
    echo ${NETWORK_PREFIX}.$((10+i)) node-$i >> /etc/hosts
  done
  touch $STAMP_PATH_PREFIX.${stamp// /_}
)

stamp="Drop apt sources repository"
[ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
  echo -ne "##\n## $stamp\n##\n"
  set -x
  rm "/etc/apt/sources.list.d/cappelikan.sources"
  rm "/etc/apt/sources.list.d/home-alvistack.sources"
  rm "/etc/apt/keyrings/cappelikan.asc"
  rm "/etc/apt/keyrings/home-alvistack.asc"
  touch $STAMP_PATH_PREFIX.${stamp// /_}
)

stamp="Drop Puppet repository"
[ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
  echo -ne "##\n## $stamp\n##\n"
  set -x
  rm -f /etc/apt/sources.list.d/puppetlabs.list
  touch $STAMP_PATH_PREFIX.${stamp// /_}
)

stamp="Setup APT sources and preferences packages"
[ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
  echo -ne "##\n## $stamp\n##\n"
  set -x
  apt-get update
  apt-get install -y gnupg
  if [ -n "$OAR_FTP_DISTRIB" ]; then
    cat <<EOF >/etc/apt/sources.list.d/oar-ftp.list
deb http://$OAR_FTP_HOST/oar/2.5/debian/ $OAR_FTP_DISTRIB main
EOF
    wget -q -O /etc/apt/trusted.gpg.d/oarmaster.asc http://$OAR_FTP_HOST/oar/oarmaster.asc
  fi
  if [ -n "$DEBIAN_EXTRA_DISTRIB" ]; then
    cat <<EOF >/etc/apt/sources.list.d/$DEBIAN_EXTRA_DISTRIB.list
deb http://ftp.debian.org/debian/ $DEBIAN_EXTRA_DISTRIB main
EOF
  fi
  #Sid is useless now
  #  cat <<EOF > /etc/apt/sources.list.d/sid.list
  #deb http://ftp.debian.org/debian/ sid main
  #EOF
  #Backports are already in the sources.list file
  #  cat <<EOF > /etc/apt/sources.list.d/trixie-backports.list
  #deb http://ftp.debian.org/debian/ trixie-backports main
  #EOF

  # Useless ?
  # cat <<EOF >/etc/apt/apt.conf.d/00defaultrelease
  # APT::Default-Release "trixie"
  # EOF

  #   if [ -n "$DEBIAN_EXTRA_DISTRIB" ]; then
  #     cat <<EOF >/etc/apt/preferences.d/oar-packages-preferences
  # Package: oar-* liboar-perl
  # Pin: release n=$DEBIAN_EXTRA_DISTRIB
  # Pin-Priority: 999
  #
  # EOF
  #   fi
  #   cat <<EOF >>/etc/apt/preferences.d/oar-packages-preferences
  # Package: oar-* liboar-perl
  # Pin: release n=trixie-backports
  # Pin-Priority: 998
  #
  # Package: *
  # Pin: origin "$OAR_FTP_HOST"
  # Pin-Priority: 999
  #
  # Package: *
  # Pin: release n=trixie-backports
  # Pin-Priority: -1
  #
  # Package: *
  # Pin: release n=sid
  # Pin-Priority: -1
  #
  # Package: *
  # Pin: release n=trixie
  # Pin-Priority: 500
  # EOF
  touch $STAMP_PATH_PREFIX.${stamp// /_}
)

stamp="update system"
[ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
  echo -ne "##\n## $stamp\n##\n"
  set -x
  apt-get update
  echo "grub-pc grub-pc/install_devices multiselect $(ls /dev/?da)" | debconf-set-selections
  apt-get upgrade -y
  touch $STAMP_PATH_PREFIX.${stamp// /_}
)

stamp="install common packages"
[ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
  echo -ne "##\n## $stamp\n##\n"
  set -x
  apt-get install -y rsync jq
  touch $STAMP_PATH_PREFIX.${stamp// /_}
)

case $BOX in
  server)
    stamp="configure bridge routing"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      sysctl net.ipv4.ip_forward=1
      iptables -t nat -A POSTROUTING -s $NETWORK_PREFIX.0/$NETWORK_MASK -j MASQUERADE
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="install and configure postgresql server"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      apt-get install -y postgresql-$PGSQL_VERSION
      PGSQL_CONFDIR=/etc/postgresql/$PGSQL_VERSION/main
      sed -i -e "s/#listen_addresses = 'localhost'/listen_addresses = '*'/" $PGSQL_CONFDIR/postgresql.conf
      cat <<EOF >> $PGSQL_CONFDIR/pg_hba.conf
#Access to OAR database
host oar all ${NETWORK_PREFIX}.0/${NETWORK_MASK} md5
EOF
      service postgresql restart
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="install oar-server package"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n" ; set -x
      apt-get install -y $OAR_APT_OPTS oar-server oar-server-pgsql
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="set oar config"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      sed -i \
        -e 's/^\(DB_TYPE\)=.*/\1="Pg"/' \
        -e 's/^\(DB_HOSTNAME\)=.*/\1="server"/' \
        -e 's/^\(DB_PORT\)=.*/\1="5432"/' \
        -e 's/^\(DB_BASE_PASSWD\)=.*/\1="oar"/' \
        -e 's/^\(DB_BASE_LOGIN\)=.*/\1="oar"/' \
        -e 's/^\(DB_BASE_PASSWD_RO\)=.*/\1="oar_ro"/' \
        -e 's/^\(DB_BASE_LOGIN_RO\)=.*/\1="oar_ro"/' \
        -e 's/^\(SERVER_HOSTNAME\)=.*/\1="server"/' \
        -e 's/^\(LOG_LEVEL\)=.*/\1="5"/' \
        -e 's/^#\(JOB_RESOURCE_MANAGER_PROPERTY_DB_FIELD=\"cpuset\".*\)/\1/' \
        -e 's/^#\(CPUSET_PATH\=\"\/oar\".*\)/\1/' \
        -e 's/^#\(WALLTIME_CHANGE_ENABLED\)=.*/\1="yes"/' \
        -e 's/^#\(WALLTIME_MAX_INCREASE\)=.*/\1=-1/' \
        -e 's/^#\(DEPLOY_COSYSTEM_JOB_EXEC_SYSTEM\)=.*/\1="systemd-run"/' \
      /etc/oar/oar.conf
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="create oar db"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      oar-database --create --db-is-local --db-admin-user root
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="create oar resources"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      if [ $HOSTS_COUNT -gt 0 ]; then
        CPU_COUNT=$(lscpu -J | jq -r '.lscpu | map(select(.field == "Socket(s):")) | .[].data')
        CORE_COUNT=$(lscpu -J | jq -r '.lscpu | map(select(.field == "Core(s) per socket:")) | .[].data')
        THREAD_COUNT=$(lscpu -J | jq -r '.lscpu | map(select(.field == "Thread(s) per core:")) | .[].data')
        oar_resources_add -H $HOSTS_COUNT -C $CPU_COUNT -c $CORE_COUNT -t $THREAD_COUNT | tee /tmp/oar_create_resources
        sync
        . /tmp/oar_create_resources
      fi
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="start oar-server"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      service oar-server start
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

  ;;
  frontend)
    stamp="create some users"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      for i in {1..3}; do
        # Use /homenfs instead of /home, so that /home/vagrant is left apart on nodes
        mkdir -p /homenfs
        useradd --home /homenfs/user$i -N -m -s /bin/bash user$i
        echo "user$i:vagrant" | chpasswd
        cp -a /root/.ssh /homenfs/user$i/
        cat >>/homenfs/user$i/.bashrc <<'EOF'
function _oarsh_complete_() {
  if [ -n "$OAR_NODEFILE" -a "$COMP_CWORD" -eq 1 ]; then
    local word=${comp_words[comp_cword]}
    local list=$(cat $OAR_NODEFILE | uniq | tr '\n' ' ')
    COMPREPLY=($(compgen -W "$list" -- "${word}"))
  fi
}
complete -o default -F _oarsh_complete_ oarsh

if [ "$PS1" ]; then
   __oar_ps1_remaining_time(){
      if [ -n "$OAR_JOB_WALLTIME_SECONDS" -a -n "$OAR_NODE_FILE" -a -r "$OAR_NODE_FILE" ]; then
         DATE_NOW=$(date +%s)
         DATE_JOB_START=$(stat -c %Y $OAR_NODE_FILE)
         DATE_TMP=$OAR_JOB_WALLTIME_SECONDS
         ((DATE_TMP = (DATE_TMP - DATE_NOW + DATE_JOB_START) / 60))
         echo -n "$DATE_TMP"
      fi
   }
   PS1='[\u@\h|\W]$([ -n "$OAR_NODE_FILE" ] && echo -n "(\[\e[1;32m\]$OAR_JOB_ID\[\e[0m\]-->\[\e[1;34m\]$(__oar_ps1_remaining_time)mn\[\e[0m\])")\$ '
   if [ -n "$OAR_NODE_FILE" ]; then
      echo "[OAR] OAR_JOB_ID=$OAR_JOB_ID"
      echo "[OAR] Your nodes are:"
      sort $OAR_NODE_FILE | uniq -c | awk '{printf("      %s*%d", $2, $1)}END{printf("\n")}' | sed -e 's/,$//'
   fi
fi
EOF
        chown user$i:users /homenfs/user$i -R
      done
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="configure NFS server"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      apt-get install -y nfs-kernel-server
      cat <<EOF >/etc/exports
/homenfs/ ${NETWORK_PREFIX}.0/${NETWORK_MASK} (rw,no_subtree_check)
EOF
      service nfs-kernel-server restart
      exportfs -rv
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="install and configure NIS server and client"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      NISDOMAIN="MyNISDomain"
      echo "nis nis/domain string $NISDOMAIN" | debconf-set-selections
      echo $NISDOMAIN > /etc/defaultdomain
      apt-get install -y nis
      systemctl enable ypserv.service
      systemctl enable yppasswdd.service
      systemctl enable ypxfrd.service
      systemctl start ypserv.service
      systemctl start yppasswdd.service
      systemctl start ypxfrd.service
      /usr/lib/yp/ypinit -m < /dev/null 2> /dev/null
      systemctl start ypxfrd.service
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="install oar-user"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      apt-get install -y $OAR_APT_OPTS oar-user oar-user-pgsql
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="set oar config"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      sed -i \
          -e 's/^\(DB_TYPE\)=.*/\1="Pg"/' \
          -e 's/^\(DB_HOSTNAME\)=.*/\1="server"/' \
          -e 's/^\(DB_PORT\)=.*/\1="5432"/' \
          -e 's/^\(DB_BASE_PASSWD\)=.*/\1="oar"/' \
          -e 's/^\(DB_BASE_LOGIN\)=.*/\1="oar"/' \
          -e 's/^\(DB_BASE_PASSWD_RO\)=.*/\1="oar_ro"/' \
          -e 's/^\(DB_BASE_LOGIN_RO\)=.*/\1="oar_ro"/' \
          -e 's/^\(SERVER_HOSTNAME\)=.*/\1="server"/' \
          -e 's/^\(LOG_LEVEL\)=.*/\1="3"/' \
          -e 's/^#\(WALLTIME_CHANGE_ENABLED\)=.*/\1="yes"/' \
          -e 's/^#\(WALLTIME_MAX_INCREASE\)=.*/\1=-1/' \
          /etc/oar/oar.conf
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="setup ssh for oar user"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      rsync -avz server:/var/lib/oar/.ssh /var/lib/oar/
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="install oar-web-status"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      apt-get install -y $OAR_APT_OPTS oar-web-status libdbd-pg-perl php-pgsql
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="set oar-web-status configs"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      sed -i \
          -e "s/^\(username =\).*/\1 oar_ro/" \
          -e "s/^\(password =\).*/\1 oar_ro/" \
          -e "s/^\(dbtype =\).*/\1 psql/" \
          -e "s/^\(dbport =\).*/\1 5432/" \
          -e "s/^\(hostname =\).*/\1 server/" \
          /etc/oar/monika.conf
      sed -i \
          -e "s/^\(\$CONF\['db_type'\]=\).*/\1\"pg\";/" \
          -e "s/^\(\$CONF\['db_server'\]=\).*/\1\"server\";/" \
          -e "s/^\(\$CONF\['db_port'\]=\).*/\1\"5432\";/" \
          -e "s/\"My OAR resources\"/\"oar-vagrant resources\";/" \
          /etc/oar/drawgantt-config.inc.php
      a2enmod cgi
      a2enconf oar-web-status
      service apache2 restart
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="install OAR RESTful api"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      apt-get install -y $OAR_APT_OPTS oar-restful-api oidentd libapache2-mod-fcgid apache2-suexec-custom
      a2enmod ident
      a2enmod rewrite
      a2enmod headers
      a2enmod fcgid
      a2enmod suexec
      sed -i -e '1s@^/var/www.*@/usr/lib/cgi-bin@' /etc/apache2/suexec/www-data
      sed -i -e 's@#\(FastCgiWrapper /usr/lib/apache2/suexec\)@\1@' /etc/apache2/mods-available/fcgid.conf
      sed -i -e 's@Require local@Require all granted@' /etc/oar/apache2/oar-restful-api.conf
      a2enconf oar-restful-api
      service apache2 restart
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

  ;;
  nodes)
    stamp="configure bridge routing"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      ip route del default
      ip route add default via $NETWORK_SERVER_IP
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="mount NFS home"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      apt-get install -y nfs-common
      # Use /homenfs instead of /home, so that /home/vagrant/.ssh/authorized_keys is left untouched
      mkdir -p /homenfs
      echo "${NETWORK_FRONTEND_IP}:/homenfs /homenfs nfs vers=3 0 0" >> /etc/fstab
      mount /homenfs
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="install and configure NIS client"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      NISDOMAIN="MyNISDomain"
      echo "nis nis/domain string $NISDOMAIN" | debconf-set-selections
      apt-get install -y nis
      echo $NISDOMAIN >/etc/defaultdomain
      echo "ypserver frontend" >>/etc/yp.conf
      systemctl enable ypbind.service
      systemctl start ypbind.service
      echo "+::::::" >> /etc/passwd
      sed -i -e 's/^\(\(passwd\|shadow\|group\):.*\)/\1 nis/' /etc/nsswitch.conf
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="install oar-node"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      apt-get install -y $OAR_APT_OPTS oar-node
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="start oar-node"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      cat >> /etc/default/oar-node <<'EOF'
OAR_NODE_NAME=$(hostname -f)
OARSERVER="server"
start_oar_node() {
    test -n "$OARSERVER" || exit 0
    ssh $OARSERVER oarnodesetting -s Alive -h $OAR_NODE_NAME
}

stop_oar_node() {
    test -n "$OARSERVER" || exit 0
    ssh $OARSERVER oarnodesetting -s Absent -h $OAR_NODE_NAME
}
EOF
      service oar-node restart
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="setup ssh for oar user"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      rsync -avz server:/var/lib/oar/.ssh /var/lib/oar/
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="fix ssh for oar user"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      sed -i -e 's/^oar:!:/oar:*:/' /etc/shadow
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="forbid user ssh to node"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      cat <<EOF >> /etc/security/access.conf
+ : ALL : LOCAL
- : ALL EXCEPT root oar
EOF
      sed -i -e "s/^#[[:space:]]\+\(account[[:space:]]\+required[[:space:]]\+pam_access.so.*\)$/\1/" /etc/pam.d/login
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

    stamp="enable cgroup v1 and reboot"
    [ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
      echo -ne "##\n## $stamp\n##\n"
      set -x
      sed -i -e 's/^\(GRUB_CMDLINE_LINUX\)="\?\([^"]*\)"\?$/\1="\2 systemd.unified_cgroup_hierarchy=false systemd.legacy_systemd_cgroup_controller=true"/' /etc/default/grub
      update-grub
      apt-get install -y dtach
      echo -ne "!!! REBOOTING NODE to enable cgroup v1: node should be ready soon !!!"
      dtach -n -- bash -c "sleep 3 ; systemctl reboot"
      touch $STAMP_PATH_PREFIX.${stamp// /_}
    )

  ;;
  *)
    echo "Error: unknown BOX" 2>&1
    exit 1
  ;;
esac

stamp="Apply patched files"
[ -e $STAMP_PATH_PREFIX.${stamp// /_} ] || (
  echo -ne "##\n## $stamp\n##\n"
  set -x
  if [ -d /vagrant/patch ]; then
    for dd in '/all' "/$BOX"; do
      [ -d "/vagrant/patch$dd/" ] && find "/vagrant/patch$dd/" -type f -exec bash -c 'f="$2"; if [ -e ${f#/vagrant/patch$1} ]; then mv ${f#/vagrant/patch$1}{,.orig} ; ln -sfv $f ${f#/vagrant/patch$1}; fi' shell "$dd" {} \;
    done
  fi
  touch $STAMP_PATH_PREFIX.${stamp// /_}
)
