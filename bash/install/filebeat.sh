#!/bin/bash

# wget -O- --timeout=10 --no-cache 'https://raw.githubusercontent.com/MoonLord-LM/MyShell/master/bash/install/filebeat.sh' | bash

# export ELK_PASSWORD='<password>'
# apt remove -y filebeat && apt purge -y filebeat

# Filebeat
# https://github.com/elastic/beats





# ———————————————————————— Config ————————————————————————
filebeat_apt_repo_url='https://artifacts.elastic.co/packages/9.x/apt'
filebeat_gpg_key_url='https://artifacts.elastic.co/GPG-KEY-elasticsearch'
filebeat_gpg_key_file='/usr/share/keyrings/elastic-keyring.gpg'
filebeat_apt_source_file='/etc/apt/sources.list.d/elastic-9.x.list'
filebeat_version='9.6.0'

filebeat_conf_file='/etc/filebeat/filebeat.yml'
filebeat_nginx_access_log='/var/log/nginx/access.json.log'
filebeat_elasticsearch_host='https://127.0.0.1:19200'
filebeat_elasticsearch_user='elastic'
filebeat_elasticsearch_password="${ELK_PASSWORD:-$(head -c 32 '/dev/urandom' | base64 -w 0)}"
filebeat_index='moonlord_cc_nginx_access_log'

function filebeat_config_yml(){
    cat <<EOF
# Filebeat Nginx Access Log Config

filebeat.inputs:
  - type: filestream
    id: nginx-access-json
    enabled: true
    prospector.scanner.check_interval: 30s
    paths:
      - ${filebeat_nginx_access_log}
    parsers:
      - ndjson:
          target: ""
          overwrite_keys: true
          add_error_key: true
          document_id: "id"
    processors:
      - timestamp:
          field: time
          layouts:
            - '2006-01-02T15:04:05-07:00'
          test:
            - '1970-01-01T08:00:00+08:00'
          ignore_failure: true
      - drop_fields:
          fields:
            - agent
            - ecs
            - host
            - input
            - log
          ignore_missing: true

output.elasticsearch:
  hosts: ["${filebeat_elasticsearch_host}"]
  username: "${filebeat_elasticsearch_user}"
  password: "${filebeat_elasticsearch_password}"
  ssl.verification_mode: none
  index: "${filebeat_index}"

setup.ilm.enabled: false
setup.template.name: "${filebeat_index}"
setup.template.pattern: "${filebeat_index}"

logging.level: info
EOF
}





# ———————————————————————— Init ————————————————————————
tmp_file="/tmp/MyShell_My.sh_${RANDOM}_${RANDOM}_${RANDOM}_${RANDOM}.sh"
wget -O "$tmp_file" --timeout=10 --no-cache 'https://raw.githubusercontent.com/MoonLord-LM/MyShell/master/bash/My.sh'
if [ $? -ne 0 ]; then
    echo -ne '\e[1;31m' && echo 'My.sh: download failed, quit now' && echo -ne '\e[0m'
    rm -f "$tmp_file"
    exit 1
fi
source "$tmp_file"
if [ $? -ne 0 ]; then
    echo -ne '\e[1;31m' && echo 'My.sh: load failed, quit now' && echo -ne '\e[0m'
    rm -f "$tmp_file"
    exit 1
fi
rm -f "$tmp_file"
prepare_common_command





# ———————————————————————— Install ————————————————————————
check_command_exist '/usr/share/filebeat/bin/filebeat'
if [ $? -eq 0 ]; then
    log_info 'filebeat already installed, quit now'
    exit 0
fi

log_warn 'if $ELK_PASSWORD is not set, a random password will be generated:'
log_warn "export ELK_PASSWORD='<password>'"

export DEBIAN_FRONTEND=noninteractive

tmp_file="/tmp/filebeat-gpg-key_${RANDOM}_${RANDOM}_${RANDOM}_${RANDOM}.asc"
wget -O "$tmp_file" --timeout=120 --no-cache "$filebeat_gpg_key_url"
{
    if_error_then_exit 'filebeat gpg key download failed, quit now'
}

gpg --dearmor --yes -o "$filebeat_gpg_key_file" "$tmp_file"
{
    if_error_then_exit 'filebeat gpg key dearmor failed, quit now'
}
rm -f "$tmp_file"

update_file "$filebeat_apt_source_file" "deb [signed-by=$filebeat_gpg_key_file] $filebeat_apt_repo_url stable main"
{
    if_error_then_exit 'filebeat apt source setup failed, quit now'
}

apt update -y
{
    if_error_then_exit 'apt update failed, quit now'
}

apt install -y "filebeat=${filebeat_version}"
{
    if_error_then_exit 'filebeat install failed, quit now'
}

update_file "$filebeat_conf_file" "$(filebeat_config_yml)" 'root:root' '600'
{
    if_error_then_exit 'filebeat config file write failed, quit now'
}

log_important "filebeat config file: ${filebeat_conf_file}"
log_important "filebeat current index: ${filebeat_index}"





# ———————————————————————— Start ————————————————————————
systemctl restart 'filebeat'
systemctl enable 'filebeat'
systemctl status --no-pager 'filebeat'
