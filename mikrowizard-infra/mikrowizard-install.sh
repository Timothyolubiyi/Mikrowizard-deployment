/ip firewall nat
add chain=srcnat action=masquerade out-interface=ether1

/ip firewall filter
add chain=input action=accept connection-state=established,related
add chain=input action=drop connection-state=invalid
add chain=input action=accept protocol=tcp dst-port=22,80,443
add chain=input action=drop in-interface=ether1

/ip address
add address=192.168.1.1/24 interface=bridge

/ip dhcp-server
add name=dhcp1 interface=bridge address-pool=dhcp_pool disabled=no

/ip pool
add name=dhcp_pool ranges=192.168.1.10-192.168.1.200

/ip dhcp-server network
add address=192.168.1.0/24 gateway=192.168.1.1 dns-server=8.8.8.8,1.1.1.1


# MikroTik Deployment Script (SSH automation)

# If you want Jenkins to push config into MikroTik:
ssh admin@192.168.88.1 << EOF

/ip firewall nat
add chain=srcnat action=masquerade out-interface=ether1

/ip firewall filter
add chain=input action=accept connection-state=established,related
add chain=input action=drop connection-state=invalid

EOF