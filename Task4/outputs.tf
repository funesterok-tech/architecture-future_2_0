output "vpc_id" {
  description = "ID VPC landing zone"
  value       = yandex_vpc_network.main.id
}

output "public_subnet_id" {
  description = "ID публичной подсети"
  value       = yandex_vpc_subnet.public.id
}

output "private_subnet_id" {
  description = "ID приватной подсети"
  value       = yandex_vpc_subnet.private.id
}

output "nat_gateway_id" {
  description = "ID NAT Gateway для приватной подсети"
  value       = yandex_vpc_gateway.nat.id
}

output "api_gateway_public_ip" {
  description = "Публичный IP API Gateway VM"
  value       = yandex_compute_instance.api_gateway.network_interface[0].nat_ip_address
}

output "api_gateway_private_ip" {
  description = "Приватный IP API Gateway VM"
  value       = yandex_compute_instance.api_gateway.network_interface[0].ip_address
}

output "kafka_private_ip" {
  description = "Приватный IP Kafka VM"
  value       = yandex_compute_instance.kafka.network_interface[0].ip_address
}

output "lakehouse_private_ip" {
  description = "Приватный IP Lakehouse VM"
  value       = yandex_compute_instance.lakehouse.network_interface[0].ip_address
}

output "fintech_db_private_ip" {
  description = "Приватный IP PostgreSQL (финтех)"
  value       = yandex_compute_instance.fintech_db.network_interface[0].ip_address
}

output "ml_artifacts_bucket_name" {
  description = "Имя Object Storage bucket для ML-артефактов (ИИ-домен)"
  value       = yandex_storage_bucket.ml_artifacts.bucket
}

output "instance_summary" {
  description = "Сводка развёрнутых VM"
  value = {
    api_gateway = {
      role       = "API Gateway (Integration)"
      public_ip  = yandex_compute_instance.api_gateway.network_interface[0].nat_ip_address
      private_ip = yandex_compute_instance.api_gateway.network_interface[0].ip_address
      cores      = var.api_gw_cores
      memory_gb  = var.api_gw_memory_gb
    }
    kafka = {
      role         = "Event Bus Kafka (Integration)"
      private_ip   = yandex_compute_instance.kafka.network_interface[0].ip_address
      cores        = var.kafka_cores
      memory_gb    = var.kafka_memory_gb
      data_disk_gb = var.kafka_data_disk_gb
    }
    lakehouse = {
      role         = "Lakehouse / Analytics"
      private_ip   = yandex_compute_instance.lakehouse.network_interface[0].ip_address
      cores        = var.lakehouse_cores
      memory_gb    = var.lakehouse_memory_gb
      data_disk_gb = var.lakehouse_data_disk_gb
    }
    fintech_db = {
      role         = "PostgreSQL Fintech"
      private_ip   = yandex_compute_instance.fintech_db.network_interface[0].ip_address
      cores        = var.fintech_db_cores
      memory_gb    = var.fintech_db_memory_gb
      data_disk_gb = var.fintech_db_data_disk_gb
    }
  }
}
