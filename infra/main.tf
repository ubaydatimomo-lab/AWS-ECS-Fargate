module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "6.9.0"

  public_subnets = var.public_subnets
  intra_subnets  = var.private_subnets
  name           = var.vpc_name
  azs            = var.azs
}


module "vpc_vpc-endpoints" {
  source  = "terraform-aws-modules/vpc/aws//modules/vpc-endpoints"
  version = "6.9.0"

  vpc_id = module.vpc.vpc_id

  endpoints = {
    s3 = {
      service         = "s3"
      service_type    = "Gateway"
      route_table_ids = module.vpc.intra_route_table_ids
      tags            = { Name = "${var.vpc_name}-s3-endpoint" }
    }
    ecr_api = {
      service             = "ecr.api"
      private_dns_enabled = true
      subnet_ids          = slice(module.vpc.intra_subnets, 0, 2)
      tags                = { Name = "${var.vpc_name}-ecr-api-endpoint" }
    }
    ecr_dkr = {
      service             = "ecr.dkr"
      private_dns_enabled = true
      subnet_ids          = slice(module.vpc.intra_subnets, 0, 2)
      tags                = { Name = "${var.vpc_name}-ecr-dkr-endpoint" }
    }
    logs = {
      service             = "logs"
      private_dns_enabled = "true"
      subnet_ids          = slice(module.vpc.intra_subnets, 0, 2)
      tags                = { Name = "${var.vpc_name}-logs-endpoint" }
    }
  }
}


module "alb" {
  source  = "terraform-aws-modules/alb/aws"
  version = "10.5.1"

  load_balancer_type         = "application"
  name                       = var.lb_name
  vpc_id                     = module.vpc.vpc_id
  subnets                    = slice(module.vpc.public_subnets, 0, 2)
  enable_deletion_protection = false

  target_groups = {
    my-targetgroup = {
      name_prefix       = "mytg"
      protocol          = "HTTP"
      port              = 80
      target_type       = "ip"
      create_attachment = false

      health_check = {
        enabled = true
        path    = "/health"
        matcher = "200"
      }
    }
  }

  listeners = {
    http-https-redirect = {
      port     = 80
      protocol = "HTTP"
      redirect = {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
    https = {
      port            = 443
      protocol        = "HTTPS"
      certificate_arn = var.certificate_arn
      forward = {
        target_group_key = "my-targetgroup"
      }
    }
  }
}


module "ecr" {
  source  = "terraform-aws-modules/ecr/aws"
  version = "3.2.1"

  repository_name            = var.repository_name
  repository_encryption_type = "KMS"
  create_lifecycle_policy    = false
}


module "ecs" {
  source  = "terraform-aws-modules/ecs/aws"
  version = "7.7.0"

  cluster_name = var.cluster_name

  services = {
    it-tools = {
      cpu              = 512
      memory           = 1024
      subnet_ids       = module.vpc.intra_subnets
      assign_public_ip = false

      container_definitions = {
        it-tools = {
          image     = "${module.ecr.repository_url}:latest"
          essential = true

          portMappings = [
            {
              name          = "it-tools"
              containerPort = 80
              protocol      = "tcp"
            }
          ]
        }
      }

      load_balancer = {
        service = {
          target_group_arn = module.alb.target_groups["my-targetgroup"].arn
          container_name   = "it-tools"
          container_port   = 80
        }
      }
    }
  }
}