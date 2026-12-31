resource "kubernetes_storage_class_v1" "truenas_cold" {
  metadata {
    name = "truenas-cold"
  }

  storage_provisioner    = "csi.truenas.io"
  allow_volume_expansion = true
  reclaim_policy         = "Delete"
  volume_binding_mode    = "Immediate"

  parameters = {
    compression        = "lz4"
    fsType             = "ext4"
    protocol           = "iscsi"
    "iscsi.chapUser"   = var.truenas_iscsi_user
    "iscsi.chapSecret" = var.truenas_iscsi_secret
  }
}

resource "kubernetes_storage_class_v1" "truenas_warm" {
  metadata {
    name = "truenas-warm"

    annotations = {
      "storageclass.kubernetes.io/is-default-class" = "true"
    }
  }

  storage_provisioner    = "csi.truenas.io"
  allow_volume_expansion = true
  reclaim_policy         = "Delete"
  volume_binding_mode    = "Immediate"

  parameters = {
    pool               = "warm"
    compression        = "lz4"
    fsType             = "ext4"
    protocol           = "iscsi"
    "iscsi.chapUser"   = var.truenas_iscsi_user
    "iscsi.chapSecret" = var.truenas_iscsi_secret
  }
}
