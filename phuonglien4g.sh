#!/bin/bash

# Cháº·n needrestart tá»± Ã½ restart card máº¡ng vÃ  SSH daemon lÃ m rá»›t káº¿t ná»‘i
export DEBIAN_FRONTEND=noninteractive
mkdir -p /etc/needrestart/conf.d 2>/dev/null
echo '$nrconf{restart} = "l";' > /etc/needrestart/conf.d/no-restart.conf 2>/dev/null

# Tá»± Ä‘á»™ng giáº£i phÃ³ng khÃ³a apt/dpkg náº¿u VPS Ä‘ang cháº¡y cáº­p nháº­t ngáº§m (unattended-upgrades)
systemctl stop unattended-upgrades 2>/dev/null
killall -9 apt apt-get unattended-upgrade unattended-upgr 2>/dev/null
rm -f /var/lib/dpkg/lock* /var/lib/apt/lists/lock* /var/cache/apt/archives/lock* 2>/dev/null
dpkg --configure -a 2>/dev/null

# === CRLF Auto-Fix ===
if [ -z "$_CRLF_FIXED" ]; then
  _TMPSCRIPT=$(mktemp /tmp/phuonglien4g.XXXXXX.sh)
  cat "$0" | tr -d '\r' > "$_TMPSCRIPT"
  export _CRLF_FIXED=1
  bash "$_TMPSCRIPT" "$@"
  _RET=$?
  rm -f "$_TMPSCRIPT"
  exit $_RET
fi

# === Phân tích tham số dòng lệnh ===
API_HOST=""
API_KEY=""
AUTO_NO_WARP=false
AUTO_CERT_CHOICE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --api-host|-h)
      API_HOST="$2"
      shift 2
      ;;
    --api-key|-k)
      API_KEY="$2"
      shift 2
      ;;
    --no-warp)
      AUTO_NO_WARP=true
      shift
      ;;
    --warp|-w)
      if [[ "$2" == "none" || "$2" == "off" || "$2" == "4" || "$2" == "0" || "$2" == "false" ]]; then
        AUTO_NO_WARP=true
      fi
      shift 2
      ;;
    --cert-speed4g)
      AUTO_CERT_CHOICE="2"
      shift
      ;;
    --cert|-c)
      AUTO_CERT_CHOICE="$2"
      shift 2
      ;;
    *)
      shift
      ;;
  esac
done

function check_api_config(){
  if [ -z "$API_HOST" ]; then
    echo ""
    echo -e "   \033[0;33mVui lòng nhập thông tin kết nối V2Board Panel:\033[0m"
    read -p "   Domain Web Panel (Ví dụ: https://global.phuonglien4g.com): " API_HOST
  fi
  API_HOST=$(echo "$API_HOST" | sed 's:/*$::')

  if [ -z "$API_KEY" ]; then
    read -p "   Server Token (ApiKey): " API_KEY
  fi
}

function ask_cert_config(){
  local _cert_norm=$(echo "$AUTO_CERT_CHOICE" | tr '[:upper:]' '[:lower:]')
  if [[ "$_cert_norm" == "2" || "$_cert_norm" == "file" || "$_cert_norm" == "speed4g" || "$_cert_norm" == "vn.speed4g.me" ]]; then
    echo ""
    echo "   [Tự động] Chứng chỉ SSL: 2. File (vn.speed4g.me có sẵn)"
    cert_mode="file"
    cert_domain="vn.speed4g.me"
    cert_file="/etc/XrayR/speed4g.crt"
    key_file="/etc/XrayR/speed4g.key"
    return 0
  fi

  echo ""
  echo "   Chon kieu chung chi SSL cho cong 443:"
  echo "   1. HTTP (Tu dong xin chung chi Lets Encrypt)"
  echo "   2. File (Dung chung chi vn.speed4g.me co san)"
  read -p "   Vui Long Chon [1/2]: " cert_choice
  cert_choice=$(echo "$cert_choice" | sed 's/[^12]//g')

  if [ "$cert_choice" == "1" ]; then
    read -p "   Nhap ten mien can xin chung chi: " cert_domain
    # Loc sach ky tu la tu ban phim tieng Viet (chi giu a-z 0-9 . -)
    cert_domain=$(echo "$cert_domain" | sed 's/[^a-zA-Z0-9._-]//g')
    [ -z "${cert_domain}" ] && cert_domain="example.com"
    cert_mode="http"
    cert_file="/etc/XrayR/cert/${cert_domain}.cert"
    key_file="/etc/XrayR/cert/${cert_domain}.key"
    echo "   Chung chi moi se tu dong xin cho: $cert_domain"
  else
    cert_mode="file"
    cert_domain="vn.speed4g.me"
    cert_file="/etc/XrayR/speed4g.crt"
    key_file="/etc/XrayR/speed4g.key"
  fi
}

function install_speed4g_cert() {
  mkdir -p /etc/XrayR >/dev/null 2>&1
  cat > /etc/XrayR/speed4g.crt <<'CERTEOF'
-----BEGIN CERTIFICATE-----
MIIEFTCCAv2gAwIBAgIUBqZxJFKCZM7ykssyyWgxsBcwvHYwDQYJKoZIhvcNAQEL
BQAwgagxCzAJBgNVBAYTAlVTMRMwEQYDVQQIEwpDYWxpZm9ybmlhMRYwFAYDVQQH
Ew1TYW4gRnJhbmNpc2NvMRkwFwYDVQQKExBDbG91ZGZsYXJlLCBJbmMuMRswGQYD
VQQLExJ3d3cuY2xvdWRmbGFyZS5jb20xNDAyBgNVBAMTK01hbmFnZWQgQ0EgYjUz
N2EzYmM1ZWY3ZGRlYzE1ZTMwZDFkYjY0MmEzMDgwHhcNMjIwODA2MTI0MTAwWhcN
MzIwODAzMTI0MTAwWjAiMQswCQYDVQQGEwJVUzETMBEGA1UEAxMKQ2xvdWRmbGFy
ZTCCASIwDQYJKoZIhvcNAQEBBQADggEPADCCAQoCggEBAJSEp2z+zSIV8/zfeeCL
deveMmGVrdXSVbZeIOy1994yoNEARZECcNzxsBytkZ+o0BK3HDQ63dj07Z4xnZMO
B6CwEqtZcxbteOmxizKgxE2do+xZdxS5BgZVtzby+cyYHUurpLDRR3X1tRQdN3+w
5h1QDbR3dp/5vMFwIsbU85fDRKD//CCzhfD/fMjccXa6mt3HXyrZqHTkKuO7HDn5
1y7hrdt63H6PpZ3Bwed+KQOGyflLZQeUwDroIYACYQI4OZsWJ1wdrPJaH+sh9VSX
igypa6qs4mZTaaLQp8muWS+uVcO2MYJJJCy8pdICJVzQ0+gHCiKQbKP77Qqiwr5p
KpcCAwEAAaOBuzCBuDATBgNVHSUEDDAKBggrBgEFBQcDAjAMBgNVHRMBAf8EAjAA
MB0GA1UdDgQWBBR3/v0X2f42uTcrAyevdR1ewnMXNzAfBgNVHSMEGDAWgBQzdk4L
SIWDvC1LW701KtYHtybB0zBTBgNVHR8ETDBKMEigRqBEhkJodHRwOi8vY3JsLmNs
b3VkZmxhcmUuY29tLzViOTUzZDk3LTMwMWMtNGQwZC1hODViLWY0MmU1MWE5MmE0
MS5jcmwwDQYJKoZIhvcNAQELBQADggEBAAamFuE52CKEUzV/AjVBLtyEwskYK17I
FX/Fl+EoD9JpuB5gal/tGiP9AeMk1qbWfQaOVP48KKUuuFdXWVB/xOPU54Y8KXS0
ST7cCRfzJRlNzA6fCM6CfS3IO7XmfdS+cqWn1CTzGK4Nj+g6MikqY6C2M9yAW4iA
OWqwFlKGCzYvVYMmPpPrl37vCZgab2BEo7lx6CLu7qYr5cBn2A6TQ9ntaRLgUlLV
wnBnP5eqqcqAAuHmZvWsOr2nT+1xyO0VVbZtk82TWtn8+KdVIP1Wdiy573j8NpzO
1AwjVJrHnfs2re1n/mUs4/HVQVZuwMLuaCF7kIZrPuhJH7p1LvQHBhA=
-----END CERTIFICATE-----
CERTEOF

  cat > /etc/XrayR/speed4g.key <<'KEYEOF'
-----BEGIN PRIVATE KEY-----
MIIEvQIBADANBgkqhkiG9w0BAQEFAASCBKcwggSjAgEAAoIBAQCUhKds/s0iFfP8
33ngi3Xr3jJhla3V0lW2XiDstffeMqDRAEWRAnDc8bAcrZGfqNAStxw0Ot3Y9O2e
MZ2TDgegsBKrWXMW7XjpsYsyoMRNnaPsWXcUuQYGVbc28vnMmB1Lq6Sw0Ud19bUU
HTd/sOYdUA20d3af+bzBcCLG1POXw0Sg//wgs4Xw/3zI3HF2uprdx18q2ah05Crj
uxw5+dcu4a3betx+j6WdwcHnfikDhsn5S2UHlMA66CGAAmECODmbFidcHazyWh/r
IfVUl4oMqWuqrOJmU2mi0KfJrlkvrlXDtjGCSSQsvKXSAiVc0NPoBwoikGyj++0K
osK+aSqXAgMBAAECggEAEC/xK6EN7KQl5q7Y0s+Ad8fNB/PPcZmuO+VAg2xF6tLr
0jvMWUTB1mMFRerpD1TP8OpCSbMM0QPJDk/sE8YYsLvgHQrvz1Tss9PlDwyUuLzw
y+boYrrT3EblZDjRXypJLyEzHw6AUmwIY3vXu7QlMJa0F7JZnJAUsaSuNauqLSUx
uDqiF72+6Iu5oKmU8kxUxTSbLVCP28I0nPPyDzm6KwO56lZDdaVPPI/ybo9F6O/u
8bm+Ld+0/BhYtv2OvfMZwpclSEqYe6RgKWb0ph/xG/IuONrCCbP676ofU+E//fOn
n7oabShlso2N+TCzXO6SFF7cYSuGjN15ydbDIwohwQKBgQDOQx0JfcAk3ZJhyfke
PW8eviVm3z/y0JII3Ns88BSN97/1JcoJCHEpMRFvw8lm//gQKL5S+6BLaq1/x2tR
tc7qXnuJrmIbZJQ8d4LsGOiqgcHOmyvlwXj/BR/DkBb4Igmefpdk2n/JXKlMBMj0
RtIVvmuzET/sqkpdylWK2XcH9wKBgQC4VOn/IYp0T6Y6IEheu4ZdyMfWm/YiAiVS
C7qG+XrddLUYXM2KY2tUZYzXFcZyFbKkG7edeam8iO7Nd/94HDaSTZhc1Ghbm27O
Watc6jwt2v7Cebtx0md+KT8+05uc3KDAwPRukWSv9/3UDwALSeSLPKzpCji/nKdk
xTW1aRyKYQKBgQCyFbAUacZkDgo89C1qtpAicvnIACkudHYhwM5ppr+Yc7gA6Ueu
1OMfNYZggSJ7E7YR/ZuV+jtD4i86i+tU+SxVno37Kdz62bRDIMyhHECGNtImmEMm
dA0L4liyeM3cH0c+2P3NzflW2fIx+E+o2Ry6OVaznMkchUr//5or7+adsQKBgAd5
2iuwzo69FD7TRFwjOuXe2MwJc0gZ0i2rsBr9T1BgBWBBk0yDj7zSiY3Hok7KNn6V
aTMH1iyBWT4YGdJjQotYfk91he4BNdNEq8CO93Xcpex5R3LsV6o0Pg5sQqlwAU0Q
Blndp7nDUxYgrZ3Hl29WPKUO9xI+ZkOeA/mhk7jBAoGAEqoMsgPDMrqIgWbwD+HI
A2JNCeInSagiXKrqNEdokTjQQ78f1MIeYO8WQdqmVCoi3gJRfK5qyIAGP5xVpo7K
oGT463qBxRavBMrzaL9EZuMHNwga/mgDfFjY0pxDGItp+SxYtT8f0JgnIbbCZ2IX
gnAexGvAah/QWZZvzduv5TI=
-----END PRIVATE KEY-----
KEYEOF
  chmod 644 /etc/XrayR/speed4g.crt
  chmod 600 /etc/XrayR/speed4g.key
  echo "   [SSL] Đã cài đặt chứng chỉ vn.speed4g.me có sẵn thành công!"
}

