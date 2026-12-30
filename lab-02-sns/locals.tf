locals {
  env = var.env

  # Short region codes used in resource names
  region_codes = {
    "eu-north-1"   = "eun1"
    "eu-west-1"    = "euw1"
    "eu-central-1" = "euc1"
    "us-east-1"    = "use1"
    "us-west-2"    = "usw2"
  }
  reg = lookup(local.region_codes, var.region, replace(var.region, "-", ""))

  # The three departments that want every order (or some of them)
  departments = {
    kitchen = {
      purpose = "Every order, ready to cook"
    }
    vip-kitchen = {
      purpose = "Orders of 30 EUR or more, cooked with extra care"
    }
    accounting = {
      purpose = "Every order, for the invoices"
    }
  }
}
