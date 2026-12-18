#!/bin/bash

# wget -O- --timeout=10 --no-cache 'https://raw.githubusercontent.com/MoonLord-LM/MyShell/master/bash/install/elk.sh' | bash

# export ELK_PASSWORD='<password>'
# apt remove -y elasticsearch logstash kibana

# ELK (Elasticsearch + Logstash + Kibana)
# https://github.com/elastic/elasticsearch
# https://github.com/elastic/logstash
# https://github.com/elastic/kibana





# ———————————————————————— Config ————————————————————————
elk_apt_repo_url='https://artifacts.elastic.co/packages/9.x/apt'
elk_gpg_key_url='https://artifacts.elastic.co/GPG-KEY-elasticsearch'
elk_gpg_key_file='/usr/share/keyrings/elastic-keyring.gpg'
elk_apt_source_file='/etc/apt/sources.list.d/elastic-9.x.list'

elk_version='9.6.0'
logstash_apt_version="1:${elk_version}-1"

elasticsearch_conf_file='/etc/elasticsearch/elasticsearch.yml'
elasticsearch_default_file='/etc/default/elasticsearch'
elasticsearch_http_port=19200
elasticsearch_transport_port=19300
elasticsearch_ssl_key='/etc/elasticsearch/certs/elasticsearch.key'
elasticsearch_ssl_cert='/etc/elasticsearch/certs/elasticsearch.crt'

elasticsearch_jvm_options_file='/etc/elasticsearch/jvm.options.d/99-MyShell-custom.options'
elasticsearch_jvm_xms='128m'
elasticsearch_jvm_xmx='256m'
elasticsearch_jvm_max_direct_memory_size='64m'

logstash_conf_file='/etc/logstash/logstash.yml'
logstash_pipeline_batch_size='10'
logstash_queue_max_bytes='16m'
logstash_api_host='0.0.0.0'
logstash_api_port=19600
logstash_api_username='logstash'
logstash_ssl_keystore='/etc/logstash/certs/logstash.p12'
logstash_keytool='/usr/share/logstash/jdk/bin/keytool'

logstash_jvm_options_file='/etc/logstash/jvm.options'
logstash_jvm_xms='128m'
logstash_jvm_xmx='256m'
logstash_jvm_max_direct_memory_size='64m'
logstash_jdbc_driver_url='https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/26.10.0/mysql-connector-j-26.10.0.jar'
logstash_jdbc_driver_file='/opt/elk/jdbc/mysql-connector-j-26.10.0.jar'

kibana_conf_file='/etc/kibana/kibana.yml'
kibana_server_port=15601
kibana_ssl_key='/etc/kibana/certs/kibana.key'
kibana_ssl_cert='/etc/kibana/certs/kibana.crt'

kibana_node_options_file='/etc/kibana/node.options'
kibana_node_max_old_space_size=2048

elasticsearch_run_uid_gid='elasticsearch:elasticsearch'
logstash_run_uid_gid='logstash:logstash'
kibana_run_uid_gid='kibana:kibana'

elk_password="${ELK_PASSWORD:-$(head -c 32 '/dev/urandom' | base64 -w 0)}"

function elasticsearch_config_jvm(){
    cat <<EOF
-Xms${elasticsearch_jvm_xms}
-Xmx${elasticsearch_jvm_xmx}
-XX:-AlwaysPreTouch
-XX:MaxDirectMemorySize=${elasticsearch_jvm_max_direct_memory_size}
-XX:-UseG1GC
-XX:+UseSerialGC
EOF
}

function elasticsearch_config_yml(){
    cat <<EOF
path.data: /var/lib/elasticsearch
path.logs: /var/log/elasticsearch
cluster.name: $(hostname)
network.host: 0.0.0.0
http.port: $elasticsearch_http_port
transport.port: $elasticsearch_transport_port
discovery.type: single-node
xpack.security.enrollment.enabled: false
xpack.security.http.ssl.enabled: true
xpack.security.http.ssl.key: ${elasticsearch_ssl_key}
xpack.security.http.ssl.certificate: ${elasticsearch_ssl_cert}
xpack.security.transport.ssl.enabled: true
xpack.security.transport.ssl.key: ${elasticsearch_ssl_key}
xpack.security.transport.ssl.certificate: ${elasticsearch_ssl_cert}
xpack.security.transport.ssl.verification_mode: none
xpack.ml.enabled: false
xpack.watcher.enabled: false
ingest.geoip.downloader.enabled: false
EOF
}

function elasticsearch_config_default(){
    cat <<EOF
ES_PATH_CONF=/etc/elasticsearch
ELASTIC_PASSWORD=$elk_password
EOF
}

function logstash_config_yml(){
    cat <<EOF
path.data: /var/lib/logstash
path.logs: /var/log/logstash
pipeline.workers: 1
pipeline.batch.size: $logstash_pipeline_batch_size
queue.type: persisted
queue.max_bytes: $logstash_queue_max_bytes
queue.page_capacity: $logstash_queue_max_bytes
api.http.host: "$logstash_api_host"
api.http.port: $logstash_api_port
api.auth.type: basic
api.auth.basic.username: "$logstash_api_username"
api.auth.basic.password: "$elk_password"
api.ssl.enabled: true
api.ssl.keystore.path: "$logstash_ssl_keystore"
api.ssl.keystore.password: "$elk_password"
EOF
}