# Xin chung chi TRUOC khi cai XrayR (cong 80 con trong)
function obtain_cert(){
  if [ "$cert_mode" == "http" ]; then
    mkdir -p /etc/XrayR/cert/

    # Dung XrayR neu dang chay de giai phong cong 80
    systemctl stop XrayR 2>/dev/null
    sleep 1

    # Cai dat acme.sh neu chua co
    if [ ! -f /root/.acme.sh/acme.sh ]; then
      echo "   Dang cai dat acme.sh..."
      curl https://get.acme.sh | sh 2>/dev/null
      source /root/.bashrc 2>/dev/null
    fi

    # Dat Lets Encrypt lam CA mac dinh
    /root/.acme.sh/acme.sh --set-default-ca --server letsencrypt 2>/dev/null

    # Xin chung chi qua standalone mode (dung cong 80 tam thoi)
    # pre-hook/post-hook: tu dong dung/khoi dong XrayR khi gia han (moi 60 ngay)
    echo "   Dang xin chung chi Lets Encrypt cho: $cert_domain ..."
    /root/.acme.sh/acme.sh --issue -d $cert_domain --standalone --httpport 80 --force \
      --pre-hook "systemctl stop XrayR" \
      --post-hook "systemctl start XrayR"

    # Cai chung chi vao thu muc XrayR (reloadcmd: tu dong restart khi gia han)
    /root/.acme.sh/acme.sh --install-cert -d $cert_domain \
      --cert-file $cert_file \
      --key-file $key_file \
      --fullchain-file /etc/XrayR/cert/${cert_domain}.fullchain.cert \
      --reloadcmd "systemctl restart XrayR"

    if [ -f "$cert_file" ] && [ -f "$key_file" ]; then
      echo "   OK Xin chung chi thanh cong cho: $cert_domain"
      cert_mode="file"
    else
      echo "   LOI Xin chung chi that bai! Su dung chung chi mac dinh speed4g."
      cert_mode="file"
      cert_domain="vn.speed4g.me"
      cert_file="/etc/XrayR/speed4g.crt"
      key_file="/etc/XrayR/speed4g.key"
      install_speed4g_cert
    fi
  else
    install_speed4g_cert
  fi
}

function run_install(){
  echo "   [XrayR Core] Đang cài đặt XrayR v0.9.82-VN (Việt Hóa, ML-KEM, Lọc IP 200KB, Tối ưu CDN/BBR, Xray-core v26.11.9)..."
  local install_url="https://raw.githubusercontent.com/hqp1310/XrayR/v0.9.8-beta/install.sh"
  if ! curl -sfI "$install_url" >/dev/null 2>&1; then
    install_url="https://raw.githubusercontent.com/hqp1310/XrayR/main/install.sh"
  fi
  if ! curl -sfI "$install_url" >/dev/null 2>&1; then
    if [ -n "$API_HOST" ]; then
      install_url="${API_HOST}/xraywarp/install.sh"
    else
      install_url="https://phuonglien4g.com/xraywarp/install.sh"
    fi
  fi
  curl -Ls "$install_url" | tr -d '\r' | bash -s -- --only-binary

  # Đảm bảo lệnh xrayr và XrayR có menu đầy đủ 22 tính năng (bao gồm Quản lý nhiều Node)
  local menu_url="https://raw.githubusercontent.com/hqp1310/XrayR/v0.9.8-beta/xrayr.sh"
  if ! curl -sfI "$menu_url" >/dev/null 2>&1; then
    menu_url="https://raw.githubusercontent.com/hqp1310/XrayR/main/xrayr.sh"
  fi
  if ! curl -sfI "$menu_url" >/dev/null 2>&1; then
    if [ -n "$API_HOST" ]; then
      menu_url="${API_HOST}/xraywarp/XrayR"
    else
      menu_url="https://phuonglien4g.com/xraywarp/XrayR"
    fi
  fi
  curl -sSL "$menu_url" | tr -d '\r' > /usr/bin/XrayR 2>/dev/null
  chmod +x /usr/bin/XrayR 2>/dev/null
  ln -sf /usr/bin/XrayR /usr/bin/xrayr 2>/dev/null || cp -f /usr/bin/XrayR /usr/bin/xrayr 2>/dev/null
  chmod +x /usr/bin/xrayr 2>/dev/null
}

