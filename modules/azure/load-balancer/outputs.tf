output "load_balancer_id" {
  description = "Resource ID of the private Standard Load Balancer."
  value       = azurerm_lb.this.id
}

output "load_balancer_name" {
  description = "Name generated using nwd-<platform>-<env>-<component>."
  value       = azurerm_lb.this.name
}

output "frontend_private_ip_configuration" {
  description = "Name of the private frontend IP configuration. The dynamically assigned private IP can be obtained from the Azure resource after apply."
  value       = "private-frontend"
}

output "backend_address_pool_id" {
  description = "ID of the backend address pool to associate with workload NICs or backend addresses."
  value       = azurerm_lb_backend_address_pool.this.id
}