function logstash_config_jvm(){
    local content=$(sed -E \
        -e "s/^[[:space:]]*-Xms.*\$/-Xms${logstash_jvm_xms}/" \
        -e "s/^[[:space:]]*-Xmx.*\$/-Xmx${logstash_jvm_xmx}/" \
        -e "s/^[[:space:]]*-XX:MaxDirectMemorySize=.*\$/-XX:MaxDirectMemorySize=${logstash_jvm_max_direct_memory_size}/" \
        -e "/^[[:space:]]*-XX:[+-]AlwaysPreTouch\$/d" \
        -e "/^[[:space:]]*-XX:[+-]Use[A-Za-z0-9]*GC\$/d" \
        "$logstash_jvm_options_file")
    if ! printf '%s\n' "$content" | grep -q "^-Xms${logstash_jvm_xms}\$"; then
        content=$(printf '%s\n-Xms%s' "$content" "${logstash_jvm_xms}")
    fi
    if ! printf '%s\n' "$content" | grep -q "^-Xmx${logstash_jvm_xmx}\$"; then
        content=$(printf '%s\n-Xmx%s' "$content" "${logstash_jvm_xmx}")
    fi
    if ! printf '%s\n' "$content" | grep -q "^-XX:MaxDirectMemorySize=${logstash_jvm_max_direct_memory_size}\$"; then
        content=$(printf '%s\n-XX:MaxDirectMemorySize=%s' "$content" "${logstash_jvm_max_direct_memory_size}")
    fi
    content=$(printf '%s\n-XX:-AlwaysPreTouch' "$content")
    content=$(printf '%s\n-XX:+UseSerialGC' "$content")
    echo "$content"
}

function kibana_config_yml(){
    cat <<EOF
path.data: /var/lib/kibana
server.host: "0.0.0.0"
server.port: $kibana_server_port
server.ssl.enabled: true
server.ssl.key: ${kibana_ssl_key}
server.ssl.certificate: ${kibana_ssl_cert}
elasticsearch.hosts: ["https://127.0.0.1:${elasticsearch_http_port}"]
elasticsearch.ssl.verificationMode: none
elasticsearch.username: "kibana_system"
elasticsearch.password: "$elk_password"
telemetry.enabled: false
EOF
}

