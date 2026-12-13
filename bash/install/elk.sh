#!/bin/bash

# wget -O- --timeout=10 --no-cache 'https://raw.githubusercontent.com/MoonLord-LM/MyShell/master/bash/install/elk.sh' | bash

# export ELK_PASSWORD='<password>'
# apt remove -y elasticsearch logstash kibana

# ELK (Elasticsearch + Logstash + Kibana)
# https://github.com/elastic/elasticsearch
# https://github.com/elastic/logstash
# https://github.com/elastic/kibana





# ———————————————————————— Config ————————————————————————
elastic_apt_repo_url='https://artifacts.elastic.co/packages/9.x/apt'
elastic_gpg_key_url='https://artifacts.elastic.co/GPG-KEY-elasticsearch'
elastic_gpg_key_file='/usr/share/keyrings/elastic-keyring.gpg'
elastic_apt_source_file='/etc/apt/sources.list.d/elastic-9.x.list'

elk_version='9.6.0'
logstash_apt_version="1:${elk_version}-1"

elasticsearch_conf_file='/etc/elasticsearch/elasticsearch.yml'
elasticsearch_default_file='/etc/default/elasticsearch'
elasticsearch_jvm_options_file='/etc/elasticsearch/jvm.options.d/elk.options'
logstash_conf_file='/etc/logstash/logstash.yml'
logstash_jvm_options_file='/etc/logstash/jvm.options'
kibana_conf_file='/etc/kibana/kibana.yml'
kibana_default_file='/etc/default/kibana'

elk_password="${ELK_PASSWORD:-$(head -c 32 '/dev/urandom' | base64 -w 0)}"

run_uid_gid='elasticsearch:elasticsearch'

function elasticsearch_config_yml(){
    cat <<EOF
cluster.name: moonlord-elk-test
node.name: elk-node-1
network.host: 127.0.0.1
http.port: 9200
transport.port: 9300
discovery.type: single-node
path.data: /var/lib/elasticsearch
path.logs: /var/log/elasticsearch
xpack.security.enabled: true
xpack.security.enrollment.enabled: false
xpack.security.http.ssl.enabled: false
xpack.security.transport.ssl.enabled: false
xpack.ml.enabled: false
xpack.monitoring.collection.enabled: false
ingest.geoip.downloader.enabled: false
EOF
}

function elasticsearch_config_default(){
    cat <<EOF
ES_PATH_CONF=/etc/elasticsearch
ELASTIC_PASSWORD=$elk_password
EOF
}

function elasticsearch_config_jvm(){
    cat <<EOF
-Xms512m
-Xmx512m
EOF
}

function logstash_config_yml(){
    cat <<EOF
path.data: /var/lib/logstash
path.logs: /var/log/logstash
pipeline.workers: 1
pipeline.batch.size: 500
pipeline.batch.delay: 50
config.reload.automatic: false
EOF
}

