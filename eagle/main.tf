terraform {
  required_version = ">= 1.5.7"
}

variable "pool" {
  description = "Slurm pool of compute nodes"
  default     = []
}

module "openstack" {
  source = "./openstack"

  config_git_url = "https://github.com/duanjunhyq/puppet-magic_castle.git"
  config_version = "dev"

  cluster_name = "eagle"
  domain       = "eagle.cidgoh.ca"
  image        = "Rocky-9"

  instances = {
    # Bastion – public, only SSH, fail2ban
    bastion = {
      type   = "p8-8gb"
      tags   = ["bastion", "public"]
      count  = 1
    }

    # Login node – internal, user environment, no public IP
    login = {
      type      = "cb8-30gb-280"
      tags      = ["login", "proxy", "public"]
      disk_size = 750
    }

    # Management node – Puppet, NFS, Slurm controller
    mgmt = {
      type      = "cb16-60gb-560"
      tags      = ["puppet", "mgmt", "nfs"]
      disk_size = 750
    }

    # Compute nodes – 10 × cb8-30gb-280
    node-cb8 = {
      type  = "cb8-30gb-280"
      tags  = ["node"]
      count = 10
    }

    # Compute nodes – 5 × cm16-120gb-560
    node-cm16 = {
      type  = "cm16-120gb-560"
      tags  = ["node"]
      count = 5
    }
  }

  pool = var.pool

  volumes = {
    nfs = {
      home    = { size = 5000 }
      project = { size = 1500 }
      scratch = { size = 1000 }
    }
  }

  firewall_rules = {
    ssh = {
      from_port = 22
      to_port   = 22
      tag       = "bastion"
      cidr      = "0.0.0.0/0"
    }
    http    = { from_port = 80,  to_port = 80,  tag = "proxy" }
    https   = { from_port = 443, to_port = 443, tag = "proxy" }
    globus  = { from_port = 2811, to_port = 2811, tag = "dtn", cidr = "54.237.254.192/29" }
    myproxy = { from_port = 7512, to_port = 7512, tag = "dtn" }
    gridftp = { from_port = 50000, to_port = 51000, tag = "dtn" }
  }

  public_keys = [file("~/.ssh/id_ed25519.pub")]

  nb_users     = 0
  guest_passwd = ""
}

output "bastion_public_ip" {
  value = module.openstack.public_instances["bastion1"].public_ip
}