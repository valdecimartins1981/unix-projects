#!/bin/bash

# ==============================================================================
# Healthcheck Red Hat Enterprise Linux 6, 7, 8 e 9
# Objetivo: Coletar informações pré/pós-migração ou pré/pós-reboot
# Observação: Coleta sem dmesg e sem cópia de logs do rsyslog
# Responsável pela análise: Valdeci Aparecido Martins
# ==============================================================================

HOST=$(hostname -f 2>/dev/null || hostname)
DATA=$(date +%Y%m%d_%H%M%S)
BASE_DIR="/tmp/${HOST}_healthcheck_${DATA}"
OUT_FILE="${BASE_DIR}/system_healthcheck.txt"

mkdir -p "$BASE_DIR"

run_cmd() {
            TITLE="$1"
                CMD="$2"

                    echo
                        echo "============================================================================="
                            echo "### ${TITLE}"
                                echo "============================================================================="
                                    echo "# Comando: ${CMD}"
                                        echo

                                            bash -c "$CMD" 2>&1
                                                RC=$?

                                                    echo
                                                        echo "# Return Code: ${RC}"
                                                            echo
                                                    }

                                            cmd_exists() {
                                                        command -v "$1" >/dev/null 2>&1
                                                }

                                        copy_if_exists() {
                                                    SRC="$1"
                                                        DST="$2"

                                                            if [ -e "$SRC" ]; then
                                                                            cp -a "$SRC" "$DST" 2>/dev/null
                                                                                fi
                                                                        }

                                                                echo "Iniciando coleta em: $BASE_DIR"

                                                                {
                                                                        echo "============================================================================="
                                                                        echo " HEALTHCHECK DO SERVIDOR - RHEL 6/7/8/9"
                                                                        echo "============================================================================="
                                                                        echo "Hostname...............: $HOST"
                                                                        echo "Data/Hora da coleta....: $(date)"
                                                                        echo "Sistema Operacional....: $(cat /etc/redhat-release 2>/dev/null)"
                                                                        echo "Kernel.................: $(uname -r)"
                                                                        echo "Diretório da coleta....: $BASE_DIR"
                                                                        echo "Observação.............: Sem dmesg e sem cópia de /var/log/messages, secure, cron e boot.log"
                                                                        echo "============================================================================="
                                                                        echo


                                                                        # ==============================================================================
                                                                        # 1. IDENTIFICAÇÃO DO SISTEMA
                                                                        # ==============================================================================

                                                                        run_cmd "Hostname curto" "hostname"
                                                                        run_cmd "Hostname FQDN" "hostname -f"
                                                                        run_cmd "Data e hora atual" "date"
                                                                        run_cmd "Uptime e carga média" "uptime"
                                                                        run_cmd "Versão Red Hat" "cat /etc/redhat-release"
                                                                        run_cmd "Informações do kernel" "uname -a"

                                                                        if [ -f /etc/os-release ]; then
                                                                                    run_cmd "Arquivo /etc/os-release" "cat /etc/os-release"
                                                                        fi

                                                                        if cmd_exists hostnamectl; then
                                                                                    run_cmd "hostnamectl" "hostnamectl"
                                                                        fi

                                                                        if cmd_exists dmidecode; then
                                                                                    run_cmd "Modelo do hardware/VM" "dmidecode -s system-product-name"
                                                                                        run_cmd "Serial do hardware/VM" "dmidecode -s system-serial-number"
                                                                        fi

                                                                        if cmd_exists virt-what; then
                                                                                    run_cmd "Identificação de virtualização - virt-what" "virt-what"
                                                                        fi

                                                                        if cmd_exists systemd-detect-virt; then
                                                                                    run_cmd "Identificação de virtualização - systemd-detect-virt" "systemd-detect-virt"
                                                                        fi


                                                                        # ==============================================================================
                                                                        # 2. CPU, MEMÓRIA E SWAP
                                                                        # ==============================================================================

                                                                        if cmd_exists lscpu; then
                                                                                    run_cmd "Informações de CPU" "lscpu"
                                                                        fi

                                                                        run_cmd "Quantidade de CPUs" "grep -c '^processor' /proc/cpuinfo"
                                                                        run_cmd "Memória em formato legível" "free -h || free -m"
                                                                        run_cmd "Detalhes de memória" "cat /proc/meminfo"
                                                                        run_cmd "Swap ativa" "cat /proc/swaps"

                                                                        if cmd_exists swapon; then
                                                                                    run_cmd "Swap via swapon" "swapon -s || swapon --show"
                                                                        fi

                                                                        if cmd_exists vmstat; then
                                                                                    run_cmd "Amostra de CPU, memória, paging e run queue" "vmstat 1 10"
                                                                        fi


                                                                        # ==============================================================================
                                                                        # 3. FILESYSTEMS, FSTAB E MONTAGENS
                                                                        # ==============================================================================

                                                                        run_cmd "Filesystems com tipo e uso - df -hT" "df -hT"
                                                                        run_cmd "Uso de inodes - df -i" "df -i"
                                                                        run_cmd "Arquivo de persistência de montagem - /etc/fstab" "cat /etc/fstab"
                                                                        run_cmd "Montagens ativas - mount" "mount"

                                                                        if cmd_exists findmnt; then
                                                                                    run_cmd "Árvore de montagens - findmnt" "findmnt"
                                                                        fi

                                                                        run_cmd "Filesystems potencialmente em read-only" "mount | grep -i 'ro,' || echo 'Nenhum filesystem read-only identificado pelo filtro ro,'"
                                                                        run_cmd "Filesystems acima de 89 por cento" "df -PTh | awk 'NR==1 || int(\$6) > 89 {print}'"


                                                                        # ==============================================================================
                                                                        # 4. DISCOS, PARTICIONAMENTO, LVM E MULTIPATH
                                                                        # ==============================================================================

                                                                        if cmd_exists lsblk; then
                                                                                    run_cmd "Discos e partições - lsblk" "lsblk"
                                                                                        run_cmd "Discos e partições detalhado - lsblk" "lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT,UUID,MODEL,SERIAL"
                                                                        fi

                                                                        if cmd_exists blkid; then
                                                                                    run_cmd "UUIDs e tipos de filesystem - blkid" "blkid"
                                                                        fi

                                                                        if cmd_exists fdisk; then
                                                                                    run_cmd "Tabela de partições - fdisk -l" "fdisk -l"
                                                                        fi

                                                                        if cmd_exists pvs; then
                                                                                    run_cmd "Physical Volumes - pvs" "pvs"
                                                                        fi

                                                                        if cmd_exists vgs; then
                                                                                    run_cmd "Volume Groups - vgs" "vgs"
                                                                        fi

                                                                        if cmd_exists lvs; then
                                                                                    run_cmd "Logical Volumes - lvs" "lvs"
                                                                                        run_cmd "Logical Volumes com devices" "lvs -a -o +devices"
                                                                        fi

                                                                        if cmd_exists multipath; then
                                                                                    run_cmd "Multipath - mapas e caminhos" "multipath -ll"
                                                                        fi

                                                                        if cmd_exists multipathd; then
                                                                                    run_cmd "Multipath paths" "multipathd show paths"
                                                                                        run_cmd "Multipath maps" "multipathd show maps"
                                                                        fi


                                                                        # ==============================================================================
                                                                        # 5. REDE
                                                                        # ==============================================================================

                                                                        if cmd_exists ifconfig; then
                                                                                    run_cmd "Interfaces de rede - ifconfig -a" "ifconfig -a"
                                                                        fi

                                                                        if cmd_exists ip; then
                                                                                    run_cmd "Endereços IP - ip addr show" "ip addr show"
                                                                                        run_cmd "Estado dos links - ip link show" "ip link show"
                                                                                            run_cmd "Rotas - ip route show" "ip route show"
                                                                                                run_cmd "Regras de roteamento - ip rule show" "ip rule show"
                                                                        fi

                                                                        if cmd_exists netstat; then
                                                                                    run_cmd "Tabela de rotas - netstat -rn" "netstat -rn"
                                                                                        run_cmd "Portas em escuta - netstat -tulpen" "netstat -tulpen"
                                                                        fi

                                                                        if cmd_exists ss; then
                                                                                    run_cmd "Portas em escuta - ss -tulpen" "ss -tulpen"
                                                                        fi

                                                                        run_cmd "Arquivo /etc/hosts" "cat /etc/hosts"
                                                                        run_cmd "Arquivo /etc/resolv.conf" "cat /etc/resolv.conf"

                                                                        if cmd_exists nmcli; then
                                                                                    run_cmd "NetworkManager - status dos devices" "nmcli device status"
                                                                                        run_cmd "NetworkManager - conexões configuradas" "nmcli connection show"
                                                                                            run_cmd "NetworkManager - conexões com arquivo de origem" "nmcli -f NAME,UUID,TYPE,DEVICE,FILENAME connection show"
                                                                        fi


                                                                        # ==============================================================================
                                                                        # 6. PERSISTÊNCIA DE REDE
                                                                        # ==============================================================================

                                                                        run_cmd "Arquivos ifcfg legados - /etc/sysconfig/network-scripts" "ls -l /etc/sysconfig/network-scripts/ 2>/dev/null"
                                                                        run_cmd "Conteúdo dos arquivos ifcfg" "cat /etc/sysconfig/network-scripts/ifcfg-* 2>/dev/null"

                                                                        run_cmd "Arquivos route-* e rule-* legados" "ls -l /etc/sysconfig/network-scripts/route-* /etc/sysconfig/network-scripts/rule-* 2>/dev/null"
                                                                        run_cmd "Conteúdo dos arquivos route-* e rule-*" "cat /etc/sysconfig/network-scripts/route-* /etc/sysconfig/network-scripts/rule-* 2>/dev/null"

                                                                        run_cmd "Perfis NetworkManager keyfile" "ls -l /etc/NetworkManager/system-connections/ 2>/dev/null"

                                                                        run_cmd "Resumo dos perfis .nmconnection" "grep -R '^\[connection\]\|^id=\|^uuid=\|^type=\|^interface-name=\|^method=\|^address\|^gateway\|^dns' /etc/NetworkManager/system-connections/ 2>/dev/null"

                                                                        if [ -f /etc/sysconfig/network ]; then
                                                                                    run_cmd "Arquivo /etc/sysconfig/network" "cat /etc/sysconfig/network"
                                                                        fi

                                                                        if [ -f /etc/udev/rules.d/70-persistent-net.rules ]; then
                                                                                    run_cmd "Regras persistentes de interface - RHEL 6" "cat /etc/udev/rules.d/70-persistent-net.rules"
                                                                        fi


                                                                        # ==============================================================================
                                                                        # 7. DNS E RESOLUÇÃO
                                                                        # ==============================================================================

                                                                        run_cmd "Resolução do hostname local" "getent hosts $HOST"

                                                                        if cmd_exists nslookup; then
                                                                                    run_cmd "nslookup do hostname" "nslookup $HOST"
                                                                        fi

                                                                        if cmd_exists dig; then
                                                                                    run_cmd "dig do hostname" "dig $HOST"
                                                                        fi

                                                                        if cmd_exists resolvectl; then
                                                                                    run_cmd "Status DNS via resolvectl" "resolvectl status"
                                                                        fi


                                                                        # ==============================================================================
                                                                        # 8. SERVIÇOS - RHEL 6 E RHEL 7/8/9
                                                                        # ==============================================================================

                                                                        if cmd_exists systemctl; then
                                                                                    run_cmd "Serviços com falha - systemctl --failed" "systemctl --failed"
                                                                                        run_cmd "Serviços em execução - systemd" "systemctl list-units --type=service --state=running"
                                                                                            run_cmd "Serviços habilitados - systemd" "systemctl list-unit-files --type=service | grep enabled"
                                                                                                run_cmd "Target default" "systemctl get-default"

                                                                                                    run_cmd "Status sshd" "systemctl status sshd --no-pager"
                                                                                                        run_cmd "Status NetworkManager" "systemctl status NetworkManager --no-pager"
                                                                                                            run_cmd "Status crond" "systemctl status crond --no-pager"
                                                                                                                run_cmd "Status firewalld" "systemctl status firewalld --no-pager"
                                                                                                                    run_cmd "Status chronyd" "systemctl status chronyd --no-pager"
                                                                        fi

                                                                        if cmd_exists service; then
                                                                                    run_cmd "Status geral dos serviços - service --status-all" "service --status-all"
                                                                                        run_cmd "Status sshd - service" "service sshd status"
                                                                                            run_cmd "Status network - service" "service network status"
                                                                                                run_cmd "Status crond - service" "service crond status"
                                                                                                    run_cmd "Status ntpd - service" "service ntpd status"
                                                                        fi

                                                                        if cmd_exists chkconfig; then
                                                                                    run_cmd "Serviços configurados por runlevel - chkconfig" "chkconfig --list"
                                                                        fi

                                                                        if cmd_exists runlevel; then
                                                                                    run_cmd "Runlevel atual" "runlevel"
                                                                        fi


                                                                        # ==============================================================================
                                                                        # 9. NTP / CHRONY
                                                                        # ==============================================================================

                                                                        if cmd_exists timedatectl; then
                                                                                    run_cmd "Data, hora, timezone e sincronismo" "timedatectl"
                                                                        fi

                                                                        if cmd_exists chronyc; then
                                                                                    run_cmd "Chrony tracking" "chronyc tracking"
                                                                                        run_cmd "Chrony sources" "chronyc sources -v"
                                                                        fi

                                                                        if cmd_exists ntpq; then
                                                                                    run_cmd "NTP peers" "ntpq -p"
                                                                        fi


                                                                        # ==============================================================================
                                                                        # 10. SEGURANÇA, FIREWALL E SELINUX
                                                                        # ==============================================================================

                                                                        if cmd_exists getenforce; then
                                                                                    run_cmd "SELinux modo atual" "getenforce"
                                                                        fi

                                                                        if cmd_exists sestatus; then
                                                                                    run_cmd "SELinux status detalhado" "sestatus"
                                                                        fi

                                                                        if [ -f /etc/selinux/config ]; then
                                                                                    run_cmd "Configuração persistente SELinux" "cat /etc/selinux/config"
                                                                        fi

                                                                        if cmd_exists firewall-cmd; then
                                                                                    run_cmd "Estado do firewalld" "firewall-cmd --state"
                                                                                        run_cmd "Regras firewalld zona default" "firewall-cmd --list-all"
                                                                        fi

                                                                        if cmd_exists iptables; then
                                                                                    run_cmd "Regras iptables" "iptables -L -n -v"
                                                                        fi

                                                                        if cmd_exists ip6tables; then
                                                                                    run_cmd "Regras ip6tables" "ip6tables -L -n -v"
                                                                        fi

                                                                        if cmd_exists nft; then
                                                                                    run_cmd "Regras nftables" "nft list ruleset"
                                                                        fi


                                                                        # ==============================================================================
                                                                        # 11. KERNEL, BOOTLOADER E /BOOT
                                                                        # ==============================================================================

                                                                        run_cmd "Kernel ativo" "uname -r"
                                                                        run_cmd "Espaço em /boot e /boot/efi" "df -h /boot /boot/efi 2>/dev/null"
                                                                        run_cmd "Conteúdo de /boot" "ls -lh /boot 2>/dev/null"

                                                                        if cmd_exists grubby; then
                                                                                    run_cmd "Kernel default via grubby" "grubby --default-kernel"
                                                                                        run_cmd "Todos os kernels via grubby" "grubby --info=ALL"
                                                                        fi

                                                                        run_cmd "Pacotes de kernel instalados" "rpm -qa | grep -i '^kernel' | sort"

                                                                        if cmd_exists efibootmgr; then
                                                                                    run_cmd "Boot UEFI" "efibootmgr -v"
                                                                        fi

                                                                        if [ -f /boot/grub/grub.conf ]; then
                                                                                    run_cmd "GRUB legado - RHEL 6" "cat /boot/grub/grub.conf"
                                                                        fi

                                                                        if [ -f /boot/grub2/grub.cfg ]; then
                                                                                    run_cmd "GRUB2 - RHEL 7/8/9" "grep -E \"^menuentry|^set default|linux16|linuxefi|initrd\" /boot/grub2/grub.cfg"
                                                                        fi


                                                                        # ==============================================================================
                                                                        # 12. PACOTES, REPOSITÓRIOS E SUBSCRIPTION
                                                                        # ==============================================================================

                                                                        run_cmd "Pacotes RPM instalados" "rpm -qa | sort"

                                                                        if cmd_exists dnf; then
                                                                                    run_cmd "Repositórios DNF" "dnf repolist all"
                                                                                        run_cmd "Histórico DNF" "dnf history"
                                                                        fi

                                                                        if cmd_exists yum; then
                                                                                    run_cmd "Repositórios YUM" "yum repolist all"
                                                                                        run_cmd "Histórico YUM" "yum history"
                                                                        fi

                                                                        if cmd_exists subscription-manager; then
                                                                                    run_cmd "Status subscription-manager" "subscription-manager status"
                                                                                        run_cmd "Identidade subscription-manager" "subscription-manager identity"
                                                                        fi


                                                                        # ==============================================================================
                                                                        # 13. PROCESSOS E CARGA DO SISTEMA
                                                                        # ==============================================================================

                                                                        if cmd_exists top; then
                                                                                    run_cmd "Snapshot do top" "top -b -n 1"
                                                                        fi

                                                                        run_cmd "Top processos por CPU" "ps -eo pid,ppid,user,stat,pcpu,pmem,etime,args --sort=-pcpu | head -50"
                                                                        run_cmd "Top processos por memória" "ps -eo pid,ppid,user,stat,pcpu,pmem,etime,args --sort=-pmem | head -50"
                                                                        run_cmd "Processos zumbis" "ps -eo stat,pid,ppid,user,args | awk '\$1 ~ /Z/ {print}'"


                                                                        # ==============================================================================
                                                                        # 14. CRON E AGENDAMENTOS
                                                                        # ==============================================================================

                                                                        if [ -f /etc/crontab ]; then
                                                                                    run_cmd "Arquivo /etc/crontab" "cat /etc/crontab"
                                                                        fi

                                                                        run_cmd "Diretórios cron" "ls -ld /etc/cron* 2>/dev/null"
                                                                        run_cmd "Conteúdo /etc/cron.d" "ls -l /etc/cron.d 2>/dev/null"
                                                                        run_cmd "Crontab do root" "crontab -l 2>/dev/null"


                                                                        # ==============================================================================
                                                                        # 15. LOGS DO SISTEMA - SOMENTE EVIDÊNCIA REDUZIDA VIA JOURNALCTL
                                                                        # ==============================================================================

                                                                        if cmd_exists journalctl; then
                                                                                    run_cmd "Journal reduzido do boot atual - warnings, erros e alertas" "journalctl -b -p warning..alert --no-pager -n 200"
                                                                        fi

                                                                        echo
                                                                        echo "Observação: arquivos de log do rsyslog não foram copiados."
                                                                        echo "Não coletados: /var/log/messages, /var/log/secure, /var/log/cron, /var/log/boot.log"
                                                                        echo "Observação: dmesg também não foi coletado."
                                                                        echo

                                                                        echo
                                                                        echo "============================================================================="
                                                                        echo " FIM DA COLETA"
                                                                        echo "============================================================================="
                                                                        echo "Data/Hora final: $(date)"
                                                                        echo

                                                                } > "$OUT_FILE" 2>&1


                                                        # ==============================================================================
                                                        # CÓPIA DE ARQUIVOS IMPORTANTES - SEM LOGS DO RSYSLOG
                                                        # ==============================================================================

                                                        mkdir -p "${BASE_DIR}/files"
                                                        mkdir -p "${BASE_DIR}/network_config"

                                                        copy_if_exists /etc/fstab "${BASE_DIR}/files/"
                                                        copy_if_exists /etc/hosts "${BASE_DIR}/files/"
                                                        copy_if_exists /etc/resolv.conf "${BASE_DIR}/files/"
                                                        copy_if_exists /etc/redhat-release "${BASE_DIR}/files/"
                                                        copy_if_exists /etc/os-release "${BASE_DIR}/files/"

                                                        copy_if_exists /etc/sysconfig/network "${BASE_DIR}/network_config/"
                                                        copy_if_exists /etc/sysconfig/network-scripts "${BASE_DIR}/network_config/"
                                                        copy_if_exists /etc/NetworkManager "${BASE_DIR}/network_config/"
                                                        copy_if_exists /etc/udev/rules.d/70-persistent-net.rules "${BASE_DIR}/network_config/"

                                                        # Intencionalmente NÃO coletar os arquivos abaixo para reduzir tamanho:
                                                        # copy_if_exists /var/log/messages "${BASE_DIR}/logs/"
                                                        # copy_if_exists /var/log/secure "${BASE_DIR}/logs/"
                                                        # copy_if_exists /var/log/cron "${BASE_DIR}/logs/"
                                                        # copy_if_exists /var/log/boot.log "${BASE_DIR}/logs/"

                                                        tar -czf "/tmp/${HOST}_healthcheck_${DATA}.tar.gz" -C /tmp "$(basename "$BASE_DIR")"

                                                        echo
                                                        echo "Coleta concluída."
                                                        echo "Diretório....: $BASE_DIR"
                                                        echo "Arquivo tar..: /tmp/${HOST}_healthcheck_${DATA}.tar.gz"
                                                        echo
                                                        echo "Observação: coleta gerada sem dmesg e sem cópia dos logs /var/log/messages, secure, cron e boot.log."
                                                        echo
