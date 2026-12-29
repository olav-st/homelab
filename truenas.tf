resource "truenas_network_config" "config" {
  hostname = "truenas-homelab"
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

resource "truenas_service" "iscsitarget" {
  name    = "iscsitarget"
  enabled = true
  running = true
}