function ask_warp(){
  if [ "$AUTO_NO_WARP" = true ]; then
    echo ""
    echo "   [Tự động] WARP: 4. Không cài đặt WARP (Dùng IP gốc VPS + Khiên chống DDoS)"
    enable_warp=false
    warp_udp=false
    route_config_path="/etc/XrayR/custom_route.json"
    outbound_config_path="/etc/XrayR/custom_outbound.json"
    return 0
  fi

  echo ""
  echo "   Tuy chon an IP VPS bang Cloudflare WARP (Khuyen dung):"
  echo "   1. Cai dat warp-cli (Ping thap, add duoc Key WARP+, tu dong reset chong nghen moi 1 tieng)"
  echo "   2. Cai dat WireProxy (Ping cao hon 1 chut, nhung On dinh tuyet doi, danh cho Server lon)"
  echo "   3. Cai dat warp-go (Rat nhe, it tieu thu RAM, khong can thiep he dieu hanh)"
  echo "   4. Khong cai dat WARP (Dung IP goc cua VPS)"
  read -p "   Vui Long Chon [1-4]: " warp_choice
  warp_choice=$(echo "$warp_choice" | sed 's/[^1234]//g')

  warp_udp=false
  if [ "$warp_choice" == "1" ]; then
    enable_warp=true
    warp_mode="c"
    echo "   Da chon warp-cli (Che do C)."
    echo ""
    read -p "   Ban co muon nhap Key WARP+ khong? (Nhan Enter de bo qua, dung Free): " warp_plus_key
    echo ""
  elif [ "$warp_choice" == "2" ]; then
    enable_warp=true
    warp_mode="w"
    echo "   Da chon WireProxy (Che do W)."
  elif [ "$warp_choice" == "3" ]; then
    enable_warp=true
    warp_mode="g"
    echo "   Da chon warp-go (Che do G)."
  else
    enable_warp=false
    echo "   Bo qua cai dat WARP. (Van se cai dat khieng chong DDoS)"
  fi

  if [ "$enable_warp" = true ]; then
    echo ""
    echo "   Pham vi dinh tuyen du lieu qua WARP:"
    echo "   1. Boc TCP (Mac dinh - Khuyen dung cho Game): Web an IP, UDP Game di Direct Ping thap 20-30ms."
    echo "   2. Boc ca TCP & UDP (An 100% IP): Chong lo WebRTC/STUN, nhung Ping choi Game se CAO HON."
    read -p "   Vui long chon [1-2, mac dinh 1]: " udp_choice
    udp_choice=$(echo "$udp_choice" | sed 's/[^12]//g')
    if [ "$udp_choice" == "2" ]; then
      warp_udp=true
      echo "   Da chon: Boc ca TCP va UDP qua WARP (An 100% IP goc VPS, luu y Ping game se cao hon)."
    else
      warp_udp=false
      echo "   Da chon: Boc TCP, BO BOC UDP (UDP di Direct - Toi uu Ping thap 20-30ms cho Game)."
    fi
  fi
  
  # Chung ta se luon su dung custom route de block Port 53, chong DDoS DNS Amplification.
  route_config_path="/etc/XrayR/custom_route.json"
  outbound_config_path="/etc/XrayR/custom_outbound.json"
}

