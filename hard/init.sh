#!/bin/bash

# ========== Alias 设置 ==========
# Apollo 相关
alias apollo_external="mainboard -d /apollo/modules/external_command/process_component/dag/external_command_process.dag"
alias apollo_planning="mainboard -d /apollo/modules/planning/planning_component/dag/planning.dag"
# alias apollo_control="mainboard -d /apollo/modules/control/control_component/dag/control.dag"
# alias apollo_prediction="mainboard -d /apollo/modules/prediction/prediction_component/dag/prediction.dag"
alias dv_start='aem bootstrap start --plus'
alias b='buildtool build'
alias dbg='gdb mainboard data/core/$(ls -t data/core | head -n 1)'

# 代码格式化
alias format="format_cached && format_unstaged"
alias format_cached="git diff --cached --name-only | grep -E '\\.(cpp|cc|c|h|hpp)$' | xargs -r clang-format -i"
alias format_unstaged="git diff --name-only | grep -E '\\.(cpp|cc|c|h|hpp)$' | xargs -r clang-format -i"

# SSH 服务
alias ssh_restart="sudo /usr/sbin/service ssh restart"

# ========== 工具函数 ==========

clean () {
    find /apollo_workspace/modules -type d -empty -delete
    find /apollo_workspace/profiles -type l -xtype l -delete
    sudo find /apollo -type d -empty -delete
    sudo find /apollo -type l -xtype l -delete
    fd --glob "*.INFO.202*" /apollo_workspace -H -I -X rm {}
    rm -rf /apollo_workspace/data/core/*

    aem profile use default
    aem profile use default
}

mcp ()
{
    local src=$1;
    local dst=$2;
    if [ -z "$src" ] || [ -z "$dst" ];
    then
        echo -e "\033[1;31m[ERROR]\033[0m 用法: mcp <source> <destination>";
        return 1;
    fi;
    if [ -d "$src" ];
    then
        src="${src%/}/";
    fi;
    if [ -d "$dst" ];
    then
        rsync -avrP "$src" "$dst";
    else
        mkdir -p "$dst";
        rsync -avrP "$src" "$dst";
    fi;
    echo -e "\033[1;32m[SUCCESS]\033[0m 已复制 $src 到 $dst"
}

install_fd ()
{
    if command -v fd >/dev/null 2>&1; then
        echo -e "\033[1;33m[SKIP]\033[0m fd 已安装，跳过安装。"
        return 0
    fi
    echo -e "\033[1;34m[INFO]\033[0m 安装 fd 工具..."
    wget https://github.com/sharkdp/fd/releases/download/v10.2.0/fd-musl_10.2.0_amd64.deb -O /tmp/fd-musl_10.2.0_amd64.deb;
    sudo dpkg -i /tmp/fd-musl_10.2.0_amd64.deb;
    rm /tmp/fd-musl_10.2.0_amd64.deb;
    if command -v fd >/dev/null 2>&1; then
        echo -e "\033[1;32m[SUCCESS]\033[0m fd 安装完成！"
    else
        echo -e "\033[1;31m[FAIL]\033[0m fd 安装失败！"
    fi
}

install_lsb() {
    if [[ -f /usr/bin/lsb_release ]] && grep -q 'Ubuntu 18.04.6 LTS' /usr/bin/lsb_release 2>/dev/null; then
        echo -e "\033[1;33m[SKIP]\033[0m lsb_release 已伪装为 Ubuntu 18.04，跳过安装。"
        return 0
    fi
    echo -e "\033[1;34m[INFO]\033[0m 伪装 lsb_release..."
    sudo cp /usr/bin/lsb_release /usr/bin/lsb_release.bak 2>/dev/null
    sudo tee /usr/bin/lsb_release > /dev/null <<'EOF'
#!/bin/bash

# 检查是否有参数
if [ $# -eq 0 ]; then
    echo "Ubuntu 18.04.6 LTS"
    exit 0
fi

# 处理参数
show_all=false
show_id=false
show_desc=false
show_release=false
show_codename=false
short_format=false

# 解析参数
while [[ $# -gt 0 ]]; do
    case $1 in
        -a|--all)
            show_all=true
            ;;
        -i|--id)
            show_id=true
            ;;
        -d|--description)
            show_desc=true
            ;;
        -r|--release)
            show_release=true
            ;;
        -c|--codename)
            show_codename=true
            ;;
        -s|--short)
            short_format=true
            ;;
        -*)
            # 处理组合参数如 -cs, -ir 等
            arg="${1#-}"
            for (( i=0; i<${#arg}; i++ )); do
                case "${arg:$i:1}" in
                    a) show_all=true ;;
                    i) show_id=true ;;
                    d) show_desc=true ;;
                    r) show_release=true ;;
                    c) show_codename=true ;;
                    s) short_format=true ;;
                esac
            done
            ;;
        *)
            echo "lsb_release: invalid option -- '$1'"
            exit 1
            ;;
    esac
    shift
done

# 输出结果
if $show_all; then
    if $short_format; then
        echo -e "Ubuntu\nUbuntu 18.04.6 LTS\n18.04\nbionic"
    else
        echo -e "Distributor ID:\tUbuntu"
        echo -e "Description:\tUbuntu 18.04.6 LTS"
        echo -e "Release:\t18.04"
        echo -e "Codename:\tbionic"
    fi
    exit 0
fi

output=""
if $show_id; then
    if $short_format; then
        output="${output}Ubuntu\n"
    else
        output="${output}Distributor ID:\tUbuntu\n"
    fi
fi

if $show_desc; then
    if $short_format; then
        output="${output}Ubuntu 18.04.6 LTS\n"
    else
        output="${output}Description:\tUbuntu 18.04.6 LTS\n"
    fi
fi

if $show_release; then
    if $short_format; then
        output="${output}18.04\n"
    else
        output="${output}Release:\t18.04\n"
    fi
fi

if $show_codename; then
    if $short_format; then
        output="${output}bionic\n"
    else
        output="${output}Codename:\tbionic\n"
    fi
fi

if [ -n "$output" ]; then
    echo -e "${output%\\n}"
else
    echo "Ubuntu 18.04.6 LTS"
fi
EOF
    sudo chmod +x /usr/bin/lsb_release
    echo -e "\033[1;32m[SUCCESS]\033[0m lsb_release 伪装完成！"
}

install_uname() {
    if [[ -f /usr/bin/uname ]] && grep -q 'ubuntu1804' /usr/bin/uname 2>/dev/null; then
        echo -e "\033[1;33m[SKIP]\033[0m uname 已伪装为 Ubuntu 18.04，跳过安装。"
        return 0
    fi
    echo -e "\033[1;34m[INFO]\033[0m 伪装 uname..."
    sudo cp /usr/bin/uname /usr/bin/uname.bak 2>/dev/null
    sudo tee /usr/bin/uname > /dev/null <<'EOF'
#!/bin/bash

# 检查是否有参数
if [ $# -eq 0 ]; then
    echo "Linux"
    exit 0
fi

# 处理参数
show_all=false
show_kernel=false
show_release=false
show_machine=false
show_nodename=false
show_version=false
show_processor=false

# 解析参数
while [[ $# -gt 0 ]]; do
    case $1 in
        -a|--all)
            show_all=true
            ;;
        -s|--kernel-name)
            show_kernel=true
            ;;
        -r|--kernel-release)
            show_release=true
            ;;
        -m|--machine)
            show_machine=true
            ;;
        -n|--nodename)
            show_nodename=true
            ;;
        -v|--kernel-version)
            show_version=true
            ;;
        -p|--processor)
            show_processor=true
            ;;
        -*)
            # 处理组合参数如 -sr, -am 等
            arg="${1#-}"
            for (( i=0; i<${#arg}; i++ )); do
                case "${arg:$i:1}" in
                    a) show_all=true ;;
                    s) show_kernel=true ;;
                    r) show_release=true ;;
                    m) show_machine=true ;;
                    n) show_nodename=true ;;
                    v) show_version=true ;;
                    p) show_processor=true ;;
                esac
            done
            ;;
        *)
            echo "uname: invalid option -- '$1'"
            exit 1
            ;;
    esac
    shift
done

# 输出结果
if $show_all; then
    echo "Linux ubuntu1804 4.15.0-20-generic #21-Ubuntu SMP Fri Apr 27 09:41:56 UTC 2018 x86_64 x86_64 x86_64 GNU/Linux"
    exit 0
fi

output=""
if $show_kernel; then
    output="${output}Linux "
fi

if $show_nodename; then
    output="${output}ubuntu1804 "
fi

if $show_release; then
    output="${output}4.15.0-20-generic "
fi

if $show_version; then
    output="${output}#21-Ubuntu SMP Fri Apr 27 09:41:56 UTC 2018 "
fi

if $show_machine; then
    output="${output}x86_64 "
fi

if $show_processor; then
    output="${output}x86_64 "
fi

if [ -n "$output" ]; then
    echo "${output% }"
else
    echo "Linux"
fi
EOF
    sudo chmod +x /usr/bin/uname
    echo -e "\033[1;32m[SUCCESS]\033[0m uname 伪装完成！"
}

build_node() {
    cd;
    git clone https://github.com/nodejs/node.git;
    cd node;
    git checkout v18.x;

    sudo apt install gcc-8 g++-8;
    C=gcc-8 CXX=g++-8 ./configure;
    sudo make install -j$(nproc);
    cd ..;
    rm -rf node;
    echo -e "\033[1;32m[SUCCESS]\033[0m Node.js 构建完成！"
}


change_apt_source(){
    echo -e "\n\033[1;35m========== [初始化环境] =========\033[0m"
    echo -e "\033[1;34m[INFO]\033[0m 更换 apt 源为中科大镜像..."
    sudo sed -i 's@//.*archive.ubuntu.com@//mirrors.ustc.edu.cn@g' /etc/apt/sources.list;
    sudo sed -i 's/security.ubuntu.com/mirrors.ustc.edu.cn/g' /etc/apt/sources.list;
    sudo sed -i 's/http:/https:/g' /etc/apt/sources.list;

    echo -e "\033[1;34m[INFO]\033[0m 更新软件包列表..."
    sudo apt update;
}

install_packages(){
        echo -e "\033[1;34m[INFO]\033[0m 安装基础软件包..."
    sudo apt install -y clang-format git openssh-server;
}

configure_ssh(){
    sudo apt install -y openssh-server;
    sudo ssh-keygen -A

    echo -e "\033[1;34m[INFO]\033[0m 修改 SSH 端口为 223..."
    sudo sed -i 's@#Port 22@Port 223@g' /etc/ssh/sshd_config;

    echo -e "\033[1;34m[INFO]\033[0m 配置 SSH 公钥..."
    wget https://github.com/SakuraPuare/key/raw/refs/heads/main/id_ecdsa.pub -O /tmp/id_ecdsa.pub;
    mkdir -p ~/.ssh;
    sudo cat /tmp/id_ecdsa.pub >> ~/.ssh/authorized_keys;
    echo >> ~/.ssh/authorized_keys;
    rm /tmp/id_ecdsa.pub;

    sudo /usr/sbin/service ssh restart;
    echo -e "\033[1;32m[SUCCESS]\033[0m SSH 配置完成！"
}

configure_git(){
    sudo apt install -y git;

    echo -e "\033[1;34m[INFO]\033[0m 配置 Git 用户信息..."
    git config --global user.name "Steven Moder";
    git config --global user.email "java20131114@gmail.com";
    echo -e "\033[1;32m[SUCCESS]\033[0m Git 配置完成！"
}

init10() {
    change_apt_source;
    configure_ssh;
    configure_git;
    install_packages;
    install_fd;
    echo -e "\033[1;35m========== [初始化完成] =========\033[0m\n"
}

check_archlinux() {
    if [[ -f /etc/arch-release ]]; then
        echo -e "\033[1;33m[SKIP]\033[0m 当前系统为 Arch Linux，跳过安装。"
        return 0
    fi
    echo -e "\033[1;34m[INFO]\033[0m 安装 Arch Linux 伪装工具..."

    install_lsb;
    install_uname;
}

init ()
{
    change_apt_source;
    configure_ssh;
    configure_git;
    install_packages;
    echo -e "\033[1;34m[INFO]\033[0m 安装常用工具..."

    check_archlinux;
    install_fd;
    echo -e "\033[1;35m========== [初始化完成] =========\033[0m\n"
}