function kibana_config_yml(){
    cat <<EOF
server.name: moonlord-elk-test
server.host: "0.0.0.0"
server.port: 5601
elasticsearch.hosts: ["http://127.0.0.1:9200"]
elasticsearch.username: "kibana_system"
elasticsearch.password: "$elk_password"
i18n.locale: "zh-CN"
telemetry.enabled: false
path.data: /var/lib/kibana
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
dpkg-query -W -f='${Status}' 'elasticsearch' 2>'/dev/null' | grep -q 'install ok installed'
elasticsearch_installed=$?
dpkg-query -W -f='${Status}' 'logstash' 2>'/dev/null' | grep -q 'install ok installed'
logstash_installed=$?
dpkg-query -W -f='${Status}' 'kibana' 2>'/dev/null' | grep -q 'install ok installed'
kibana_installed=$?

[[ "$elasticsearch_installed" -eq 0 && "$logstash_installed" -eq 0 && "$kibana_installed" -eq 0 ]]
if [ $? -eq 0 ]; then
    log_info 'elasticsearch, logstash and kibana already installed, quit now'
    exit 0
fi

log_warn 'if $ELK_PASSWORD is not set, a random password will be generated:'
log_warn "export ELK_PASSWORD='<password>'"

export DEBIAN_FRONTEND=noninteractive

tmp_file="/tmp/elastic-gpg-key_${RANDOM}_${RANDOM}_${RANDOM}_${RANDOM}.asc"
wget -O "$tmp_file" --timeout=120 --no-cache "$elastic_gpg_key_url"
{
    if_error_then_exit 'elastic gpg key download failed, quit now'
}

gpg --dearmor --yes -o "$elastic_gpg_key_file" "$tmp_file"
{
    if_error_then_exit 'elastic gpg key dearmor failed, quit now'
}
rm -f "$tmp_file"

update_file "$elastic_apt_source_file" "deb [signed-by=$elastic_gpg_key_file] $elastic_apt_repo_url stable main"
{
    if_error_then_exit 'elastic apt source setup failed, quit now'
}

apt update -y
{
    if_error_then_exit 'apt update failed, quit now'
}

apt install -y "elasticsearch=${elk_version}" "kibana=${elk_version}" "logstash=${logstash_apt_version}"
{
    if_error_then_exit 'elasticsearch / logstash / kibana install failed, quit now'
}

update_file "$elasticsearch_conf_file" "$(elasticsearch_config_yml)"
{
    if_error_then_exit 'elasticsearch config file write failed, quit now'
}

update_file "$elasticsearch_default_file" "$(elasticsearch_config_default)"
{
    if_error_then_exit 'elasticsearch default config write failed, quit now'
}

update_file "$elasticsearch_jvm_options_file" "$(elasticsearch_config_jvm)"
{
    if_error_then_exit 'elasticsearch jvm options write failed, quit now'
}

update_file "$logstash_conf_file" "$(logstash_config_yml)"
{
    if_error_then_exit 'logstash config file write failed, quit now'
}

logstash_jvm_options=$(sed -e 's/^-Xms.*/-Xms256m/' -e 's/^-Xmx.*/-Xmx256m/' "$logstash_jvm_options_file")
update_file "$logstash_jvm_options_file" "$logstash_jvm_options"
{
    if_error_then_exit 'logstash jvm options write failed, quit now'
}

update_file "$kibana_conf_file" "$(kibana_config_yml)"
{
    if_error_then_exit 'kibana config file write failed, quit now'
}

update_file "$kibana_default_file" 'NODE_OPTIONS="--max-old-space-size=384"'
{
    if_error_then_exit 'kibana default config write failed, quit now'
}

chown -R "$run_uid_gid" '/var/lib/elasticsearch' '/var/log/elasticsearch'
{
    if_error_then_exit 'elasticsearch directory chown failed, quit now'
}

systemctl daemon-reload
systemctl enable 'elasticsearch.service'
systemctl restart 'elasticsearch.service'
{
    if_error_then_exit 'elasticsearch service start failed, quit now'
}

for i in $(seq 1 150); do
    curl -fsS -u "elastic:$elk_password" 'http://127.0.0.1:9200' >'/dev/null' 2>&1
    if [ $? -eq 0 ]; then
        break
    fi
    sleep 1
done

curl -fsS -u "elastic:$elk_password" 'http://127.0.0.1:9200' >'/dev/null' 2>&1
{
    if_error_then_exit 'elasticsearch is not ready, quit now'
}

printf '%s\n%s\n' "$elk_password" "$elk_password" \
    | /usr/share/elasticsearch/bin/elasticsearch-reset-password -u kibana_system -i -b
{
    if_error_then_exit 'kibana_system password reset failed, quit now'
}

systemctl enable 'logstash.service'
systemctl restart 'logstash.service'
{
    if_error_then_exit 'logstash service start failed, quit now'
}

systemctl enable 'kibana.service'
systemctl restart 'kibana.service'
{
    if_error_then_exit 'kibana service start failed, quit now'
}

elk_server_ip=$(get_system_ip)
log_important "elk server ip: ${elk_server_ip}"
log_important "elasticsearch port: 9200"
log_important "kibana port: 5601"
log_important "elastic password: ${elk_password}"
log_important "kibana_system password: ${elk_password}"





# ———————————————————————— Start ————————————————————————
systemctl status --no-pager 'elasticsearch.service'
systemctl status --no-pager 'logstash.service'
systemctl status --no-pager 'kibana.service'

show_tcp_listening
