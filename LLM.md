# 默认指令

首先，在任何对话或操作步骤之前，必须读取以下文件：  
1. 如果 README.md 文件存在，则尝试读取，理解整个工程结构  
2. 如果 LLM.md 文件存在，则尝试读取，理解操作要求、已知问题、编码规范等  
2. 如果 LOCAL.md 文件存在（可能被 .gitignore 忽略），则尝试读取，补充本地未公开信息，包含本地可用工具、开发测试环境等  

然后，如果用户没有给出明确指令，或者只是简单的 “执行 LLM” 等模糊指令时，按以下步骤行动：  
1. 审核全部的代码和文档，尝试给出对已有内容的修改建议，不直接修改任何文件  
2. 发散性思考，例如新增功能特性、优化整体架构、保持风格一致、删除多余内容、补充编码规范，完善文档信息等  
3. 逐条审核修改建议，综合考虑修改的正确性、复杂度、改动价值，汇总提供给用户  

需要注意，后续的所有操作，都必须严格按照以下规范执行，除非得到用户的额外确认和明确同意：  
1. 只允许在当前工程所在文件夹和系统临时文件夹内新增、修改、删除文件，禁止直接访问其它文件夹的文件  
2. 禁止执行关机、重启操作，禁止关停重要的应用程序或系统服务  
3. 禁止修改当前当前工程的代码记录。例如禁止执行 Git Commit、Revert 等命令  



# Issue

这里记录一些已知问题  
在使用 LLM 分析代码时，请参考已有结论，避免重复报告问题  

## 关于环境信息

操作系统，只需要支持 Debian 和 Ubuntu 系统的较新版本  
执行用户，只需要用户有权限执行命令即可，不需要一定是 root 用户  
代码中不需要做 root 用户检测，无权限执行时报错即可  

## My.sh - update_system 已知问题

目前只支持 Debian bookworm → trixie 和 Ubuntu noble → resolute 的升级  
后续需要不断更新维护这个函数的代码  

## My.sh - generate_ssl_cert 已知问题

证书算法 RSA-4096，有效期 1000 年，不设置 subjectAltName 参数  
安全性有限，仅适用于临时证书，或者前置有额外的 CloudFlare 等 CDN 保护的场景  

## My.sh - prepare_common_command 已知问题

prepare_common_command 会安装大量软件，有些可能不是服务器需要的  
为了代码的简洁性，和操作的简单化，暂不修改  

## My.sh - install_software 已知问题

重复调用 install_software 会重复执行 apt update -y，是没必要的操作  
为了代码的简洁性，和操作的简单化，暂不修改  

## nginx.sh 已知问题

配置里使用的 `http2 on;` 需要 nginx 版本在 1.25.1 以上  
为了代码的简洁性，和操作的简单化，暂不修改  

## cockpit.sh 已知问题

使用 echo > /etc/cockpit/disallowed-users 允许所有用户登录访问  
为了代码的简洁性，和操作的简单化，暂不修改  

## mysql.sh 已知问题

允许任意 IP 远程连接，允许 admin 账号远程登录  
为了代码的简洁性，和操作的简单化，暂不修改  

## prometheus.yml 已知问题

如果没有设定 MySQL 和 Redis 的密码，默认不启动相关的 exporter，界面显示为 Down 状态  
为了代码的简洁性，和操作的简单化，暂不修改  

## shadowsocks.sh 已知问题

依赖未认证的 GitHub API，可能会被限流  
为了代码的简洁性，和操作的简单化，暂不修改  

## nginx.sh 和 php.sh 已知问题

目前需要在 php.sh 安装之后，再 安装/卸载重新安装 nginx.sh，才会自动识别开启 php 相关配置  
将默认的 index.php 设置为 phpinfo 页面，可能会泄露服务器内部信息  
为了代码的简洁性，和操作的简单化，暂不修改  

## nginx.sh 和 frp.sh 已知问题

Nginx 设置为将 openlist 相关的域名转发到 frp 的 https 端口 17443 处理  
方便用户本地启动 openlist，连接 frp，并通过 nginx 绑定域名，支持域名访问  
为了代码的简洁性，和操作的简单化，暂不修改  

## docker 已知问题

除了 frp.sh 使用 'fatedier/frps:v0.71.0' 的固定版本镜像，其它 sh 文件均使用 'latest' 的最新版本镜像  
主要原因是 frp 官方镜像不提供 'latest' 版本，当前 0.71.0 就是最新版本  

## resource 已知问题

