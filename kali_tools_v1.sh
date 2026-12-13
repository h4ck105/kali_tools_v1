#!/bin/bash

DARK_BLUE="\e[34m"
GREEN="\e[32m"
BOLD_GREEN="\e[1;32m"
RED="\e[31m"
YELLOW="\e[33m"
CYAN="\e[36m"
BOLD_CYAN="\e[1;36m"
WHITE="\e[37m"
RESET="\e[0m"

reset_screen() {
    echo ""
    echo -e "${YELLOW}Resetting...${RESET}"
    sleep 1
}

banner() {
    clear
    echo -e "${WHITE}================================================${RESET}"
    echo -e "${WHITE}                  KALI TOOLS v1                 ${RESET}"
    echo -e "${YELLOW}               made by:TheWatcher              ${RESET}"
    echo -e "${WHITE}================================================${RESET}"
}

check_and_start_tor() {
    banner
    echo -e "${BOLD_CYAN}[ 1. TOR SERVICE CHECK & START ]${RESET}"
    echo ""

    if ! command -v tor >/dev/null 2>&1; then
        echo -e "${RED}Tor is not installed. Install with: sudo apt install tor${RESET}"
        read -p "Press Enter to return..."
        reset_screen
        return 1
    fi

    if pgrep -x "tor" >/dev/null 2>&1; then
        echo -e "${GREEN}[OK] Tor daemon is already running.${RESET}"
    else
        echo -e "${YELLOW}[!] Tor is not running. Starting tor service...${RESET}"
        if command -v service >/dev/null 2>&1; then
            sudo service tor start
        elif command -v systemctl >/dev/null 2>&1; then
            sudo systemctl start tor
        else
            tor --RunAsDaemon 1
        fi
        sleep 2
        if pgrep -x "tor" >/dev/null 2>&1; then
            echo -e "${GREEN}[OK] Tor started successfully.${RESET}"
        else
            echo -e "${RED}[X] Failed to start Tor. Check permissions or logs.${RESET}"
            read -p "Press Enter to return..."
            reset_screen
            return 1
        fi
    fi

    if command -v curl >/dev/null 2>&1; then
        echo -e "${DARK_BLUE}Checking Tor SOCKS5 exit IP...${RESET}"
        local tor_ip
        tor_ip=$(curl -s --socks5-hostname 127.0.0.1:9050 https://check.torproject.org/api/ip | grep -oE '"IP":"[^"]+"' | cut -d'"' -f4)
        if [ -n "$tor_ip" ]; then
            echo -e "${GREEN}Tor Exit IP:${RESET} $tor_ip"
        else
            echo -e "${YELLOW}Could not fetch exit IP right away (circuit may still be building).${RESET}"
        fi
    fi

    read -p "Press Enter to continue..."
    reset_screen
    return 0
}

run_nslookup() {
    banner
    echo -e "${BOLD_CYAN}[ 2. NSLOOKUP IP RESOLVER ]${RESET}"
    echo ""
    read -p "Enter website/domain (e.g. example.com): " domain

    if [ -z "$domain" ]; then
        echo -e "${RED}Domain cannot be empty!${RESET}"
        reset_screen
        return
    fi

    if ! command -v nslookup >/dev/null 2>&1; then
        echo -e "${RED}nslookup not found. Install dnsutils: sudo apt install dnsutils${RESET}"
        read -p "Press Enter to return..."
        reset_screen
        return
    fi

    echo ""
    echo -e "${DARK_BLUE}Resolving ${domain}...${RESET}"
    echo ""
    nslookup "$domain" | awk '/^Name:/{name=$2} /^Address: /{if ($2 !~ /^127\./) print "IPv4 / Resolved IP: " $2} /^Address [0-9]+:/{print "Resolved Address: " $3}'
    echo ""
    echo -e "${CYAN}--- Full nslookup output ---${RESET}"
    nslookup "$domain"
    read -p "Press Enter to return..."
    reset_screen
}

run_nmap_proxychains() {
    banner
    echo -e "${BOLD_CYAN}[ 3. NMAP (1-25) VIA PROXYCHAINS4 -QUIET ]${RESET}"
    echo ""

    if ! command -v proxychains4 >/dev/null 2>&1 || ! command -v nmap >/dev/null 2>&1; then
        echo -e "${RED}Ensure both proxychains4 and nmap are installed.${RESET}"
        read -p "Press Enter to return..."
        reset_screen
        return
    fi

    if ! pgrep -x "tor" >/dev/null 2>&1; then
        echo -e "${YELLOW}[!] Warning: Tor is not running. Start Option 1 first for Tor routing.${RESET}"
        echo ""
    fi

    read -p "Enter target IP or host: " target
    if [ -z "$target" ]; then
        echo -e "${RED}Target cannot be empty!${RESET}"
        reset_screen
        return
    fi

    echo ""
    echo -e "${GREEN} 1.${RESET} TCP Connect Top 1000 (-sT)                    ${GREEN}14.${RESET} HTTP Title & Headers (-p80,443 --script http-title,http-headers)"
    echo -e "${GREEN} 2.${RESET} Fast Top 100 TCP (-sT -F)                     ${GREEN}15.${RESET} SSL/TLS Cert Info (-p443 --script ssl-cert)"
    echo -e "${GREEN} 3.${RESET} Service/Version Scan (-sT -sV)                 ${GREEN}16.${RESET} SSH Algorithms/Banner (-p22 --script ssh2-enum-algos)"
    echo -e "${GREEN} 4.${RESET} Version Light (-sT -sV --version-light)      ${GREEN}17.${RESET} FTP Anonymous/Banner (-p21 --script ftp-anon,banner)"
    echo -e "${GREEN} 5.${RESET} Version Intense (-sT -sV --version-intensity 7)${GREEN}18.${RESET} SMB Shares/OS (-p445 --script smb-os-discovery)"
    echo -e "${GREEN} 6.${RESET} Default Safe NSE (-sT -sC)                   ${GREEN}19.${RESET} DNS Version/Scripts (-p53 --script dns-nsid)"
    echo -e "${GREEN} 7.${RESET} Combined Safe + Version (-sT -sC -sV)          ${GREEN}20.${RESET} MySQL Info (-p3306 --script mysql-info)"
    echo -e "${GREEN} 8.${RESET} Web Ports Only (-sT -p80,443,8080,8443)      ${GREEN}21.${RESET} Common Admin/DB Ports (-sT -p21,22,23,25,53,80,110,139,143,443,445,3306,3389,8080)"
    echo -e "${GREEN} 9.${RESET} Mail/Auth Ports (-sT -p25,110,143,465,587,993,995)${GREEN}22.${RESET} High Ports Scan (-sT -p8000-9000)"
    echo -e "${GREEN}10.${RESET} File/Remote Ports (-sT -p21,22,445,2049,3389,5900)${GREEN}23.${RESET} Full 65535 TCP (-sT -p- -T4)"
    echo -e "${GREEN}11.${RESET} Skip Host Discovery (-sT -Pn)                 ${GREEN}24.${RESET} Vuln NSE Category (-sT --script vuln)"
    echo -e "${GREEN}12.${RESET} Open Ports Only (--open -sT)                 ${GREEN}25.${RESET} Verbose Version + Open (-sT -sV --open -v)"
    echo -e "${GREEN}13.${RESET} Timing Polite T2 (-sT -T2 -F)"
    echo ""
    read -p "Select scan (1-25): " opt

    local nmap_args=""
    case "$opt" in
        1)  nmap_args="-sT" ;;
        2)  nmap_args="-sT -F" ;;
        3)  nmap_args="-sT -sV" ;;
        4)  nmap_args="-sT -sV --version-light" ;;
        5)  nmap_args="-sT -sV --version-intensity 7" ;;
        6)  nmap_args="-sT -sC" ;;
        7)  nmap_args="-sT -sC -sV" ;;
        8)  nmap_args="-sT -p 80,443,8080,8443 -sV" ;;
        9)  nmap_args="-sT -p 25,110,143,465,587,993,995 -sV" ;;
        10) nmap_args="-sT -p 21,22,445,2049,3389,5900 -sV" ;;
        11) nmap_args="-sT -Pn -F" ;;
        12) nmap_args="-sT --open" ;;
        13) nmap_args="-sT -T2 -F" ;;
        14) nmap_args="-sT -p 80,443 --script http-title,http-headers" ;;
        15) nmap_args="-sT -p 443 --script ssl-cert" ;;
        16) nmap_args="-sT -p 22 --script ssh2-enum-algos" ;;
        17) nmap_args="-sT -p 21 --script ftp-anon,banner" ;;
        18) nmap_args="-sT -p 445 --script smb-os-discovery" ;;
        19) nmap_args="-sT -p 53 --script dns-nsid" ;;
        20) nmap_args="-sT -p 3306 --script mysql-info" ;;
        21) nmap_args="-sT -p 21,22,23,25,53,80,110,139,143,443,445,3306,3389,8080" ;;
        22) nmap_args="-sT -p 8000-9000 -T4" ;;
        23) nmap_args="-sT -p- -T4" ;;
        24) nmap_args="-sT --script vuln" ;;
        25) nmap_args="-sT -sV --open -v" ;;
        *)
            echo -e "${RED}Invalid scan number (1-25)!${RESET}"
            reset_screen
            return
            ;;
    esac

    echo ""
    echo -e "${DARK_BLUE}Running proxychains4 -q nmap ${nmap_args} ${target}...${RESET}"
    echo -e "${YELLOW}(Note: Through Tor/proxychains, -sT TCP connect is used instead of raw SYN/ICMP scans.)${RESET}"
    echo ""
    proxychains4 -q nmap $nmap_args "$target"
    read -p "Press Enter to return..."
    reset_screen
}

