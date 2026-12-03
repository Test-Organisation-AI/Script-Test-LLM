resource "aws_instance" "this" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = var.security_group_ids
  iam_instance_profile        = var.iam_instance_profile
  key_name                    = var.key_name
  associate_public_ip_address = false
  monitoring                  = true
  disable_api_termination     = var.enable_termination_protection

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "disabled"
  }

  root_block_device {
    encrypted             = true
    kms_key_id            = var.kms_key_arn
    volume_type           = var.root_volume_type
    volume_size           = var.root_volume_size
    delete_on_termination = true
  }

  dynamic "ebs_block_device" {
    for_each = var.data_volumes
    content {
      device_name           = ebs_block_device.value.device_name
      encrypted             = true
      kms_key_id            = var.kms_key_arn
      volume_type           = ebs_block_device.value.volume_type
      volume_size           = ebs_block_device.value.volume_size
      delete_on_termination = true
    }
  }

  user_data = var.user_data
  tags      = local.tags

  lifecycle {
    ignore_changes = [user_data]
  }
}
