terraform {
  required_version = ">= 1.5.0"

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "~> 0.130"
    }
  }
}

provider "yandex" {
  cloud_id  = var.cloud_id
  folder_id = var.folder_id
  zone      = var.zone
}

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  labels = {
    project     = var.project_name
    environment = var.environment
    managed_by  = "terraform"
    company     = "future-2-0"
  }

  ssh_public_key_content = var.ssh_public_key != "" ? var.ssh_public_key : trimspace(file(pathexpand(var.ssh_public_key_path)))
}

# ---------------------------------------------------------------------------
# Образ ОС
# ---------------------------------------------------------------------------

data "yandex_compute_image" "ubuntu" {
  family = "ubuntu-2204-lts"
}

# ---------------------------------------------------------------------------
# Network — VPC, подсети, NAT (Terraform)
# ---------------------------------------------------------------------------

resource "yandex_vpc_network" "main" {
  name        = "${local.name_prefix}-vpc"
  description = "Landing zone «Будущее 2.0» — Фаза 1 Foundation"
  labels      = local.labels
}

resource "yandex_vpc_subnet" "public" {
  name           = "${local.name_prefix}-public"
  description    = "Публичная подсеть: API Gateway"
  zone           = var.zone
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = [var.public_subnet_cidr]
  labels         = local.labels
}

resource "yandex_vpc_gateway" "nat" {
  name = "${local.name_prefix}-nat"
  shared_egress_gateway {}
}

resource "yandex_vpc_route_table" "private" {
  name       = "${local.name_prefix}-private-rt"
  network_id = yandex_vpc_network.main.id
  labels     = local.labels

  static_route {
    destination_prefix = "0.0.0.0/0"
    gateway_id         = yandex_vpc_gateway.nat.id
  }
}

resource "yandex_vpc_subnet" "private" {
  name           = "${local.name_prefix}-private"
  description    = "Приватная подсеть: Kafka, Lakehouse, PostgreSQL"
  zone           = var.zone
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = [var.private_subnet_cidr]
  route_table_id = yandex_vpc_route_table.private.id
  labels         = local.labels
}

# ---------------------------------------------------------------------------
# Security Groups
# ---------------------------------------------------------------------------

resource "yandex_vpc_security_group" "public" {
  name        = "${local.name_prefix}-sg-public"
  description = "API Gateway: HTTPS/HTTP из интернета"
  network_id  = yandex_vpc_network.main.id
  labels      = local.labels

  ingress {
    description    = "HTTPS"
    protocol       = "TCP"
    port           = 443
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "HTTP redirect"
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "SSH admin (VPC)"
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = [var.vpc_cidr]
  }

  egress {
    description    = "Any outbound"
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_vpc_security_group" "private" {
  name        = "${local.name_prefix}-sg-private"
  description = "Внутренний трафик между сервисами доменов"
  network_id  = yandex_vpc_network.main.id
  labels      = local.labels

  ingress {
    description    = "Internal VPC"
    protocol       = "ANY"
    v4_cidr_blocks = [var.vpc_cidr]
  }

  ingress {
    description       = "SSH from public subnet"
    protocol          = "TCP"
    port              = 22
    security_group_id = yandex_vpc_security_group.public.id
  }

  egress {
    description    = "Any outbound via NAT"
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

# ---------------------------------------------------------------------------
# Data Disks (Terraform)
# ---------------------------------------------------------------------------

resource "yandex_compute_disk" "kafka_data" {
  name   = "${local.name_prefix}-kafka-data"
  type   = var.data_disk_type
  zone   = var.zone
  size   = var.kafka_data_disk_gb
  labels = local.labels
}

resource "yandex_compute_disk" "lakehouse_data" {
  name   = "${local.name_prefix}-lakehouse-data"
  type   = var.data_disk_type
  zone   = var.zone
  size   = var.lakehouse_data_disk_gb
  labels = local.labels
}

resource "yandex_compute_disk" "fintech_db_data" {
  name   = "${local.name_prefix}-fintech-db-data"
  type   = var.data_disk_type
  zone   = var.zone
  size   = var.fintech_db_data_disk_gb
  labels = local.labels
}

# ---------------------------------------------------------------------------
# Virtual Machines (Terraform)
# ---------------------------------------------------------------------------

resource "yandex_compute_instance" "api_gateway" {
  name        = "${local.name_prefix}-api-gw"
  description = "API Gateway — домен интеграции [S2, S4]"
  platform_id = var.platform_id
  zone        = var.zone
  labels      = merge(local.labels, { role = "api-gateway", domain = "integration" })

  resources {
    cores         = var.api_gw_cores
    memory        = var.api_gw_memory_gb
    core_fraction = 100
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.api_gw_boot_disk_gb
      type     = var.boot_disk_type
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.public.id
    security_group_ids = [yandex_vpc_security_group.public.id]
    nat                = true
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${local.ssh_public_key_content}"
  }
}

resource "yandex_compute_instance" "kafka" {
  name        = "${local.name_prefix}-kafka"
  description = "Event Bus Kafka — домен интеграции [S2, S4, S5]"
  platform_id = var.platform_id
  zone        = var.zone
  labels      = merge(local.labels, { role = "kafka", domain = "integration" })

  resources {
    cores         = var.kafka_cores
    memory        = var.kafka_memory_gb
    core_fraction = 100
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.kafka_boot_disk_gb
      type     = var.boot_disk_type
    }
  }

  secondary_disk {
    disk_id = yandex_compute_disk.kafka_data.id
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.private.id
    security_group_ids = [yandex_vpc_security_group.private.id]
    nat                = false
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${local.ssh_public_key_content}"
  }
}

resource "yandex_compute_instance" "lakehouse" {
  name        = "${local.name_prefix}-lakehouse"
  description = "Lakehouse / Analytics — домен аналитики [S1, S4]"
  platform_id = var.platform_id
  zone        = var.zone
  labels      = merge(local.labels, { role = "lakehouse", domain = "analytics" })

  resources {
    cores         = var.lakehouse_cores
    memory        = var.lakehouse_memory_gb
    core_fraction = 100
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.lakehouse_boot_disk_gb
      type     = var.boot_disk_type
    }
  }

  secondary_disk {
    disk_id = yandex_compute_disk.lakehouse_data.id
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.private.id
    security_group_ids = [yandex_vpc_security_group.private.id]
    nat                = false
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${local.ssh_public_key_content}"
  }
}

resource "yandex_compute_instance" "fintech_db" {
  name        = "${local.name_prefix}-fintech-db"
  description = "PostgreSQL — домен финтеха [S2, S6]"
  platform_id = var.platform_id
  zone        = var.zone
  labels      = merge(local.labels, { role = "postgresql", domain = "fintech" })

  resources {
    cores         = var.fintech_db_cores
    memory        = var.fintech_db_memory_gb
    core_fraction = 100
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.fintech_db_boot_disk_gb
      type     = var.boot_disk_type
    }
  }

  secondary_disk {
    disk_id = yandex_compute_disk.fintech_db_data.id
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.private.id
    security_group_ids = [yandex_vpc_security_group.private.id]
    nat                = false
  }

  metadata = {
    ssh-keys = "${var.ssh_user}:${local.ssh_public_key_content}"
  }
}

# ---------------------------------------------------------------------------
# Object Storage — ML artifacts (Terraform)
# ---------------------------------------------------------------------------

resource "yandex_storage_bucket" "ml_artifacts" {
  bucket    = "${local.name_prefix}-ml-artifacts"
  folder_id = var.folder_id

  versioning {
    enabled = true
  }
}
