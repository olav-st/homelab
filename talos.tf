resource "talos_machine_secrets" "this" {}

data "talos_client_configuration" "this" {
  cluster_name         = var.cluster_name
  client_configuration = talos_machine_secrets.this.client_configuration
  endpoints            = flatten([for name, node in local.nodes : node.ip_address if node.type == "controlplane"])
}

data "talos_machine_configuration" "this" {
  for_each = local.nodes

  talos_version      = "v1.15.0" # renovate: github-releases=siderolabs/talos
  kubernetes_version = "v1.36.4" # renovate: github-releases=kubernetes/kubernetes

  cluster_name     = var.cluster_name
  cluster_endpoint = "https://${var.cluster_vip}:6443"
  machine_type     = each.value.type
  machine_secrets  = talos_machine_secrets.this.machine_secrets
  config_patches = concat(
    [
      templatefile("talos/hostnameconfig.yaml.tftpl", {
        hostname = each.key
      }),
      templatefile("talos/layer2vipconfig.yaml.tftpl", {
        machine_type = each.value.type
        cluster_vip  = var.cluster_vip
      }),
      templatefile("talos/unattendedinstallconfig.yaml.tftpl", {
        install_disk = each.value.install_disk
      }),
      templatefile("talos/kubeinlinemanifestsconfig.yaml.tftpl", {
        inline_manifests = templatefile("talos/cilium-install.yaml.tftpl", {})
      })
    ],
    [
      for f in sort(fileset("${path.module}/talos", "*.yaml")) :
      file("${path.module}/talos/${f}")
    ]
  )
}

resource "talos_machine" "this" {
  for_each = local.nodes

  node                  = each.value.ip_address
  client_configuration  = data.talos_client_configuration.this.client_configuration
  machine_configuration = data.talos_machine_configuration.this[each.key].machine_configuration
  drain_on_upgrade      = false # Cannot drain since we only have one node

  # nocloud image with siderolabs/intel-ucode, siderolabs/i915, siderolabs/amdgpu, siderolabs/iscsi-tools and siderolabs/util-linux-tools extensions
  image                 = "factory.talos.dev/metal-installer/5fad2b86ebfc72aaaf4ebc31cc5c36642af6f8557f35132be6d86196058790a6:v1.15.0" # renovate: github-releases=siderolabs/talos
}

resource "talos_machine_configuration_apply" "this" {
  for_each = local.nodes

  client_configuration        = data.talos_client_configuration.this.client_configuration
  machine_configuration_input = data.talos_machine_configuration.this[each.key].machine_configuration
  node                        = each.value.ip_address

  on_destroy = {
    graceful = true
    reboot   = false
    reset    = true
  }
}

resource "talos_machine_bootstrap" "this" {
  depends_on = [talos_machine_configuration_apply.this]

  client_configuration = data.talos_client_configuration.this.client_configuration
  node                 = local.nodes[local.bootstrap_node].ip_address
}

resource "talos_cluster" "this" {
  depends_on           = [talos_machine_configuration_apply.this]
  node                 = local.nodes[local.bootstrap_node].ip_address
  client_configuration = talos_machine_secrets.this.client_configuration
  kubernetes_version   = "v1.36.4" # renovate: github-releases=kubernetes/kubernetes
}

data "talos_cluster_health" "this" {
  depends_on = [talos_machine_configuration_apply.this]

  client_configuration = data.talos_client_configuration.this.client_configuration
  control_plane_nodes  = flatten([for name, node in local.nodes : node.ip_address if node.type == "controlplane"])
  worker_nodes         = flatten([for name, node in local.nodes : node.ip_address if node.type == "worker"])
  endpoints            = data.talos_client_configuration.this.endpoints
}

resource "talos_cluster_kubeconfig" "this" {
  depends_on           = [talos_machine_bootstrap.this]

  client_configuration = data.talos_client_configuration.this.client_configuration
  node                 = var.cluster_vip
}
