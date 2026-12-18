# Source this file in zsh, then run bark to list local network devices.
bark() {
  local iface gw ip subnet host name mac

  iface=$(route -n get default 2>/dev/null | awk '/interface:/{print $2}')
  gw=$(route -n get default 2>/dev/null | awk '/gateway:/{print $2}')
  ip=$(ipconfig getifaddr "$iface") || return 1
  subnet="${ip%.*}.0/24"

  echo "Scanning $subnet on $iface (gateway $gw)..."
  sudo nmap -sn -PR "$subnet" >/dev/null || return 1

  arp -a -i "$iface" | grep -v incomplete | awk -F'[()]' '{print $2}' \
    | grep -Ev '\.0$|\.255$|^22[4-9]\.|^23[0-9]\.|^255\.' | sort -t. -k4 -n \
    | while read -r host; do
        name=$(dig +short +time=1 +tries=1 -x "$host" @224.0.0.251 -p 5353 2>/dev/null | grep -v '^;' | head -1)
        [[ -z "$name" ]] && name=$(dig +short +time=1 +tries=1 -x "$host" @"$gw" 2>/dev/null | grep -v '^;' | head -1)
        mac=$(arp -n "$host" | awk '{print $4}')
        printf "%-16s %-18s %s\n" "$host" "$mac" "${name%.}"
      done
}