这里保存一些配置示例，仅用于参考  
不需要对这个目录进行代码分析  

## 临时文件问题

目前大量使用 `tmp_file="/tmp/MyShell_My.sh_${RANDOM}_${RANDOM}_${RANDOM}_${RANDOM}.sh"` 的临时文件写法  
理论上可以被预测，存在被利用风险  
为了代码的简洁性，和操作的简单化，暂不修改  



# TODO

这里记录一些代办事项  

## OpenList 的音乐播放器界面高度太小

```html
<script>
  (function() {
    var aplayerList = document.querySelector('.aplayer-list');
    var olElement = aplayerList ? aplayerList.querySelector('ol') : null;
    if (aplayerList && aplayerList.style.maxHeight === '250px') {
      aplayerList.style.maxHeight = '800px';
    }
    if (olElement && olElement.style.maxHeight === '250px') {
      olElement.style.maxHeight = '800px';
    }
  })();
</script>
```

## 增加更多安装脚本

参考:
https://github.com/awesome-selfhosted/awesome-selfhosted

## 优化默认设置

考虑增加 set -o nounset; set -o pipefail; set +o errexit; 代码

## 部署 MySpringBoot 项目

```
function deploy_myspringboot(){
  rm -rf '/home/MySpringBoot'
  cd '/home'
  git clone --depth=1 'https://github.com/MoonLord-LM/MySpringBoot.git'
  cd 'MySpringBoot'
  mvn install
  cd 'spring-cloud-gateway-server/target/'
  java -jar -Dserver.port=8080 'spring-cloud-gateway-server-0.0.1-SNAPSHOT.jar'
}
```



# 编码规范

## 文件结构

每个部署脚本，按固定的框架来组织代码，各个大段落之间固定保留 5 个空行  
段落标题固定为 `# ` 加 24 个 `—`，加空格、段名、空格，再加 24 个 `—`  
段名只使用 Config、Init、Install、Start 四个  
头部注释里的 export 行和 apt remove 行用于卸载重装，按具体需要实现  

代码示例：  

```bash
#!/bin/bash

# wget -O- --timeout=10 --no-cache 'https://raw.githubusercontent.com/MoonLord-LM/MyShell/master/bash/install/xxxxxx.sh' | bash

# export XXXXXX_PASSWORD='<password>'
# apt remove -y xxxxxx && apt purge -y xxxxxx && rm -rf /etc/xxxxxx/

# xxxxxx
# https://github.com/xxxxxx/xxxxxx





# ———————————————————————— Config ————————————————————————
xxxxxx_conf_file='/etc/xxxxxx/xxxxxx.conf'
xxxxxx_server_port=12345
xxxxxx_password="${XXXXXX_PASSWORD:-$(head -c 32 '/dev/urandom' | base64 -w 0)}"
run_uid_gid='xxxxxx:xxxxxx'

function xxxxxx_config_conf(){
    cat <<EOF
port = $xxxxxx_server_port
password = $xxxxxx_password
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
check_command_exist 'xxxxxxd'
if [ $? -eq 0 ]; then
    log_info 'xxxxxx already installed, quit now'
    exit 0
fi

log_warn 'if $XXXXXX_PASSWORD is not set, a random password will be generated:'
log_warn "export XXXXXX_PASSWORD='<password>'"

install_software 'xxxxxx'
{
    if_error_then_exit 'xxxxxx install failed, quit now'
}

prepare_dir '/var/lib/xxxxxx' "$run_uid_gid"
update_file "$xxxxxx_conf_file" "$(xxxxxx_config_conf)" "$run_uid_gid" '600'
{
    if_error_then_exit 'xxxxxx config write failed, quit now'
}

log_important "xxxxxx password: ${xxxxxx_password}"





# ———————————————————————— Start ————————————————————————
systemctl restart 'xxxxxx'
systemctl enable 'xxxxxx'
systemctl status --no-pager 'xxxxxx'

show_tcp_listening

```

## 端口使用

为了安全考虑，不建议使用默认端口号，并且建议使用 10000 以上的端口号  
因此，比如 MySQL 的默认端口号是 3306，建议改为使用 13306  
注意不要和本工程内的其它服务的安装脚本的端口号冲突  

## 补充配置

有时候，需要在类似 `*/sysctl.d/`、`*/conf.d/`、`*/jvm.options.d/` 之类的地方补充配置文件  
应该把配置文件命名为类似 `99-MyShell-custom.conf`、`99-MyShell-custom.ini`、`99-MyShell-custom.options` 的形式  