function install_warp(){
  if [ "$enable_warp" = true ]; then
    echo "   Dang cau hinh Cloudflare WARP..."
    
    # === Don dep triet de WARP/WireGuard cu (CHONG LOI w0 con ton tai) ===
    echo "   [Cleanup] Dang kiem tra va go sach WARP/WireGuard cu..."

    # Tat toan bo dich vu WARP lien quan
    for svc in warp-svc wireproxy warp-go wg-quick@wgcf wg-quick@wg0 xray-warp; do
      systemctl stop "$svc" >/dev/null 2>&1
      systemctl disable "$svc" >/dev/null 2>&1
    done

    # Xoa interface mang wg0 / w0 / wgcf (NGUYEN NHAN CHINH GAY LOI)
    for iface in wg0 w0 wgcf; do
      if ip link show "$iface" >/dev/null 2>&1; then
        echo "   [Cleanup] Phat hien interface $iface, dang xoa..."
        ip link set "$iface" down 2>/dev/null
        ip link delete "$iface" 2>/dev/null
      fi
    done

    # Go xray-warp sidecar (ban xraywg cu)
    if [ -f /usr/local/bin/xray-warp ] || [ -f /etc/systemd/system/xray-warp.service ]; then
      echo "   [Cleanup] Dang go xray-warp sidecar..."
      rm -f /etc/systemd/system/xray-warp.service
      rm -f /usr/local/bin/xray-warp
      rm -f /etc/XrayR/warp-client.json
      rm -f /usr/local/bin/wgcf
      rm -f /etc/XrayR/wgcf-account.toml
      rm -f /etc/XrayR/wgcf-profile.conf
    fi

    # Go warp-go
    if [ -f /usr/local/bin/warp-go ] || [ -f /opt/warp-go/warp-go ]; then
      echo "   [Cleanup] Dang go warp-go..."
      rm -f /etc/systemd/system/warp-go.service
      rm -rf /opt/warp-go/
      rm -f /usr/local/bin/warp-go
    fi

    # Go wireproxy
    if [ -f /usr/local/bin/wireproxy ]; then
      echo "   [Cleanup] Dang go wireproxy..."
      rm -f /etc/systemd/system/wireproxy.service
      rm -f /usr/local/bin/wireproxy
    fi

    # Go wgcf config cu va script thua
    rm -f /etc/wireguard/wgcf.conf
    rm -f /etc/wireguard/wg0.conf
    rm -f /root/menu.sh /root/warp-go.sh

    # Fix config.yml: Xoa RouteConfigPath va OutboundConfigPath tro vao WARP
    #  (TRANH LOI: XrayR crash mat mang neu config.yml van tro vao file da bi xoa)
    if [ -f /etc/XrayR/config.yml ]; then
      sed -i 's|^RouteConfigPath:.*|RouteConfigPath: |' /etc/XrayR/config.yml 2>/dev/null
      sed -i 's|^OutboundConfigPath:.*|OutboundConfigPath: |' /etc/XrayR/config.yml 2>/dev/null
    fi
    rm -f /etc/XrayR/custom_route.json
    rm -f /etc/XrayR/custom_outbound.json

    # Xoa cronjob lien quan den warp cu
    (crontab -l 2>/dev/null | grep -v "warp-svc" | grep -v "warp-go" | grep -v "wireproxy") | crontab - 2>/dev/null

    systemctl daemon-reload
    echo "   [Cleanup] Don dep WARP/WireGuard cu hoan tat!"
    
    # 4.1 Fix DNS de khong bi sap mang khi cai WARP
    chattr -i /etc/resolv.conf 2>/dev/null
    rm -f /etc/resolv.conf
    cat > /etc/resolv.conf <<EOF
nameserver 8.8.8.8
nameserver 8.8.4.4
nameserver 1.1.1.1
EOF

    # 4.2 Cai dat WARP qua fscarmen script (Tu dong hoa 100%, khong can go tay)
    mkdir -p /etc/wireguard
    echo "E" > /etc/wireguard/language

    if [ "$warp_mode" == "c" ]; then
      echo "   Tien hanh go bo phien ban WARP/WireProxy cu (neu co) de cai moi..."
      wget -N https://gitlab.com/fscarmen/warp/-/raw/main/menu.sh
      printf "1\n" | bash menu.sh u >/dev/null 2>&1
      
      echo "   Tien hanh cai dat warp-cli (Tu dong chon Tieng Anh, Port 40000)..."
      printf "1\n40000\n\n" | bash menu.sh c
      
      if [ -n "$warp_plus_key" ]; then
        echo "   Dang add Key WARP+..."
        # Disconnect truoc khi doi key de tranh mat mang
        warp-cli --accept-tos disconnect >/dev/null 2>&1
        sleep 3
        
        # Doi key
        warp-cli --accept-tos set-license "$warp_plus_key" >/dev/null 2>&1 || \
        warp-cli --accept-tos registration license "$warp_plus_key" >/dev/null 2>&1 || \
        warp-cli --accept-tos account license "$warp_plus_key" >/dev/null 2>&1
        
        sleep 3
        warp-cli --accept-tos connect >/dev/null 2>&1
        sleep 5
        
        # Kiem tra SOCKS5 co thuc su hoat dong voi key WARP+ khong
        WARP_TEST=$(curl -s --max-time 10 -x socks5://127.0.0.1:40000 https://ifconfig.me 2>/dev/null)
        if [ -n "$WARP_TEST" ]; then
          echo "   Da add Key WARP+ thanh cong! IP WARP: $WARP_TEST"
        else
          echo "   CANH BAO: WARP+ khong hoat dong, dang quay lai ban Free..."
          warp-cli --accept-tos disconnect >/dev/null 2>&1
          sleep 2
          # Xoa key WARP+, quay ve Free
          warp-cli --accept-tos set-license "" >/dev/null 2>&1 || \
          warp-cli --accept-tos registration license "" >/dev/null 2>&1 || true
          sleep 2
          warp-cli --accept-tos connect >/dev/null 2>&1
          sleep 5
          echo "   Da quay lai WARP Free. Hay add Key WARP+ thu cong sau bang lenh:"
          echo "   warp-cli --accept-tos disconnect && sleep 3 && warp-cli --accept-tos set-license \"KEY\" && sleep 3 && warp-cli --accept-tos connect"
        fi
      fi

      # Cai dat cronjob tu dong restart warp-svc moi 1 tieng de chong nghen (i/o timeout)
      (crontab -l 2>/dev/null | grep -v "warp-svc"; echo "0 * * * * systemctl restart warp-svc") | crontab -
      echo "   Da cai dat Auto-Restart warp-svc moi 1 tieng de chong treo mang!"
    elif [ "$warp_mode" == "w" ]; then
      echo "   Dang cai dat WireProxy (Khoi chay truc tiep, khong bi treo)..."
      export DEBIAN_FRONTEND=noninteractive
      apt-get purge -y needrestart >/dev/null 2>&1 || true

      # 1. Tai binary WireProxy v1.1.3 (windtf) truc tiep
      echo "   Dang tai goi WireProxy v1.1.3..."
      local arch=$(uname -m)
      local wp_arch="amd64"
      [ "$arch" = "aarch64" ] || [ "$arch" = "arm64" ] && wp_arch="arm64"
      wget -qO /tmp/wp.tar.gz "https://github.com/windtf/wireproxy/releases/download/v1.1.3/wireproxy_linux_${wp_arch}.tar.gz" 2>/dev/null || \
      wget -qO /tmp/wp.tar.gz "https://gitlab.com/fscarmen/warp/-/raw/main/wireproxy/wireproxy_linux_${wp_arch}.tar.gz" 2>/dev/null
      if [ -s /tmp/wp.tar.gz ]; then
        tar -xzf /tmp/wp.tar.gz -C /tmp/ 2>/dev/null
        cp -f /tmp/wireproxy /usr/bin/wireproxy 2>/dev/null
        chmod +x /usr/bin/wireproxy 2>/dev/null
        rm -f /tmp/wp.tar.gz /tmp/wireproxy
      fi

      # 2. Dang ky tai khoan Cloudflare WARP chinh quy qua api.sh (chay non-interactive)
      echo "   Dang dang ky tai khoan Cloudflare WARP chinh quy..."
      mkdir -p /etc/wireguard
      rm -f /etc/wireguard/warp-account.conf
      bash <(curl -sSL --connect-timeout 8 --max-time 15 "https://gitlab.com/fscarmen/warp/-/raw/main/api.sh") -r -f /etc/wireguard/warp-account.conf >/dev/null 2>&1

      # Trich xuat PrivateKey va IPv6 tu warp-account.conf
      local warp_priv=""
      local warp_ipv6=""
      if [ -s /etc/wireguard/warp-account.conf ]; then
        warp_priv=$(awk -F'"' '/"private_key"/ {print $4; exit}' /etc/wireguard/warp-account.conf)
        warp_ipv6=$(awk -F'"' '/"v6"[[:space:]]*:/ && $4 !~ /^\[/ {print $4; exit}' /etc/wireguard/warp-account.conf)
      fi

      # Fallback neu api.sh chua tra ve (dung wgcf dang ky)
      if [ -z "$warp_priv" ] || [ -z "$warp_ipv6" ]; then
        echo "   (Fallback) Dang dang ky qua wgcf..."
        local wgcf_arch="amd64"
        [ "$arch" = "aarch64" ] || [ "$arch" = "arm64" ] && wgcf_arch="arm64"
        wget -qO /usr/local/bin/wgcf "https://github.com/ViRb3/wgcf/releases/download/v2.2.22/wgcf_2.2.22_linux_${wgcf_arch}" 2>/dev/null
        chmod +x /usr/local/bin/wgcf 2>/dev/null
        if [ -x /usr/local/bin/wgcf ]; then
          mkdir -p /tmp/wgcf_reg && cd /tmp/wgcf_reg
          /usr/local/bin/wgcf register --accept-tos >/dev/null 2>&1
          /usr/local/bin/wgcf generate >/dev/null 2>&1
          if [ -s wgcf-profile.conf ]; then
            warp_priv=$(grep -i "PrivateKey" wgcf-profile.conf | head -n 1 | awk '{print $3}' | tr -d '\r\n')
            warp_ipv6=$(grep -i "Address" wgcf-profile.conf | grep ":" | head -n 1 | awk '{print $3}' | cut -d'/' -f1 | tr -d '\r\n')
          fi
          cd /root && rm -rf /tmp/wgcf_reg
        fi
      fi

      # 3. Tao file cau hinh /etc/wireguard/proxy.conf
      echo "   Dang tao cau hinh /etc/wireguard/proxy.conf (SOCKS5 127.0.0.1:40000)..."
      cat > /etc/wireguard/proxy.conf <<WPEOF
[Interface]
Address = 172.16.0.2/32, ${warp_ipv6}/128
MTU = 1280
PrivateKey = ${warp_priv}
DNS = 1.1.1.1, 8.8.8.8, 8.8.4.4

[Peer]
PublicKey = bmXOC+F1FxEMF9dyiK2H5/1SUtzH0JuVo51h2wPfgyo=
AllowedIPs = 0.0.0.0/0, ::/0
Endpoint = 162.159.192.1:500
PersistentKeepalive = 25

[Socks5]
BindAddress = 127.0.0.1:40000
WPEOF

      # 4. Tao systemd service cho wireproxy
      cat > /lib/systemd/system/wireproxy.service <<WPEOF
[Unit]
Description=WireProxy for WARP
After=network.target
Documentation=https://github.com/windtf/wireproxy

[Service]
Type=simple
ExecStart=/usr/bin/wireproxy -c /etc/wireguard/proxy.conf
Restart=always
RestartSec=3s
LimitNOFILE=65535

[Install]
WantedBy=multi-user.target
WPEOF

      # 5. Cai dat phien ban menu.sh lam shortcut warp (warp y, warp n)
      wget -qO /etc/wireguard/menu.sh "https://gitlab.com/fscarmen/warp/-/raw/main/menu.sh" 2>/dev/null
      chmod +x /etc/wireguard/menu.sh 2>/dev/null
      ln -sf /etc/wireguard/menu.sh /usr/bin/warp 2>/dev/null
      echo "E" > /etc/wireguard/language

      # 6. Khoi dong dich vu wireproxy
      systemctl daemon-reload
      systemctl enable wireproxy >/dev/null 2>&1
      systemctl restart wireproxy >/dev/null 2>&1
      sleep 3

      # 7. Kiem tra ket noi SOCKS5 40000
      local test_ip=$(curl -s --socks5 127.0.0.1:40000 --max-time 5 https://api.ipify.org 2>/dev/null)
      if [ -n "$test_ip" ]; then
        echo "   Da khoi chay WireProxy thanh cong! IP WARP: $test_ip (Lenh 'warp y' san sang)"
      else
        echo "   WireProxy da duoc bat tren cong 40000 (Dang ket noi Cloudflare WARP...)"
      fi
    elif [ "$warp_mode" == "g" ]; then
      echo "   Tien hanh go bo phien ban WARP cu (neu co) de cai moi..."
      wget -N https://raw.githubusercontent.com/fscarmen/warp/main/warp-go.sh
      yes | bash warp-go.sh u >/dev/null 2>&1
      
      echo "   Tien hanh cai dat warp-go..."
      printf "1\n" | bash warp-go.sh
    fi
  fi

  # 3. Tu dong sinh cau hinh Outbound
  # Neu enable_warp=true, them Outbound SOCKS5. Neu false, bo qua SOCKS5.
  if [ "$enable_warp" = true ]; then
    cat > /etc/XrayR/custom_outbound.json <<EOF
[
  {
    "tag": "WARP",
    "protocol": "socks",
    "settings": {
      "servers": [
        {
          "address": "127.0.0.1",
          "port": 40000
        }
      ]
    }
  },
  {
    "protocol": "freedom",
    "tag": "direct"
  },
  {
    "protocol": "blackhole",
    "tag": "block"
  }
]
EOF
  else
    cat > /etc/XrayR/custom_outbound.json <<EOF
[
  {
    "protocol": "freedom",
    "tag": "direct"
  },
  {
    "protocol": "blackhole",
    "tag": "block"
  }
]
EOF
  fi

  # 3. Tu dong sinh cau hinh Route (Gom het vao WARP hoac Direct)
  # Khoa chet cong UDP 53 va 443 de chong DDoS DNS Amplification
  if [ "$enable_warp" = true ]; then
    TCP_OUT="WARP"
    if [ "$warp_udp" = true ]; then
      UDP_OUT="WARP"
    else
      UDP_OUT="direct"
    fi
  else
    TCP_OUT="direct"
    UDP_OUT="direct"
  fi

  cat > /etc/XrayR/custom_route.json <<EOF
{
  "domainStrategy": "AsIs",
  "rules": [
    {
      "type": "field",
      "outboundTag": "block",
      "ip": [
        "geoip:private"
      ]
    },
    {
      "type": "field",
      "outboundTag": "block",
      "protocol": [
        "bittorrent"
      ]
    },
    {
      "type": "field",
      "outboundTag": "block",
      "network": "udp",
      "port": "443"
    },
    {
      "type": "field",
      "outboundTag": "$UDP_OUT",
      "network": "udp"
    },
    {
      "type": "field",
      "outboundTag": "$TCP_OUT",
      "network": "tcp"
    }
  ]
}
EOF
  echo "   Da tao cau hinh custom_route.json va custom_outbound.json (Kem khien chong DDoS)"
}

function vmessx2(){
check_api_config
read -p " NODE ID 80 VMESS: " node_id1
node_id1=$(echo "$node_id1" | sed 's/[^0-9]//g')
  [ -z "${node_id1}" ] && node_id1=0

read -p " NODE ID 443 VMESS: " node_id2
node_id2=$(echo "$node_id2" | sed 's/[^0-9]//g')
  [ -z "${node_id2}" ] && node_id2=0

ask_cert_config
ask_warp
obtain_cert
run_install
install_warp
cd /etc/XrayR

cat >config.yml <<EOF
Log:
  Level: none
  AccessPath: 
  ErrorPath: 
DnsConfigPath: 
InboundConfigPath: 
RouteConfigPath: ${route_config_path}
OutboundConfigPath: ${outbound_config_path}
ConnectionConfig:
  Handshake: 4
  ConnIdle: 120
  UplinkOnly: 2
  DownlinkOnly: 4
  BufferSize: 32
Nodes:
  -
    PanelType: "NewV2board"
    ApiConfig:
      ApiHost: "${API_HOST}"
      ApiKey: "${API_KEY}"
      NodeID: $node_id1
      NodeType: V2ray
      Timeout: 30
      EnableVless: false
      EnableXTLS: false
      RuleListPath: 
    ControllerConfig:
      DisableSniffing: True
      ListenIP: 0.0.0.0 
      SendIP: 0.0.0.0 
      UpdatePeriodic: 60 
      EnableDNS: false 
      DNSType: AsIs 
      EnableProxyProtocol: false 
      EnableFallback: false 
      FallBackConfigs:  
        -
          SNI: 
          Path: 
          Dest: 80 
          ProxyProtocolVer: 0 
      CertConfig:
        CertMode: $cert_mode 
        CertDomain: "$cert_domain" 
        CertFile: $cert_file 
        KeyFile: $key_file
        Provider: alidns 
        Email: example@gmail.com
        DNSEnv: 
          ALICLOUD_ACCESS_KEY: aaa
          ALICLOUD_SECRET_KEY: bbb
  -
    PanelType: "NewV2board"
    ApiConfig:
      ApiHost: "${API_HOST}"
      ApiKey: "${API_KEY}"
      NodeID: $node_id2
      NodeType: V2ray
      Timeout: 30
      EnableVless: false
      EnableXTLS: false
      RuleListPath: 
    ControllerConfig:
      DisableSniffing: True
      ListenIP: 0.0.0.0 
      SendIP: 0.0.0.0 
      UpdatePeriodic: 60 
      EnableDNS: false 
      DNSType: AsIs 
      EnableProxyProtocol: false 
      EnableFallback: false 
      FallBackConfigs:  
        -
          SNI: 
          Path: 
          Dest: 80 
          ProxyProtocolVer: 0 
      CertConfig:
        CertMode: $cert_mode 
        CertDomain: "$cert_domain" 
        CertFile: $cert_file 
        KeyFile: $key_file
        Provider: alidns 
        Email: example@gmail.com
        DNSEnv: 
          ALICLOUD_ACCESS_KEY: aaa
          ALICLOUD_SECRET_KEY: bbb
EOF
cd /root && xrayr restart && clear && echo "   Cai Dat Hoan Tat!"
}

function vlessx2(){
check_api_config
read -p " NODE ID 80 VLESS: " node_id1
node_id1=$(echo "$node_id1" | sed 's/[^0-9]//g')
  [ -z "${node_id1}" ] && node_id1=0

read -p " NODE ID 443 VLESS: " node_id2
node_id2=$(echo "$node_id2" | sed 's/[^0-9]//g')
  [ -z "${node_id2}" ] && node_id2=0

ask_cert_config
ask_warp
obtain_cert
run_install
install_warp
cd /etc/XrayR

cat >config.yml <<EOF
Log:
  Level: none
  AccessPath: 
  ErrorPath: 
DnsConfigPath: 
InboundConfigPath: 
RouteConfigPath: ${route_config_path}
OutboundConfigPath: ${outbound_config_path}
ConnectionConfig:
  Handshake: 4
  ConnIdle: 120
  UplinkOnly: 2
  DownlinkOnly: 4
  BufferSize: 32
Nodes:
  -
    PanelType: "NewV2board"
    ApiConfig:
      ApiHost: "${API_HOST}"
      ApiKey: "${API_KEY}"
      NodeID: $node_id1
      NodeType: V2ray
      Timeout: 30
      EnableVless: true
      EnableXTLS: false
      RuleListPath: 
    ControllerConfig:
      DisableSniffing: True
      ListenIP: 0.0.0.0 
      SendIP: 0.0.0.0 
      UpdatePeriodic: 60 
      EnableDNS: false 
      DNSType: AsIs 
      EnableProxyProtocol: false 
      EnableFallback: false 
      FallBackConfigs:  
        -
          SNI: 
          Path: 
          Dest: 80 
          ProxyProtocolVer: 0 
      CertConfig:
        CertMode: $cert_mode 
        CertDomain: "$cert_domain" 
        CertFile: $cert_file 
        KeyFile: $key_file
        Provider: alidns 
        Email: example@gmail.com
        DNSEnv: 
          ALICLOUD_ACCESS_KEY: aaa
          ALICLOUD_SECRET_KEY: bbb
  -
    PanelType: "NewV2board"
    ApiConfig:
      ApiHost: "${API_HOST}"
      ApiKey: "${API_KEY}"
      NodeID: $node_id2
      NodeType: V2ray
      Timeout: 30
      EnableVless: true
      EnableXTLS: false
      RuleListPath: 
    ControllerConfig:
      DisableSniffing: True
      ListenIP: 0.0.0.0 
      SendIP: 0.0.0.0 
      UpdatePeriodic: 60 
      EnableDNS: false 
      DNSType: AsIs 
      EnableProxyProtocol: false 
      EnableFallback: false 
      FallBackConfigs:  
        -
          SNI: 
          Path: 
          Dest: 80 
          ProxyProtocolVer: 0 
      CertConfig:
        CertMode: $cert_mode 
        CertDomain: "$cert_domain" 
        CertFile: $cert_file 
        KeyFile: $key_file
        Provider: alidns 
        Email: example@gmail.com
        DNSEnv: 
          ALICLOUD_ACCESS_KEY: aaa
          ALICLOUD_SECRET_KEY: bbb
EOF
cd /root && xrayr restart && clear && echo "   Cai Dat Hoan Tat!"
}

function vmesstrojan(){
check_api_config
read -p " NODE ID 80 VMESS: " node_id1
node_id1=$(echo "$node_id1" | sed 's/[^0-9]//g')
  [ -z "${node_id1}" ] && node_id1=0

read -p " NODE ID 443 TROJAN: " node_id2
node_id2=$(echo "$node_id2" | sed 's/[^0-9]//g')
  [ -z "${node_id2}" ] && node_id2=0

ask_cert_config
ask_warp
obtain_cert
run_install
install_warp
cd /etc/XrayR

cat >config.yml <<EOF
Log:
  Level: none
  AccessPath: 
  ErrorPath: 
DnsConfigPath: 
InboundConfigPath: 
RouteConfigPath: ${route_config_path}
OutboundConfigPath: ${outbound_config_path}
ConnectionConfig:
  Handshake: 4
  ConnIdle: 120
  UplinkOnly: 2
  DownlinkOnly: 4
  BufferSize: 32
Nodes:
  -
    PanelType: "NewV2board"
    ApiConfig:
      ApiHost: "${API_HOST}"
      ApiKey: "${API_KEY}"
      NodeID: $node_id1
      NodeType: V2ray
      Timeout: 30
      EnableVless: false
      EnableXTLS: false
      RuleListPath: 
    ControllerConfig:
      DisableSniffing: True
      ListenIP: 0.0.0.0 
      SendIP: 0.0.0.0 
      UpdatePeriodic: 60 
      EnableDNS: false 
      DNSType: AsIs 
      EnableProxyProtocol: false 
      EnableFallback: false 
      FallBackConfigs:  
        -
          SNI: 
          Path: 
          Dest: 80 
          ProxyProtocolVer: 0 
      CertConfig:
        CertMode: $cert_mode 
        CertDomain: "$cert_domain" 
        CertFile: $cert_file 
        KeyFile: $key_file
        Provider: alidns 
        Email: example@gmail.com
        DNSEnv: 
          ALICLOUD_ACCESS_KEY: aaa
          ALICLOUD_SECRET_KEY: bbb
  -
    PanelType: "NewV2board"
    ApiConfig:
      ApiHost: "${API_HOST}"
      ApiKey: "${API_KEY}"
      NodeID: $node_id2
      NodeType: Trojan
      Timeout: 30
      EnableVless: false
      EnableXTLS: false
      RuleListPath: 
    ControllerConfig:
      DisableSniffing: True
      ListenIP: 0.0.0.0 
      SendIP: 0.0.0.0 
      UpdatePeriodic: 60 
      EnableDNS: false 
      DNSType: AsIs 
      EnableProxyProtocol: false 
      EnableFallback: false 
      FallBackConfigs:  
        -
          SNI: 
          Path: 
          Dest: 80 
          ProxyProtocolVer: 0 
      CertConfig:
        CertMode: $cert_mode 
        CertDomain: "$cert_domain" 
        CertFile: $cert_file 
        KeyFile: $key_file
        Provider: alidns 
        Email: example@gmail.com
        DNSEnv: 
          ALICLOUD_ACCESS_KEY: aaa
          ALICLOUD_SECRET_KEY: bbb
EOF
cd /root && xrayr restart && clear && echo "   Cai Dat Hoan Tat!"
}

function vlesstrojan(){
check_api_config
read -p " NODE ID 80 VLESS: " node_id1
node_id1=$(echo "$node_id1" | sed 's/[^0-9]//g')
  [ -z "${node_id1}" ] && node_id1=0

read -p " NODE ID 443 TROJAN: " node_id2
node_id2=$(echo "$node_id2" | sed 's/[^0-9]//g')
  [ -z "${node_id2}" ] && node_id2=0

ask_cert_config
ask_warp
obtain_cert
run_install
install_warp
cd /etc/XrayR

cat >config.yml <<EOF
Log:
  Level: none
  AccessPath: 
  ErrorPath: 
DnsConfigPath: 
InboundConfigPath: 
RouteConfigPath: ${route_config_path}
OutboundConfigPath: ${outbound_config_path}
ConnectionConfig:
  Handshake: 4
  ConnIdle: 120
  UplinkOnly: 2
  DownlinkOnly: 4
  BufferSize: 32
Nodes:
  -
    PanelType: "NewV2board"
    ApiConfig:
      ApiHost: "${API_HOST}"
      ApiKey: "${API_KEY}"
      NodeID: $node_id1
      NodeType: V2ray
      Timeout: 30
      EnableVless: true
      EnableXTLS: false
      RuleListPath: 
    ControllerConfig:
      DisableSniffing: True
      ListenIP: 0.0.0.0 
      SendIP: 0.0.0.0 
      UpdatePeriodic: 60 
      EnableDNS: false 
      DNSType: AsIs 
      EnableProxyProtocol: false 
      EnableFallback: false 
      FallBackConfigs:  
        -
          SNI: 
          Path: 
          Dest: 80 
          ProxyProtocolVer: 0 
      CertConfig:
        CertMode: $cert_mode 
        CertDomain: "$cert_domain" 
        CertFile: $cert_file 
        KeyFile: $key_file
        Provider: alidns 
        Email: example@gmail.com
        DNSEnv: 
          ALICLOUD_ACCESS_KEY: aaa
          ALICLOUD_SECRET_KEY: bbb
  -
    PanelType: "NewV2board"
    ApiConfig:
      ApiHost: "${API_HOST}"
      ApiKey: "${API_KEY}"
      NodeID: $node_id2
      NodeType: Trojan
      Timeout: 30
      EnableVless: false
      EnableXTLS: false
      RuleListPath: 
    ControllerConfig:
      DisableSniffing: True
      ListenIP: 0.0.0.0 
      SendIP: 0.0.0.0 
      UpdatePeriodic: 60 
      EnableDNS: false 
      DNSType: AsIs 
      EnableProxyProtocol: false 
      EnableFallback: false 
      FallBackConfigs:  
        -
          SNI: 
          Path: 
          Dest: 80 
          ProxyProtocolVer: 0 
      CertConfig:
        CertMode: $cert_mode 
        CertDomain: "$cert_domain" 
        CertFile: $cert_file 
        KeyFile: $key_file
        Provider: alidns 
        Email: example@gmail.com
        DNSEnv: 
          ALICLOUD_ACCESS_KEY: aaa
          ALICLOUD_SECRET_KEY: bbb
EOF
cd /root && xrayr restart && clear && echo "   Cai Dat Hoan Tat!"
}
function vmess(){
check_api_config
read -p " NODE ID VMESS: " node_id1
node_id1=$(echo "$node_id1" | sed 's/[^0-9]//g')
  [ -z "${node_id1}" ] && node_id1=0

ask_cert_config
ask_warp
obtain_cert
run_install
install_warp
cd /etc/XrayR

cat >config.yml <<EOF
Log:
  Level: none
  AccessPath: 
  ErrorPath: 
DnsConfigPath: 
InboundConfigPath: 
RouteConfigPath: ${route_config_path}
OutboundConfigPath: ${outbound_config_path}
ConnectionConfig:
  Handshake: 4
  ConnIdle: 120
  UplinkOnly: 2
  DownlinkOnly: 4
  BufferSize: 32
Nodes:
  -
    PanelType: "NewV2board"
    ApiConfig:
      ApiHost: "${API_HOST}"
      ApiKey: "${API_KEY}"
      NodeID: $node_id1
      NodeType: V2ray
      Timeout: 30
      EnableVless: false
      EnableXTLS: false
      RuleListPath: 
    ControllerConfig:
      DisableSniffing: True
      ListenIP: 0.0.0.0 
      SendIP: 0.0.0.0 
      UpdatePeriodic: 60 
      EnableDNS: false 
      DNSType: AsIs 
      EnableProxyProtocol: false 
      EnableFallback: false 
      FallBackConfigs:  
        -
          SNI: 
          Path: 
          Dest: 80 
          ProxyProtocolVer: 0 
      CertConfig:
        CertMode: $cert_mode 
        CertDomain: "$cert_domain" 
        CertFile: $cert_file 
        KeyFile: $key_file
        Provider: alidns 
        Email: example@gmail.com
        DNSEnv: 
          ALICLOUD_ACCESS_KEY: aaa
          ALICLOUD_SECRET_KEY: bbb
EOF
cd /root && xrayr restart && clear && echo "   Cai Dat Hoan Tat!"
}
function vless(){
check_api_config
read -p " NODE ID VLESS: " node_id1
node_id1=$(echo "$node_id1" | sed 's/[^0-9]//g')
  [ -z "${node_id1}" ] && node_id1=0

ask_cert_config
ask_warp
obtain_cert
run_install
install_warp
cd /etc/XrayR

cat >config.yml <<EOF
Log:
  Level: none
  AccessPath: 
  ErrorPath: 
DnsConfigPath: 
InboundConfigPath: 
RouteConfigPath: ${route_config_path}
OutboundConfigPath: ${outbound_config_path}
ConnectionConfig:
  Handshake: 4
  ConnIdle: 120
  UplinkOnly: 2
  DownlinkOnly: 4
  BufferSize: 32
Nodes:
  -
    PanelType: "NewV2board"
    ApiConfig:
      ApiHost: "${API_HOST}"
      ApiKey: "${API_KEY}"
      NodeID: $node_id1
      NodeType: V2ray
      Timeout: 30
      EnableVless: true
      EnableXTLS: false
      RuleListPath: 
    ControllerConfig:
      DisableSniffing: True
      ListenIP: 0.0.0.0 
      SendIP: 0.0.0.0 
      UpdatePeriodic: 60 
      EnableDNS: false 
      DNSType: AsIs 
      EnableProxyProtocol: false 
      EnableFallback: false 
      FallBackConfigs:  
        -
          SNI: 
          Path: 
          Dest: 80 
          ProxyProtocolVer: 0 
      CertConfig:
        CertMode: $cert_mode 
        CertDomain: "$cert_domain" 
        CertFile: $cert_file 
        KeyFile: $key_file
        Provider: alidns 
        Email: example@gmail.com
        DNSEnv: 
          ALICLOUD_ACCESS_KEY: aaa
          ALICLOUD_SECRET_KEY: bbb
EOF
cd /root && xrayr restart && clear && echo "   Cai Dat Hoan Tat!"
}
function trojan(){
check_api_config
read -p " NODE ID TROJAN: " node_id1
node_id1=$(echo "$node_id1" | sed 's/[^0-9]//g')
  [ -z "${node_id1}" ] && node_id1=0

ask_cert_config
ask_warp
obtain_cert
run_install
install_warp
cd /etc/XrayR

cat >config.yml <<EOF
Log:
  Level: none
  AccessPath: 
  ErrorPath: 
DnsConfigPath: 
InboundConfigPath: 
RouteConfigPath: ${route_config_path}
OutboundConfigPath: ${outbound_config_path}
ConnectionConfig:
  Handshake: 4
  ConnIdle: 120
  UplinkOnly: 2
  DownlinkOnly: 4
  BufferSize: 32
Nodes:
  -
    PanelType: "NewV2board"
    ApiConfig:
      ApiHost: "${API_HOST}"
      ApiKey: "${API_KEY}"
      NodeID: $node_id1
      NodeType: Trojan
      Timeout: 30
      EnableVless: false
      EnableXTLS: false
      RuleListPath: 
    ControllerConfig:
      DisableSniffing: True
      ListenIP: 0.0.0.0 
      SendIP: 0.0.0.0 
      UpdatePeriodic: 60 
      EnableDNS: false 
      DNSType: AsIs 
      EnableProxyProtocol: false 
      EnableFallback: false 
      FallBackConfigs:  
        -
          SNI: 
          Path: 
          Dest: 80 
          ProxyProtocolVer: 0 
      CertConfig:
        CertMode: $cert_mode 
        CertDomain: "$cert_domain" 
        CertFile: $cert_file 
        KeyFile: $key_file
        Provider: alidns 
        Email: example@gmail.com
        DNSEnv: 
          ALICLOUD_ACCESS_KEY: aaa
          ALICLOUD_SECRET_KEY: bbb
EOF
cd /root && xrayr restart && clear && echo "   Cai Dat Hoan Tat!"
}
function show_current_nodes(){
    local cfg="/etc/XrayR/config.yml"
    if [[ ! -f "$cfg" ]]; then
        echo "   [!] Chua tim thay file cau hinh $cfg."
        return 1
    fi
    echo ""
    echo "   ================ DANH SACH NODE HIEN CO ================"
    awk '
        /^Nodes:/ { in_nodes=1; next }
        in_nodes && /^[^[:space:]#]/ { in_nodes=0 }
        in_nodes {
            if ($0 ~ /^[[:space:]]{0,4}-[[:space:]]*(PanelType:.*)?$/) {
                if (idx > 0) {
                    proto = ntype
                    if (ntype == "V2ray" && tolower(vless) == "true") proto = "VLESS"
                    else if (ntype == "V2ray") proto = "VMess"
                    printf "   [%d] NodeID: %-5s | Loai: %-11s | SSL: %-6s | Domain: %-22s | Panel: %s\n", idx, nid, proto, cmode, cdom, host
                }
                idx++; nid="?"; ntype="?"; vless="false"; host="?"; cmode="none"; cdom="-"
            }
            if (idx > 0) {
                if ($0 ~ /^[[:space:]]+NodeID:/) { sub(/.*NodeID:[[:space:]]*/, ""); sub(/[[:space:]#].*/, ""); gsub(/[\x27"]/, ""); nid=$0 }
                else if ($0 ~ /^[[:space:]]+NodeType:/) { sub(/.*NodeType:[[:space:]]*/, ""); sub(/[[:space:]#].*/, ""); gsub(/[\x27"]/, ""); ntype=$0 }
                else if ($0 ~ /^[[:space:]]+EnableVless:/) { sub(/.*EnableVless:[[:space:]]*/, ""); sub(/[[:space:]#].*/, ""); gsub(/[\x27"]/, ""); vless=$0 }
                else if ($0 ~ /^[[:space:]]+ApiHost:/) { sub(/.*ApiHost:[[:space:]]*/, ""); sub(/[[:space:]#].*/, ""); gsub(/[\x27"]/, ""); host=$0 }
                else if ($0 ~ /^[[:space:]]+CertMode:/) { sub(/.*CertMode:[[:space:]]*/, ""); sub(/[[:space:]#].*/, ""); gsub(/[\x27"]/, ""); cmode=$0 }
                else if ($0 ~ /^[[:space:]]+CertDomain:/) { sub(/.*CertDomain:[[:space:]]*/, ""); sub(/[[:space:]#].*/, ""); gsub(/[\x27"]/, ""); cdom=$0 }
            }
        }
        END {
            if (idx > 0) {
                proto = ntype
                if (ntype == "V2ray" && tolower(vless) == "true") proto = "VLESS"
                else if (ntype == "V2ray") proto = "VMess"
                printf "   [%d] NodeID: %-5s | Loai: %-11s | SSL: %-6s | Domain: %-22s | Panel: %s\n", idx, nid, proto, cmode, cdom, host
            } else {
                print "   (Chua co Node nao trong config.yml)"
            }
        }
    ' "$cfg"
    echo "   ========================================================"
}

function add_extra_node(){
    local cfg="/etc/XrayR/config.yml"
    echo ""
    echo "   ========================================================"
    echo "     CAI DAT THEM NODE MOI (NHIEU NODE / NHIEU CONG)      "
    echo "   ========================================================"
    echo "   Luu y: Cong (Port) cua moi Node duoc cau hinh tren Panel V2Board."
    echo "   Dam bao cac Node tren cung 1 VPS dung cong khac nhau de tranh trung port."

    if [[ ! -f /usr/local/XrayR/XrayR ]] || [[ ! -f "$cfg" ]]; then
        echo ""
        echo "   [!] Chua thay XrayR hoac $cfg tren VPS nay."
        read -p "   Ban co muon cai dat XrayR Core v0.9.82-VN va tao config moi khong? [y/N]: " init_ans
        if [[ "$init_ans" =~ ^[yY]$ ]]; then
            run_install
            mkdir -p /etc/XrayR
            if [[ ! -f "$cfg" ]]; then
                cat > "$cfg" <<'INITEOF'
Log:
  Level: none
  AccessPath: 
  ErrorPath: 
DnsConfigPath: 
InboundConfigPath: 
RouteConfigPath: 
OutboundConfigPath: 
ConnectionConfig:
  Handshake: 4
  ConnIdle: 120
  UplinkOnly: 2
  DownlinkOnly: 4
  BufferSize: 32
Nodes:
INITEOF
            fi
        else
            echo "   Da huy."
            return 1
        fi
    fi

    # Đọc mặc định ApiHost / ApiKey từ config hiện tại nếu chưa truyền qua tham số
    local def_host="$API_HOST"
    local def_key="$API_KEY"
    if [[ -z "$def_host" ]]; then
        def_host=$(grep -m1 -E '^[[:space:]]+ApiHost:' "$cfg" | sed -E 's/.*ApiHost:[[:space:]]*//; s/[[:space:]#].*//; s/["\x27]//g')
    fi
    if [[ -z "$def_key" ]]; then
        def_key=$(grep -m1 -E '^[[:space:]]+ApiKey:' "$cfg" | sed -E 's/.*ApiKey:[[:space:]]*//; s/[[:space:]#].*//; s/["\x27]//g')
    fi

    while true; do
        show_current_nodes
        echo ""

        local new_host=""
        local new_key=""
        if [[ -n "$def_host" ]]; then
            read -p "   Domain Web Panel [Mac dinh: ${def_host}]: " new_host
            new_host=${new_host:-$def_host}
        else
            read -p "   Domain Web Panel (VD: https://phuonglien4g.com): " new_host
        fi
        new_host=$(echo "$new_host" | sed 's:/*$::')
        if [[ -z "$new_host" ]]; then
            echo "   [LOI] Domain Web Panel khong duoc de trong!"
            return 1
        fi

        if [[ -n "$def_key" ]]; then
            read -p "   Server Token / ApiKey [Enter de dung lai Key cu]: " new_key
            new_key=${new_key:-$def_key}
        else
            read -p "   Server Token / ApiKey: " new_key
        fi
        if [[ -z "$new_key" ]]; then
            echo "   [LOI] ApiKey khong duoc de trong!"
            return 1
        fi
        def_host="$new_host"
        def_key="$new_key"

        echo ""
        echo "   Chon giao thuc (NodeType) cho Node moi:"
        echo "   1. VLESS (V2ray + EnableVless: true)"
        echo "   2. VMESS (V2ray + EnableVless: false)"
        echo "   3. TROJAN"
        echo "   4. VLESS + XTLS / REALITY (xtls-rprx-vision)"
        echo "   5. SHADOWSOCKS"
        read -p "   Chon [1-5] (mac dinh 1): " p_choice
        p_choice=$(echo "$p_choice" | sed 's/[^1-5]//g')
        p_choice=${p_choice:-1}

        local node_type="V2ray"
        local enable_vless="true"
        local vless_flow=""
        local enable_xtls="false"
        case "$p_choice" in
            1) node_type="V2ray"; enable_vless="true"; vless_flow=""; enable_xtls="false" ;;
            2) node_type="V2ray"; enable_vless="false"; vless_flow=""; enable_xtls="false" ;;
            3) node_type="Trojan"; enable_vless="false"; vless_flow=""; enable_xtls="false" ;;
            4) node_type="V2ray"; enable_vless="true"; vless_flow="xtls-rprx-vision"; enable_xtls="true" ;;
            5) node_type="Shadowsocks"; enable_vless="false"; vless_flow=""; enable_xtls="false" ;;
        esac

        echo ""
        read -p "   Nhap NodeID (nhap nhieu NodeID cach nhau bang dau phay, VD: 15 hoac 15,16,17): " raw_nids
        raw_nids=$(echo "$raw_nids" | tr -d ' ')
        if [[ -z "$raw_nids" ]]; then
            echo "   [LOI] NodeID khong duoc de trong!"
            return 1
        fi

        echo ""
        echo "   Chon che do chung chi SSL / TLS cho Node moi:"
        echo "   1. Khong dung SSL (CertMode: none - cong 80 / WS khong TLS / REALITY)"
        echo "   2. File chung chi vn.speed4g.me co san (/etc/XrayR/speed4g.crt)"
        echo "   3. HTTP - Tu xin chung chi Lets Encrypt qua acme.sh (cho domain rieng)"
        echo "   4. File chung chi rieng (tu nhap duong dan .crt va .key)"
        local def_ssl="1"
        [[ "$node_type" == "Trojan" ]] && def_ssl="2"
        read -p "   Chon [1-4] (mac dinh ${def_ssl}): " ssl_opt
        ssl_opt=$(echo "$ssl_opt" | sed 's/[^1-4]//g')
        ssl_opt=${ssl_opt:-$def_ssl}

        cert_mode="none"
        cert_domain="example.com"
        cert_file="/etc/XrayR/cert/node1.test.com.cert"
        key_file="/etc/XrayR/cert/node1.test.com.key"

        case "$ssl_opt" in
            1)
                cert_mode="none"
                cert_domain="example.com"
                ;;
            2)
                cert_mode="file"
                cert_domain="vn.speed4g.me"
                cert_file="/etc/XrayR/speed4g.crt"
                key_file="/etc/XrayR/speed4g.key"
                if [[ ! -f "$cert_file" ]] || [[ ! -f "$key_file" ]]; then
                    install_speed4g_cert
                fi
                ;;
            3)
                read -p "   Nhap ten mien can xin chung chi SSL: " cert_domain
                cert_domain=$(echo "$cert_domain" | sed 's/[^a-zA-Z0-9._-]//g')
                [ -z "${cert_domain}" ] && cert_domain="example.com"
                cert_mode="http"
                cert_file="/etc/XrayR/cert/${cert_domain}.cert"
                key_file="/etc/XrayR/cert/${cert_domain}.key"
                obtain_cert
                ;;
            4)
                cert_mode="file"
                read -p "   Nhap CertDomain (VD: vn1.domain.com): " cert_domain
                cert_domain=$(echo "$cert_domain" | sed 's/[^a-zA-Z0-9._-]//g')
                cert_domain=${cert_domain:-example.com}
                read -p "   Duong dan CertFile [/etc/XrayR/cert/${cert_domain}.cert]: " cert_file
                cert_file=${cert_file:-/etc/XrayR/cert/${cert_domain}.cert}
                read -p "   Duong dan KeyFile [/etc/XrayR/cert/${cert_domain}.key]: " key_file
                key_file=${key_file:-/etc/XrayR/cert/${cert_domain}.key}
                ;;
        esac

        echo ""
        read -p "   Mo cong firewall UFW (VD: 8443 hoac 2053,2083 - Enter de bo qua): " open_ports

        # Sao lưu trước khi ghi
        cp -f "$cfg" "${cfg}.bak" 2>/dev/null
        cp -f "$cfg" "${cfg}.bak_$(date +%Y%m%d%H%M%S)" 2>/dev/null

        if ! grep -q '^Nodes:' "$cfg"; then
            printf "\nNodes:\n" >> "$cfg"
        fi

        local added_count=0
        IFS=',' read -ra nid_arr <<< "$raw_nids"
        for nid in "${nid_arr[@]}"; do
            nid=$(echo "$nid" | sed 's/[^0-9]//g')
            if [[ -z "$nid" ]]; then
                continue
            fi
            cat >> "$cfg" <<EOF
  -
    PanelType: "NewV2board"
    ApiConfig:
      ApiHost: "${new_host}"
      ApiKey: "${new_key}"
      NodeID: ${nid}
      NodeType: ${node_type}
      Timeout: 30
      EnableVless: ${enable_vless}
      VlessFlow: "${vless_flow}"
      EnableXTLS: ${enable_xtls}
      RuleListPath: 
    ControllerConfig:
      DisableSniffing: True
      ListenIP: 0.0.0.0
      SendIP: 0.0.0.0
      UpdatePeriodic: 60
      EnableDNS: false
      DNSType: AsIs
      EnableProxyProtocol: false
      EnableFallback: false
      FallBackConfigs:
        -
          SNI: 
          Path: 
          Dest: 80
          ProxyProtocolVer: 0
      CertConfig:
        CertMode: ${cert_mode}
        CertDomain: "${cert_domain}"
        CertFile: ${cert_file}
        KeyFile: ${key_file}
        Provider: alidns
        Email: example@gmail.com
        DNSEnv:
          ALICLOUD_ACCESS_KEY: aaa
          ALICLOUD_SECRET_KEY: bbb
EOF
            added_count=$((added_count + 1))
            echo "   [OK] Da them NodeID ${nid} (${node_type}, EnableVless=${enable_vless}, SSL=${cert_mode})"
        done

        if [[ $added_count -eq 0 ]]; then
            echo "   [LOI] Khong co NodeID hop le nao duoc them!"
            return 1
        fi

        # Mở port UFW nếu có
        if [[ -n "$open_ports" ]] && command -v ufw >/dev/null 2>&1; then
            IFS=',' read -ra port_arr <<< "$(echo "$open_ports" | tr -d ' ')"
            for p in "${port_arr[@]}"; do
                p=$(echo "$p" | sed 's/[^0-9]//g')
                if [[ -n "$p" ]]; then
                    ufw allow "${p}/tcp" >/dev/null 2>&1
                    ufw allow "${p}/udp" >/dev/null 2>&1
                    echo "   [UFW] Da mo cong ${p} (TCP/UDP)"
                fi
            done
        fi

        echo "   Dang khoi dong lai XrayR..."
        systemctl restart XrayR 2>/dev/null || xrayr restart 2>/dev/null
        sleep 2
        if systemctl is-active --quiet XrayR; then
            echo "   [THANH CONG] XrayR dang chay on dinh voi ${added_count} Node moi!"
            show_current_nodes
        else
            echo "   [CANH BAO] XrayR khoi dong THAT BAI sau khi them Node!"
            echo "   Kiem tra log bang lenh: journalctl -u XrayR -n 30 --no-pager"
            read -p "   Ban co muon khoi phuc lai config.yml cu ngay khong? [Y/n]: " rb_ans
            if [[ ! "$rb_ans" =~ ^[nN]$ ]]; then
                cp -f "${cfg}.bak" "$cfg"
                systemctl restart XrayR 2>/dev/null
                echo "   Da khoi phuc config.yml cu va khoi dong lai XrayR."
            fi
        fi

        echo ""
        read -p "   Ban co muon them tiep Node khac nua khong? [y/N]: " more_ans
        if [[ ! "$more_ans" =~ ^[yY]$ ]]; then
            break
        fi
    done
}

function delete_existing_node(){
    local cfg="/etc/XrayR/config.yml"
    show_current_nodes || return 1
    local total
    total=$(awk '
        /^Nodes:/ { in_nodes=1; next }
        in_nodes && /^[^[:space:]#]/ { in_nodes=0 }
        in_nodes && /^[[:space:]]{0,4}-[[:space:]]*(PanelType:.*)?$/ { c++ }
        END { print c+0 }
    ' "$cfg")
    if [[ "$total" -le 0 ]]; then
        return 0
    fi
    echo ""
    read -p "   Nhap STT Node muon xoa [1-${total}] (0 de huy): " del_idx
    del_idx=$(echo "$del_idx" | sed 's/[^0-9]//g')
    if [[ -z "$del_idx" ]] || [[ "$del_idx" -eq 0 ]]; then
        echo "   Da huy."
        return 0
    fi
    if [[ "$del_idx" -lt 1 ]] || [[ "$del_idx" -gt "$total" ]]; then
        echo "   [LOI] STT khong hop le!"
        return 1
    fi
    read -p "   Xac nhan xoa Node so [${del_idx}]? [y/N]: " cf_del
    if [[ ! "$cf_del" =~ ^[yY]$ ]]; then
        echo "   Da huy."
        return 0
    fi
    cp -f "$cfg" "${cfg}.bak" 2>/dev/null
    cp -f "$cfg" "${cfg}.bak_$(date +%Y%m%d%H%M%S)" 2>/dev/null
    local tmp_cfg="${cfg}.tmp.$$"
    awk -v target="$del_idx" '
        /^Nodes:/ { in_nodes=1; print; next }
        in_nodes && /^[^[:space:]#]/ { in_nodes=0; skipping=0 }
        in_nodes && /^[[:space:]]{0,4}-[[:space:]]*(PanelType:.*)?$/ {
            idx++
            skipping = (idx == target)
        }
        !skipping { print }
    ' "$cfg" > "$tmp_cfg"
    if [[ -s "$tmp_cfg" ]]; then
        mv -f "$tmp_cfg" "$cfg"
        systemctl restart XrayR 2>/dev/null
        sleep 2
        if systemctl is-active --quiet XrayR; then
            echo "   [OK] Da xoa Node [${del_idx}] va khoi dong lai XrayR thanh cong!"
            show_current_nodes
        else
            echo "   [CANH BAO] XrayR khong khoi dong duoc! Dang khoi phuc config.yml cu..."
            cp -f "${cfg}.bak" "$cfg"
            systemctl restart XrayR 2>/dev/null
        fi
    else
        rm -f "$tmp_cfg"
        echo "   [LOI] Khong the xu ly file cau hinh!"
    fi
}

function start_menu(){
    clear
    echo "  He Thong Cai Dat Nhanh May Chu:"
    echo "   1. 80 VMESS + 443 VMESS"
    echo "   2. 80 VLESS + 443 VLESS"
    echo "   3. 80 VMESS + 443 TROJAN"
    echo "   4. 80 VLESS + 443 TROJAN"
    echo "   5. 80 VMESS OR 443 VMESS"
    echo "   6. 80 VLESS OR 443 VLESS"
    echo "   7. 443 TROJAN"
    echo "   8. THEM NODE MOI (Cai them nhieu Node / nhieu cong vao VPS dang chay)"
    echo "   9. XEM / XOA NODE TRONG CONFIG.YML"
    read -p "Vui Long Chon: " numrun
    numrun=$(echo "$numrun" | sed 's/[^0-9]//g')
    case "$numrun" in
        1 )
           vmessx2
	    ;;
        2 )
           vlessx2
        ;;
        3 )
           vmesstrojan
        ;;
        4 )
           vlesstrojan
        ;;
        5 )
           vmess
        ;;
        6 )
           vless
        ;;
        7 )
           trojan
        ;;
        8 )
           add_extra_node
        ;;
        9 )
           delete_existing_node
        ;;
        * )
           echo "   Nhap Sai !"
        ;;
    esac
}
start_menu "first"
