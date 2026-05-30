# Задание 4. Обоснование Terraform-конфигурации

**Компания:** «Будущее 2.0»  
**Облако:** Yandex Cloud (IaaS)  
**Scope:** Фаза 1–2 роадмапа (Task 3) — Foundation: сеть, интеграция, analytics core  
**Связанные артефакты:** `main.tf`, `diagram.png`, Task 1 C4, Task 2 DFD

---

## Цель конфигурации

Автоматизировать **landing zone** для целевой архитектуры: API Gateway, Kafka, Lakehouse и PostgreSQL финтех-домена — без размещения PHI и без расширения Legacy DWH. Terraform создаёт **сеть, NAT, security groups, VM и диски**; прикладное ПО и SaaS настраиваются вручную после `apply`.

---

## Состав инфраструктуры

| Ресурс Terraform | Назначение | Домен | Сценарии |
|------------------|------------|-------|----------|
| `yandex_vpc_network` | Изоляция landing zone | Platform | S4, S6 |
| `yandex_vpc_subnet` (public) | API Gateway с NAT IP | Integration | S2, S4 |
| `yandex_vpc_subnet` (private) | Kafka, Lakehouse, PostgreSQL | Integration, Analytics, Fintech | S1, S2, S4 |
| `yandex_vpc_gateway` + route table | NAT для private VM | Platform | S4 |
| `yandex_vpc_security_group` | Сегментация трафика | Platform | S6 |
| `yandex_compute_instance` × 4 | API GW, Kafka, Lakehouse, PostgreSQL | Integration, Analytics, Fintech | S1, S2, S4 |
| `yandex_compute_disk` × 3 | Data-диски Kafka, Lakehouse, PostgreSQL | — | S1, S2 |
| `yandex_storage_bucket` | ML-артефакты (ИИ-домен) | AI | S5 |

---

## Выбор размеров VM и дисков

| VM | vCPU | RAM | Boot disk | Data disk | Обоснование |
|----|------|-----|-----------|-----------|-------------|
| **API Gateway** | 2 | 4 GB | 20 GB SSD | — | Reverse proxy (Kong/NGINX), умеренная нагрузка; публичная точка входа [S2, S4] |
| **Kafka** | 4 | 16 GB | 30 GB SSD | **100 GB** SSD | Брокер событий доменов; data disk под log segments и retention [S2, S4, S5] |
| **Lakehouse** | 8 | 32 GB | 30 GB SSD | **200 GB** SSD | ELT и витрины KPI на pilot-объёме; масштабирование диска без пересоздания VM [S1, S4] |
| **PostgreSQL Fintech** | 2 | 8 GB | 30 GB SSD | **50 GB** SSD | Мастер-данные счетов/кредитов; изоляция от DWH [S2, S6] |

Платформа: **standard-v3** — сбалансированное соотношение цена/производительность для dev/pilot. Для prod масштабирование через `terraform.tfvars` без изменения `main.tf`.

---

## NAT Gateway

