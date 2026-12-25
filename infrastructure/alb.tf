# Application Load Balancer
resource "aws_lb" "tasky_alb" {
  name               = "tasky-alb"
  internal           = false
  load_balancer_type = "application"
  ip_address_type    = "ipv4"

  security_groups = [
    aws_security_group.k8s_sg.id
  ]

  subnets = [
    aws_subnet.public_a.id,
    aws_subnet.public_b.id
  ]

  tags = {
    Name = "tasky-alb"
  }
}

# ALB Target Group
resource "aws_lb_target_group" "tasky_node" {
  name        = "tasky-node"
  port        = 31985
  protocol    = "HTTP"
  target_type = "instance"
  vpc_id      = aws_vpc.wiz_vpc.id

  health_check {
    enabled             = true
    protocol            = "HTTP"
    port                = "traffic-port"
    path                = "/"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 5
    unhealthy_threshold = 2
  }

  deregistration_delay = 300

  stickiness {
    type            = "lb_cookie"
    enabled         = false
    cookie_duration = 86400
  }

  load_balancing_algorithm_type = "round_robin"

  tags = {
    Name = "tasky-node"
  }
}

# Register Kubernetes EC2 Instance with Target Group
resource "aws_lb_target_group_attachment" "k8_node" {
  target_group_arn = aws_lb_target_group.tasky_node.arn
  target_id        = aws_instance.k8_node.id
  port             = 31985
}

# HTTP Listener
resource "aws_lb_listener" "tasky_http" {
  load_balancer_arn = aws_lb.tasky_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.tasky_node.arn
  }
}
