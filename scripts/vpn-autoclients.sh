#!/bin/sh
# Keep sing-box selected clients in sync with all LAN devices.
# Active only while /jffs/configs/vpn-all-devices exists.
[ -f /jffs/configs/vpn-all-devices ] || exit 0
PATH=/opt/bin:/opt/sbin:/usr/sbin:/usr/bin:/sbin:/bin
SETTINGS=/jffs/addons/custom_settings.txt
LEASES=/var/lib/misc/dnsmasq.leases
ARP=/proc/net/arp
SB=/jffs/addons/singbox/singbox.sh
[ -f "$SETTINGS" ] || exit 0
[ -f "$LEASES" ] || exit 0
[ -x "$SB" ] || exit 0
# Combine DHCP leases and complete ARP entries for the main LAN, then sort for a stable string.
new=$({
  awk 'NF>=3 {print tolower($2); print $3}' "$LEASES"
  [ -f "$ARP" ] && awk 'NR>1 && $1 ~ /^192\.168\.73\./ && $3 == "0x2" {print tolower($4); print $1}' "$ARP"
} | sort -u | awk 'BEGIN{first=1} {if(first) first=0; else printf ","; printf "%s", $0} END{print ""}')
[ -n "$new" ] || exit 0
cur=$(sed -n 's/^singbox_clients //p' "$SETTINGS" | head -n 1)
[ "$new" = "$cur" ] && exit 0
tmp="$SETTINGS.vpn.$$"
awk -v n="$new" '
  BEGIN { done=0 }
  $1 == "singbox_clients" { print "singbox_clients " n; done=1; next }
  { print }
  END { if (!done) print "singbox_clients " n }
' "$SETTINGS" > "$tmp" || { rm -f "$tmp"; exit 1; }
chmod 0644 "$tmp"
mv "$tmp" "$SETTINGS" || { rm -f "$tmp"; exit 1; }
# Apply only if the plugin is enabled.
if [ "$(sed -n 's/^singbox_enable //p' "$SETTINGS" | head -n 1)" = 1 ]; then
  "$SB" restart >/dev/null 2>&1
fi
exit 0
