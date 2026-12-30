resource "truenas_network_config" "config" {
  hostname = "truenas-homelab"
}

resource "truenas_network_interface" "enp1s0" {
  name      = "enp1s0"
  type      = "PHYSICAL"
  ipv4_dhcp = true
}

resource "truenas_network_interface" "enp2s0" {
  name      = "enp2s0"
  type      = "PHYSICAL"
  ipv4_dhcp = false

  aliases = [
    {
      type    = "INET"
      address = "169.254.1.1" # link-local address
      netmask = 16
    },
    {
      type    = "INET6"
      address = "fe80::1"
      netmask = 64
    }
  ]
}

resource "truenas_pool" "cold" {
  name     = "cold"
  topology = {
    data = [
      { type = "MIRROR", disks = ["6VE7A8XL", "111022PBL400P7GW0UUV"] },
    ]
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_pool" "warm" {
  name     = "warm"
  topology = {
    data = [
      { type = "STRIPE", disks = ["CS0BN97851130BU67"] },
    ]
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_service" "iscsitarget" {
  name    = "iscsitarget"
  enabled = true
  running = true
}

resource "truenas_iscsi_global" "config" {
  basename    = "iqn.2015-12.ninja.olav.homelab"
  listen_port = 3260
}

resource "truenas_iscsi_portal" "kubernetes" {
  comment = "Kubernetes iSCSI portal"

  listen = [
    {
      ip = "0.0.0.0"
    }
  ]
}