Private VM (Kafka, Lakehouse, PostgreSQL) **не имеют публичных IP** — это снижает поверхность атаки и соответствует требованиям S6 (мед/фин данные не expos'ятся в интернет).

**NAT (`yandex_vpc_gateway` + static route `0.0.0.0/0`)** даёт private subnet:
- исходящий доступ для обновлений ОС и pull образов;
- без входящих соединений из интернета.

API Gateway размещён в **public subnet** с `nat = true` — единственная VM с публичным IP для HTTPS.

---

## Security Groups

| SG | Правила | Логика |
|----|---------|--------|
| **public** | In: 443, 80 from 0.0.0.0/0; SSH from VPC | Только API Gateway доступен извне |
| **private** | In: any from VPC CIDR; SSH from public SG | Межсервисный трафик внутри 10.10.0.0/16 |

---

## Terraform vs Manual (см. `diagram.png`)

| Terraform | Вручную после apply |
|-----------|---------------------|
| VPC, subnets, NAT, route tables | Установка Kafka, Kong/NGINX, PostgreSQL, Spark |
| Security groups | IAM (OIDC/RBAC) — SaaS или Keycloak |
| VM + boot/data disks | Каталог данных, DNS, TLS-сертификаты |
| Object Storage bucket | CI/CD pipeline, миграция с Legacy DWH (VPN/ETL) |

Прикладной слой меняется чаще инфраструктуры; IaC фиксирует стабильную сетевую и compute-базу.

---

## Декларативный подход и IaC

**Декларативность:** в `main.tf` описано *желаемое состояние* (4 VM, 2 subnet, NAT). Terraform вычисляет diff и создаёт/обновляет ресурсы. Это снижает «configuration drift» по сравнению с ручным созданием VM в консоли.

**Воспроизводимость:**
- Одинаковая топология для dev/stage/prod через `terraform.tfvars` (`environment`, размеры VM).
- Конфигурация в Git — audit trail, code review, откат.

**Масштабируемость:**
- Новый домен (например, Clinical) = новая subnet + VM по тому же шаблону.
- Увеличение `lakehouse_data_disk_gb` или vCPU — изменение переменных и `terraform apply`.
- Согласовано с Data Mesh (Task 2): каждый домен может получить свою landing zone.

---

## Связь с архитектурой Task 1–3

| Элемент C4 | Terraform-ресурс |
|------------|------------------|
| API Gateway | `yandex_compute_instance.api_gateway` |
| Kafka Event Bus | `yandex_compute_instance.kafka` + data disk |
| Lakehouse | `yandex_compute_instance.lakehouse` + data disk |
| Fintech DB (PostgreSQL) | `yandex_compute_instance.fintech_db` + data disk |
| Object Store ML | `yandex_storage_bucket.ml_artifacts` |
| IAM, Catalog, Legacy DWH | Manual (не в scope Terraform) |

---

## Запуск и тестирование

### Если `terraform init` не может подключиться к registry.terraform.io

Terraform иногда не использует VPN/прокси так же, как браузер. Создайте файл **`%APPDATA%\terraform.rc`** (Windows) или **`~/.terraformrc`**:

```hcl
provider_installation {
  network_mirror {
    url     = "https://terraform-mirror.yandexcloud.net/"
    include = ["registry.terraform.io/*/*"]
  }
  direct {
    exclude = ["registry.terraform.io/*/*"]
  }
}
```

Затем повторите `terraform init` — провайдер `yandex-cloud/yandex` скачается с зеркала Yandex Cloud.

### Команды

```bash
cd result/Task4

# 1. Аутентификация Yandex Cloud
export YC_TOKEN=<OAuth-токен>
# или: yc config profile activate <profile>

# 2. Заполнить cloud_id и folder_id в terraform.tfvars

# 3. Убедиться, что SSH-ключ существует (~/.ssh/id_rsa.pub)
#    или задать ssh_public_key в terraform.tfvars

terraform init
terraform plan
terraform apply

# 4. Скриншот успешного apply — приложить к PR

terraform destroy   # после проверки — удалить ресурсы
```

### Если apply упал с ошибками

| Ошибка | Решение |
|--------|---------|
| `limit on total size of network-ssd disks has exceeded` | Уменьшить boot-диски в `terraform.tfvars`; data-диски перевести на `network-hdd` (уже в конфиге) |
| `folder_id` при создании bucket | В `main.tf` для bucket задан `folder_id = var.folder_id` |
| Частично созданные ресурсы после failed apply | `terraform apply` повторно или `terraform destroy`, затем снова `apply` |
| Всё ещё не хватает квоты | Консоль YC → **Квоты** → запросить увеличение или удалить лишние диски/VM вручную |

**Outputs после apply:** публичный IP API Gateway, приватные IP сервисов, ID подсетей, имя bucket — см. `outputs.tf`.

---

## Состав директории Task4

| Файл | Назначение |
|------|------------|
| `main.tf` | VPC, NAT, SG, VM, disks, bucket |
| `variables.tf` | Параметризация размеров и сети |
| `outputs.tf` | IP-адреса и сводка инстансов |
| `terraform.tfvars` | Значения переменных |
| `diagram.png` | Terraform vs Manual |
| `justification.md` | Данный документ |