function kibana_config_node_options(){
    local content=$(sed -E \
        -e "s/^[[:space:]]*#[[:space:]]*--max-old-space-size=.*\$/--max-old-space-size=${kibana_node_max_old_space_size}/" \
        -e "s/^[[:space:]]*--max-old-space-size=.*\$/--max-old-space-size=${kibana_node_max_old_space_size}/" \
        "$kibana_node_options_file")
    if ! printf '%s\n' "$content" | grep -q "^--max-old-space-size=${kibana_node_max_old_space_size}\$"; then
        content=$(printf '%s\n--max-old-space-size=%s' "$content" "${kibana_node_max_old_space_size}")
    fi
    echo "$content"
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
check_command_exist '/usr/share/elasticsearch/bin/elasticsearch'
if [ $? -eq 0 ]; then
    log_info 'elasticsearch already installed, quit now'
    exit 0
fi

check_command_exist '/usr/share/logstash/bin/logstash'
if [ $? -eq 0 ]; then
    log_info 'logstash already installed, quit now'
    exit 0
fi

check_command_exist '/usr/share/kibana/bin/kibana'
if [ $? -eq 0 ]; then
    log_info 'kibana already installed, quit now'
    exit 0
fi

log_warn 'if $ELK_PASSWORD is not set, a random password will be generated:'
log_warn "export ELK_PASSWORD='<password>'"

export DEBIAN_FRONTEND=noninteractive

tmp_file="/tmp/elk-gpg-key_${RANDOM}_${RANDOM}_${RANDOM}_${RANDOM}.asc"
wget -O "$tmp_file" --timeout=120 --no-cache "$elk_gpg_key_url"
{
    if_error_then_exit 'elk gpg key download failed, quit now'
}

gpg --dearmor --yes -o "$elk_gpg_key_file" "$tmp_file"
{
    if_error_then_exit 'elk gpg key dearmor failed, quit now'
}
rm -f "$tmp_file"

update_file "$elk_apt_source_file" "deb [signed-by=$elk_gpg_key_file] $elk_apt_repo_url stable main"
{
    if_error_then_exit 'elk apt source setup failed, quit now'
}

apt update -y
{
    if_error_then_exit 'apt update failed, quit now'
}

apt install -y "elasticsearch=${elk_version}" "kibana=${elk_version}" "logstash=${logstash_apt_version}"
{
    if_error_then_exit 'elasticsearch / logstash / kibana install failed, quit now'
}

prepare_dir '/opt/elk/jdbc' 'root:root'
wget -O "$logstash_jdbc_driver_file" --timeout=120 --no-cache "$logstash_jdbc_driver_url"
{
    if_error_then_exit 'logstash jdbc driver download failed, quit now'
}

generate_ssl_cert 'Elasticsearch' "$elasticsearch_ssl_key" "$elasticsearch_ssl_cert" "$elasticsearch_run_uid_gid"
{
    if_error_then_exit 'elasticsearch ssl cert generate failed, quit now'
}

update_file "$elasticsearch_conf_file" "$(elasticsearch_config_yml)" "$elasticsearch_run_uid_gid" '640'
{
    if_error_then_exit 'elasticsearch config file write failed, quit now'
}

update_file "$elasticsearch_default_file" "$(elasticsearch_config_default)" "$elasticsearch_run_uid_gid" '600'
{
    if_error_then_exit 'elasticsearch default config write failed, quit now'
}

update_file "$elasticsearch_jvm_options_file" "$(elasticsearch_config_jvm)" "$elasticsearch_run_uid_gid" '600'
{
    if_error_then_exit 'elasticsearch jvm options write failed, quit now'
}

mkdir -p "$(dirname "$logstash_ssl_keystore")"
rm -f "$logstash_ssl_keystore"
"$logstash_keytool" -genkeypair \
    -alias 'logstash' \
    -keyalg 'RSA' -keysize 4096 \
    -validity 365000 \
    -dname "CN=Logstash" \
    -keystore "$logstash_ssl_keystore" \
    -storetype 'PKCS12' \
    -storepass "$elk_password" \
    -keypass "$elk_password" \
    -noprompt
{
    if_error_then_exit 'logstash ssl keystore generate failed, quit now'
}
chown "$logstash_run_uid_gid" "$logstash_ssl_keystore"
{
    if_error_then_exit 'logstash ssl keystore chown failed, quit now'
}
chmod 600 "$logstash_ssl_keystore"
{
    if_error_then_exit 'logstash ssl keystore chmod failed, quit now'
}

update_file "$logstash_conf_file" "$(logstash_config_yml)" "$logstash_run_uid_gid" '600'
{
    if_error_then_exit 'logstash config file write failed, quit now'
}

update_file "$logstash_jvm_options_file" "$(logstash_config_jvm)"
{
    if_error_then_exit 'logstash jvm options write failed, quit now'
}

generate_ssl_cert 'Kibana' "$kibana_ssl_key" "$kibana_ssl_cert" "$kibana_run_uid_gid"
{
    if_error_then_exit 'kibana ssl cert generate failed, quit now'
}

update_file "$kibana_conf_file" "$(kibana_config_yml)" "$kibana_run_uid_gid" '600'
{
    if_error_then_exit 'kibana config file write failed, quit now'
}

update_file "$kibana_node_options_file" "$(kibana_config_node_options)"
{
    if_error_then_exit 'kibana node options write failed, quit now'
}

systemctl restart 'elasticsearch'
{
    if_error_then_exit 'elasticsearch service start failed, quit now'
}

for i in $(seq 1 180); do
    sleep 3
    curl --insecure --silent --show-error "https://127.0.0.1:${elasticsearch_http_port}" >'/dev/null' 2>&1 && break
done
{
    if_error_then_exit 'elasticsearch is not ready, quit now'
}

printf '%s\n%s\n' "$elk_password" "$elk_password" \
    | /usr/share/elasticsearch/bin/elasticsearch-reset-password -u elastic -i -b -f \
        --url "https://127.0.0.1:${elasticsearch_http_port}" \
        -E 'xpack.security.http.ssl.verification_mode=none'
{
    if_error_then_exit 'elastic password reset failed, quit now'
}

printf '%s\n%s\n' "$elk_password" "$elk_password" \
    | /usr/share/elasticsearch/bin/elasticsearch-reset-password -u kibana_system -i -b -f \
        --url "https://127.0.0.1:${elasticsearch_http_port}" \
        -E 'xpack.security.http.ssl.verification_mode=none'
{
    if_error_then_exit 'kibana_system password reset failed, quit now'
}

curl --fail --insecure --silent --show-error --user "elastic:$elk_password" "https://127.0.0.1:${elasticsearch_http_port}"
{
    if_error_then_exit 'elasticsearch check failed, quit now'
}

elk_server_ip=$(get_system_ip)
log_important "elk server ip: ${elk_server_ip}"
log_important "elasticsearch http port: ${elasticsearch_http_port}"
log_important "elasticsearch transport port: ${elasticsearch_transport_port}"
log_important "kibana port: ${kibana_server_port}"
log_important "kibana dashboard url: https://${elk_server_ip}:${kibana_server_port}"
log_important "elastic password: ${elk_password}"
log_important "kibana_system password: ${elk_password}"
log_important "logstash pipeline configs (*.conf) should be placed in /etc/logstash/conf.d/"





# ———————————————————————— Start ————————————————————————
systemctl restart 'elasticsearch'
systemctl enable 'elasticsearch'
systemctl status --no-pager 'elasticsearch'

systemctl restart 'logstash'
systemctl enable 'logstash'
systemctl status --no-pager 'logstash'

systemctl restart 'kibana'
systemctl enable 'kibana'
systemctl status --no-pager 'kibana'

show_tcp_listening