run_ping_suite() {
    banner
    echo -e "${BOLD_CYAN}[ 4. PING SCAN (1-10) - CAPPED AT 4 PACKETS ]${RESET}"
    echo ""
    read -p "Enter target IP or host: " target

    if [ -z "$target" ]; then
        echo -e "${RED}Target cannot be empty!${RESET}"
        reset_screen
        return
    fi

    echo ""
    echo -e "${GREEN} 1.${RESET} Standard 4-Packet Ping (-c 4)"
    echo -e "${GREEN} 2.${RESET} Fast Interval 0.2s, 4 Packets (-c 4 -i 0.2)"
    echo -e "${GREEN} 3.${RESET} Quiet Summary Only, 4 Packets (-c 4 -q)"
    echo -e "${GREEN} 4.${RESET} Small Payload (32 bytes), 4 Packets (-c 4 -s 32)"
    echo -e "${GREEN} 5.${RESET} Larger Payload (512 bytes), 4 Packets (-c 4 -s 512)"
    echo -e "${GREEN} 6.${RESET} Custom TTL (64), 4 Packets (-c 4 -t 64)"
    echo -e "${GREEN} 7.${RESET} Don't Fragment Flag (-c 4 -M do)"
    echo -e "${GREEN} 8.${RESET} Audible/Bell on Reply (-c 4 -a)"
    echo -e "${GREEN} 9.${RESET} Numeric Output Only (-c 4 -n)"
    echo -e "${GREEN}10.${RESET} Timeout 2s per Reply, 4 Packets (-c 4 -W 2)"
    echo ""
    read -p "Select ping mode (1-10): " p_opt

    local ping_args=""
    case "$p_opt" in
        1)  ping_args="-c 4" ;;
        2)  ping_args="-c 4 -i 0.2" ;;
        3)  ping_args="-c 4 -q" ;;
        4)  ping_args="-c 4 -s 32" ;;
        5)  ping_args="-c 4 -s 512" ;;
        6)  ping_args="-c 4 -t 64" ;;
        7)  ping_args="-c 4 -M do" ;;
        8)  ping_args="-c 4 -a" ;;
        9)  ping_args="-c 4 -n" ;;
        10) ping_args="-c 4 -W 2" ;;
        *)
            echo -e "${RED}Invalid ping mode (1-10)!${RESET}"
            reset_screen
            return
            ;;
    esac

    echo ""
    echo -e "${DARK_BLUE}Running ping ${ping_args} ${target}...${RESET}"
    echo ""
    ping $ping_args "$target"
    read -p "Press Enter to return..."
    reset_screen
}

