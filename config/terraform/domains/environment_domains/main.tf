# Used to create domains to be managed by front door.
module "domains" {
  for_each            = var.hosted_zone
  source              = "./vendor/modules/domains//domains/environment_domains"
  zone                = each.key
  front_door_name     = each.value.front_door_name
  resource_group_name = each.value.resource_group_name
  domains             = each.value.domains
  environment         = each.value.environment_short
  host_name           = each.value.origin_hostname
  cached_paths        = try(each.value.cached_paths, [])
  rate_limit_max      = try(var.rate_limit_max, null)
  redirect_rules      = try(each.value.redirect_rules, null)
  allow_aks           = var.allow_aks
  block_ip            = var.block_ip
  # Only applied where the module limits nonprod traffic to the UK
  notify_callback_path = "/notify/delivery_receipts"
}
