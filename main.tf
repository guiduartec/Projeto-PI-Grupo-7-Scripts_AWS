# Não esqueça do "terraform init"
# Não esqueçam de configurar as credenciais (aws configure e aws configure set aws_session_token)
# A Chave .pem para acesso é o labuser do console da AWS (AWS Details > Download PEM)

# Para iniciar: terraform apply -auto-approve
# Para apagar: terraform destroy -auto-approve

# Aguarde aproximadamente 7 minutos para tentar acessar a URL

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.92"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }

  required_version = ">= 1.2"
}

provider "aws" {
  region = "us-east-1"
}

# Gerar chave SSH automaticamente
resource "random_id" "key_id" {
  byte_length = 4
}

resource "tls_private_key" "ssh_key" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "aws_key_pair" "generated_key" {
  key_name   = "vockey-${random_id.key_id.hex}"
  public_key = tls_private_key.ssh_key.public_key_openssh
}

# Salvar a chave privada localmente
resource "local_file" "private_key" {
  content  = tls_private_key.ssh_key.private_key_pem
  filename = "./${aws_key_pair.generated_key.key_name}.pem"
}

# Sufixos aleatórios para buckets
resource "random_string" "raw_suffix" {
  length  = 8
  special = false
  upper   = false
  keepers = {
    time = timestamp()
  }
}

resource "random_string" "trusted_suffix" {
  length  = 8
  special = false
  upper   = false
  keepers = {
    time = timestamp()
  }
}

resource "random_string" "client_suffix" {
  length  = 8
  special = false
  upper   = false
  keepers = {
    time = timestamp()
  }
}


########################################################
# Infraestrutura base da AWS
# - 1 EC2
# - Data Integration na EC2 (pendente) 
# - 3 Buckets S3 para Data Lake
########################################################

resource "aws_servicecatalogappregistry_application" "ref_data_integration" {
  name        = "ref_data_integration"
  description = "Data Integration"
}

# Security Group da EC2 com Data Integration
resource "aws_security_group" "sg_data_integration" {
  name        = "sg_data_integration"
  description = "Acesso SSH e HTTP"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Instância EC2 com Data Integration
resource "aws_instance" "ec2_data_integration" {
  ami                         = "ami-08c40ec9ead489470"
  instance_type               = "t3.small"
  key_name                    = aws_key_pair.generated_key.key_name
  vpc_security_group_ids      = [aws_security_group.sg_data_integration.id]
  associate_public_ip_address = true
  iam_instance_profile = "LabInstanceProfile"

  root_block_device {
    volume_size = 30
    volume_type = "gp2"
    delete_on_termination = true
  }

  provisioner "file" {
    source      = "./pyspark_test.py"
    destination = "/home/ubuntu/pyspark_test.py"

    connection {
      type        = "ssh"
      host        = self.public_ip
      user        = "ubuntu"
      private_key = tls_private_key.ssh_key.private_key_pem
    }
  }

  user_data = templatefile("./data_integration_setup.sh", {})

  tags = {
    Name = "data-integration-ec2"
  }
}

# DATA LAKE

# Bucket Raw
resource "aws_s3_bucket" "bucket-raw" {
  bucket = lower("${var.bucket_raw_name}-${random_string.raw_suffix.result}")
  force_destroy  = true

  tags = {
    Name        = "Bucket RAW"
  }
}

# Upload de CSV para teste do PySpark
resource "aws_s3_object" "file_upload" {
  bucket = aws_s3_bucket.bucket-raw.id
  key    = "dados-teste.csv"
  source = "./dados-teste.csv"
}

# Bucket Trusted
resource "aws_s3_bucket" "bucket-trusted" {
  bucket = lower("${var.bucket_trusted_name}-${random_string.trusted_suffix.result}")
  force_destroy  = true

  tags = {
    Name        = "Bucket TRUSTED"
  }
}

# Bucket Client
resource "aws_s3_bucket" "bucket-client" {
  bucket = lower("${var.bucket_client_name}-${random_string.client_suffix.result}")
  force_destroy  = true

  tags = {
    Name        = "Bucket Client"
  }
}

########################################################


########################################################
# Configuração do ambiente de teste de segurança (Kali)
########################################################

# Security Group instância Kali
resource "aws_security_group" "sg_kalilab" {
  name        = "sg_kalilab"
  description = "Acesso SSH e Kali"

  # Acesso SSH
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Porta do conteiner de Kali
  ingress {
    from_port   = 6901
    to_port     = 6901
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Porta de simulação de bucket S3
  ingress {
    from_port   = 4566
    to_port     = 4566
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Instância EC2 com Kali
resource "aws_instance" "ec2_kali" {
  ami                         = "ami-0b6c6ebed2801a5cb"
  instance_type               = "t3.medium"
  key_name                    = aws_key_pair.generated_key.key_name
  vpc_security_group_ids      = [aws_security_group.sg_kalilab.id]
  associate_public_ip_address = true

  root_block_device {
    volume_size = 30
    volume_type = "gp2"
    delete_on_termination = true
  }

  user_data = file("./kalilab.sh")

  user_data_replace_on_change = true

  tags = {
    Name = "ec2-Kali"
  }
}

# URL para acessar o Kali
output "url_kali" {
  description = "URL do Kali. Aguarde aprox. 7 minutos para acessar"
  value       = "https://${aws_instance.ec2_kali.public_ip}:6901"
}

########################################################