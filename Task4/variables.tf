variable "cloud_id" {
  description = "ID облака Yandex Cloud"
  type        = string
}

variable "folder_id" {
  description = "ID каталога Yandex Cloud"
  type        = string
}

variable "zone" {
  description = "Зона доступности по умолчанию"
  type        = string
  default     = "ru-central1-a"
}

variable "project_name" {
  description = "Префикс имён ресурсов «Будущее 2.0»"
  type        = string
  default     = "future20"
}

variable "environment" {
  description = "Окружение (dev, stage, prod)"
  type        = string
  default     = "dev"
}

# --- Сеть ---

variable "vpc_cidr" {
  description = "CIDR облачной VPC"
  type        = string
  default     = "10.10.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR публичной подсети (API Gateway)"
  type        = string
  default     = "10.10.1.0/24"
}

variable "private_subnet_cidr" {
  description = "CIDR приватной подсети (Kafka, Lakehouse, PostgreSQL)"
  type        = string
  default     = "10.10.2.0/24"
}

# --- API Gateway VM ---

variable "api_gw_cores" {
  description = "vCPU для API Gateway"
  type        = number
  default     = 2
}

variable "api_gw_memory_gb" {
  description = "RAM (GB) для API Gateway"
  type        = number
  default     = 4
}

variable "api_gw_boot_disk_gb" {
  description = "Размер boot-диска API Gateway (GB)"
  type        = number
  default     = 20
}

# --- Kafka VM ---

variable "kafka_cores" {
  description = "vCPU для Kafka (Event Bus)"
  type        = number
  default     = 4
}

variable "kafka_memory_gb" {
  description = "RAM (GB) для Kafka"
  type        = number
  default     = 16
}

variable "kafka_boot_disk_gb" {
  description = "Размер boot-диска Kafka (GB)"
  type        = number
  default     = 30
}

variable "kafka_data_disk_gb" {
  description = "Размер data-диска Kafka (GB)"
  type        = number
  default     = 100
}

# --- Lakehouse VM ---

variable "lakehouse_cores" {
  description = "vCPU для Lakehouse / Analytics"
  type        = number
  default     = 8
}

variable "lakehouse_memory_gb" {
  description = "RAM (GB) для Lakehouse"
  type        = number
  default     = 32
}

variable "lakehouse_boot_disk_gb" {
  description = "Размер boot-диска Lakehouse (GB)"
  type        = number
  default     = 30
}

variable "lakehouse_data_disk_gb" {
  description = "Размер data-диска Lakehouse (GB)"
  type        = number
  default     = 200
}

# --- Fintech PostgreSQL VM ---

variable "fintech_db_cores" {
  description = "vCPU для PostgreSQL (финтех-домен)"
  type        = number
  default     = 2
}

variable "fintech_db_memory_gb" {
  description = "RAM (GB) для PostgreSQL"
  type        = number
  default     = 8
}

variable "fintech_db_boot_disk_gb" {
  description = "Размер boot-диска PostgreSQL (GB)"
  type        = number
  default     = 30
}

variable "fintech_db_data_disk_gb" {
  description = "Размер data-диска PostgreSQL (GB)"
  type        = number
  default     = 50
}

variable "platform_id" {
  description = "Платформа виртуальных машин Yandex Cloud"
  type        = string
  default     = "standard-v3"
}

variable "boot_disk_type" {
  description = "Тип boot-дисков (network-ssd / network-hdd)"
  type        = string
  default     = "network-ssd"
}

variable "data_disk_type" {
  description = "Тип data-дисков; network-hdd экономит квоту SSD"
  type        = string
  default     = "network-hdd"
}

variable "ssh_user" {
  description = "Пользователь SSH для доступа к VM"
  type        = string
  default     = "ubuntu"
}

variable "ssh_public_key" {
  description = "Публичный SSH-ключ (альтернатива файлу). Если пусто — читается ssh_public_key_path"
  type        = string
  default     = ""
  sensitive   = true
}

variable "ssh_public_key_path" {
  description = "Путь к публичному SSH-ключу для доступа к VM"
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}