run_extra_kali_tools() {
    banner
    echo -e "${BOLD_CYAN}[ 5. EXTRA KALI TOOLS ]${RESET}"
    echo ""
    echo -e "${GREEN}1.${RESET} Metasploit Framework (msfconsole)"
    echo -e "${GREEN}2.${RESET} Web Tech Fingerprint (whatweb)"
    echo -e "${GREEN}3.${RESET} Directory/File Brute-force (gobuster dir)"
    echo -e "${GREEN}4.${RESET} Web Vulnerability Scan (nikto)"
    echo -e "${GREEN}5.${RESET} Domain Registration Lookup (whois)"
    echo -e "${GREEN}6.${RESET} Back to Main Menu"
    echo ""
    read -p "Select tool (1-6): " t_opt

    case "$t_opt" in
        1)
            if command -v msfconsole >/dev/null 2>&1; then
                echo -e "${DARK_BLUE}Starting msfconsole...${RESET}"
                msfconsole
            else
                echo -e "${RED}msfconsole not installed.${RESET}"
            fi
            read -p "Press Enter to return..."
            reset_screen
            ;;
        2)
            read -p "Enter target URL (e.g. http://10.10.10.10): " url
            if [ -n "$url" ] && command -v whatweb >/dev/null 2>&1; then
                whatweb "$url"
            else
                echo -e "${RED}Missing URL or whatweb not installed.${RESET}"
            fi
            read -p "Press Enter to return..."
            reset_screen
            ;;
        3)
            read -p "Enter target URL (e.g. http://10.10.10.10): " url
            read -p "Wordlist path (default /usr/share/wordlists/dirb/common.txt): " wl
            wl="${wl:-/usr/share/wordlists/dirb/common.txt}"
            if [ -n "$url" ] && [ -f "$wl" ] && command -v gobuster >/dev/null 2>&1; then
                gobuster dir -u "$url" -w "$wl"
            else
                echo -e "${RED}Check URL, wordlist path, or gobuster installation.${RESET}"
            fi
            read -p "Press Enter to return..."
            reset_screen
            ;;
        4)
            read -p "Enter target host/URL: " host
            if [ -n "$host" ] && command -v nikto >/dev/null 2>&1; then
                nikto -h "$host"
            else
                echo -e "${RED}Missing host or nikto not installed.${RESET}"
            fi
            read -p "Press Enter to return..."
            reset_screen
            ;;
        5)
            read -p "Enter domain or IP: " target
            if [ -n "$target" ] && command -v whois >/dev/null 2>&1; then
                whois "$target"
            else
                echo -e "${RED}Missing target or whois not installed.${RESET}"
            fi
            read -p "Press Enter to return..."
            reset_screen
            ;;
        6)
            reset_screen
            ;;
        *)
            echo -e "${RED}Invalid selection!${RESET}"
            reset_screen
            ;;
    esac
}

while true; do
    banner
    echo -e "${DARK_BLUE}1.${RESET} Tor Check & Start (Run Before Scanning)"
    echo -e "${DARK_BLUE}2.${RESET} nslookup (Domain -> IP)"
    echo -e "${DARK_BLUE}3.${RESET} Nmap Scan (1-25) via proxychains4 (Quiet)"
    echo -e "${DARK_BLUE}4.${RESET} Ping Scan (1-10) - 4 Packets Only"
    echo -e "${DARK_BLUE}5.${RESET} Extra Kali Tools (Metasploit / Web / Recon)"
    echo -e "${DARK_BLUE}6.${RESET} Exit"
    echo ""
    read -p "Select an option: " main_choice

    case "$main_choice" in
        1) check_and_start_tor ;;
        2) run_nslookup ;;
        3) run_nmap_proxychains ;;
        4) run_ping_suite ;;
        5) run_extra_kali_tools ;;
        6)
            echo -e "${GREEN}Exiting KALI TOOLS v1...${RESET}"
            sleep 1
            exit 0
            ;;
        *)
            echo -e "${RED}Invalid Option!${RESET}"
            reset_screen
            ;;
    esac
done

