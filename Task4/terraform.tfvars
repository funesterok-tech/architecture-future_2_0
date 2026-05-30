# Заполните cloud_id и folder_id из консоли Yandex Cloud.
# Аутентификация: $env:YC_TOKEN = yc iam create-token
# Квоты: для dev/pilot уменьшены диски и vCPU (см. justification.md)

cloud_id  = "b1g30fftft5tl2ru744n"
folder_id = "b1grutbl5jv62n7kp0vn"

zone         = "ru-central1-a"
project_name = "future20"
environment  = "dev"

vpc_cidr            = "10.10.0.0/16"
public_subnet_cidr  = "10.10.1.0/24"
private_subnet_cidr = "10.10.2.0/24"

boot_disk_type = "network-ssd"
data_disk_type = "network-hdd" # отдельная квота, не расходует лимит network-ssd

# API Gateway — Integration domain [S2, S4]
api_gw_cores        = 2
api_gw_memory_gb    = 4
api_gw_boot_disk_gb = 15

# Kafka Event Bus — Integration domain [S2, S4, S5]
kafka_cores        = 2
kafka_memory_gb    = 8
kafka_boot_disk_gb = 15
kafka_data_disk_gb = 20

# Lakehouse — Analytics domain [S1, S4]
lakehouse_cores        = 4
lakehouse_memory_gb    = 16
lakehouse_boot_disk_gb = 15
lakehouse_data_disk_gb = 30

# PostgreSQL — Fintech domain [S2, S6]
fintech_db_cores        = 2
fintech_db_memory_gb    = 4
fintech_db_boot_disk_gb = 15
fintech_db_data_disk_gb = 20

platform_id         = "standard-v3"
ssh_user            = "ubuntu"
ssh_public_key_path = "~/.ssh/id_rsa.pub"
