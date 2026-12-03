terraform {
  required_providers {
    aws = {
      source                = "hashicorp/aws"
      configuration_aliases = [aws.instance]
    }
  }
}

data "aws_ami" "ami" {
  count       = var.ami_id == null ? 1 : 0
  most_recent = true
  owners      = var.ami_owners

  filter {
    name   = "name"
    values = [var.ami_name_filter]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

### Created only when public_key is set; adding it to an existing instance replaces the instance
resource "aws_key_pair" "key_pair" {
  count      = var.create && var.public_key != null ? 1 : 0
  key_name   = var.key_pair_name
  public_key = var.public_key

  tags = merge(var.tags, { Name = var.key_pair_name })
}

### The instance's own security group: inbound from ingress_rules, all outbound
resource "aws_security_group" "security_group" {
  count       = var.create ? 1 : 0
  name        = var.security_group_name
  description = "EC2 instance ${var.instance_name}"
  vpc_id      = var.vpc_id

  dynamic "ingress" {
    for_each = var.ingress_rules
    content {
      description = ingress.key
      from_port   = ingress.value.port
      to_port     = ingress.value.port
      protocol    = ingress.value.protocol
      cidr_blocks = ingress.value.cidr_blocks
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = var.security_group_name })
}

resource "aws_instance" "instance" {
  count    = var.create ? 1 : 0
  provider = aws.instance

  ami                         = coalesce(var.ami_id, try(data.aws_ami.ami[0].id, null))
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = concat(aws_security_group.security_group[*].id, var.security_group_ids)
  key_name                    = var.create && var.public_key != null ? aws_key_pair.key_pair[0].key_name : null
  associate_public_ip_address = var.associate_public_ip_address
  iam_instance_profile        = var.iam_instance_profile
  monitoring                  = var.monitoring
  ebs_optimized               = var.ebs_optimized
  user_data                   = var.user_data
  disable_api_termination     = var.disable_api_termination

  metadata_options {
    http_endpoint = var.metadata_http_endpoint
    http_tokens   = var.metadata_http_tokens
  }

  root_block_device {
    volume_type           = var.root_volume_type
    volume_size           = var.root_volume_size
    encrypted             = var.root_volume_encrypted
    delete_on_termination = var.root_volume_delete_on_termination
    tags                  = merge(var.tags, { Name = var.root_volume_name })
  }

  tags = merge(var.tags, { Name = var.instance_name })

  lifecycle {
    ignore_changes = [ami]
  }
}

### Extra data volumes, keyed by name; each is created in the instance's availability zone and attached to it
resource "aws_ebs_volume" "extra" {
  for_each = var.create ? var.extra_volumes : {}
  provider = aws.instance

  availability_zone = aws_instance.instance[0].availability_zone
  size              = each.value.size
  type              = each.value.type
  encrypted         = each.value.encrypted

  tags = merge(var.tags, { Name = each.key })
}

resource "aws_volume_attachment" "extra" {
  for_each = var.create ? var.extra_volumes : {}
  provider = aws.instance

  device_name = each.value.device_name
  volume_id   = aws_ebs_volume.extra[each.key].id
  instance_id = aws_instance.instance[0].id
}

### A fixed public address for the instance (off by default)
resource "aws_eip" "eip" {
  count    = var.create && var.allocate_elastic_ip ? 1 : 0
  provider = aws.instance

  domain   = "vpc"
  instance = aws_instance.instance[0].id

  tags = merge(var.tags, { Name = "${var.instance_name}-eip" })
}
