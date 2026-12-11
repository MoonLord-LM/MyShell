#!/bin/bash

# wget -O- --timeout=10 --no-cache 'https://raw.githubusercontent.com/MoonLord-LM/MyShell/master/bash/install/php.sh' | bash

# apt remove -y php8.4-*

# PHP
# https://github.com/php/php-src





# ———————————————————————— Config ————————————————————————
php_apt_repo_url='https://packages.sury.org/php/'
php_gpg_key_file='/usr/share/keyrings/deb.sury.org-php.gpg'
php_apt_source_file='/etc/apt/sources.list.d/php.list'

php_version='8.4'
php_fpm_service="php${php_version}-fpm"
php_fpm_listen="/run/php/php${php_version}-fpm.sock"
php_fpm_pool_conf_file="/etc/php/${php_version}/fpm/pool.d/www.conf"
php_fpm_ini_conf_file="/etc/php/${php_version}/fpm/conf.d/99-MyShell-custom.ini"
php_components="cli fpm"
php_extensions='opcache mysql pgsql sqlite3 curl mbstring gd bcmath zip redis memcached yaml xml xsl soap intl imagick gmp bz2'

run_uid_gid='www-data:www-data'

function php_fpm_pool_conf(){
    local pool_user="${run_uid_gid%%:*}"
    local pool_group="${run_uid_gid##*:}"
    cat <<EOF
[www]
user = $pool_user
group = $pool_group

listen = $php_fpm_listen
listen.owner = $pool_user
listen.group = $pool_group

pm = dynamic
pm.max_children = 64
pm.start_servers = 8
pm.min_spare_servers = 4
pm.max_spare_servers = 16
pm.max_requests = 0
request_terminate_timeout = 0
EOF
}

function php_fpm_ini_conf(){
    cat <<EOF
post_max_size = 100M
upload_max_filesize = 100M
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
check_command_exist "php${php_version}"
if [ $? -eq 0 ]; then
    log_info 'php already installed, quit now'
    exit 0
fi

wget -O "$php_gpg_key_file" --timeout=120 --no-cache "$php_apt_repo_url/apt.gpg"
{
    if_error_then_exit 'add sury gpg key failed, quit now'
}
codename=$(get_system_version_codename)
{
    if_error_then_exit 'php get system version codename failed, quit now'
}

update_file "$php_apt_source_file" "deb [signed-by=$php_gpg_key_file] $php_apt_repo_url $codename main"
{
    if_error_then_exit 'php apt source setup failed, quit now'
}

for component_suffix in $php_components; do
    component="php${php_version}-${component_suffix}"
    install_software "$component"
    {
        if_error_then_exit "php component install failed: $component, quit now"
    }
done

for php_extension in $php_extensions; do
    component="php${php_version}-${php_extension}"
    install_software "$component"
    {
        if_error_then_exit "php extension install failed: $component, quit now"
    }
done

"php${php_version}" -v | grep --color=never "PHP ${php_version}"
{
    if_error_then_exit 'php install failed, quit now'
}

systemctl cat --no-pager "$php_fpm_service"
{
    if_error_then_exit 'php-fpm install failed, quit now'
}

update_file "$php_fpm_pool_conf_file" "$(php_fpm_pool_conf)"
{
    if_error_then_exit 'php-fpm pool config write failed, quit now'
}

update_file "$php_fpm_ini_conf_file" "$(php_fpm_ini_conf)"
{
    if_error_then_exit 'php upload config write failed, quit now'
}

tmp_file="/tmp/composer-setup_${RANDOM}_${RANDOM}_${RANDOM}_${RANDOM}.php"
wget -O "$tmp_file" --timeout=120 --no-cache 'https://getcomposer.org/installer'
{
    if_error_then_exit 'composer download failed, quit now'
}
"php${php_version}" "$tmp_file" --install-dir='/usr/local/bin' --filename='composer'
{
    if_error_then_exit 'composer install failed, quit now'
}
rm -f "$tmp_file"

log_important "php version: $(php${php_version} -r 'echo PHP_VERSION;')"
log_important "php extensions: $(php${php_version} -m | wc -l)"
log_important "php fpm service: ${php_fpm_service}"
log_important "php fastcgi_pass: unix:${php_fpm_listen};"





# ———————————————————————— Start ————————————————————————
systemctl restart "$php_fpm_service"
systemctl enable "$php_fpm_service"
systemctl status --no-pager "$php_fpm_service"

show_tcp_listening
