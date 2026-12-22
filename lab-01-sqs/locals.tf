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

  # AWS recommends a visibility timeout of at least 6x the function timeout
  # when Lambda polls the queue. Less than that and the kitchen cooks the same pizza twice.
  visibility_timeout = var.lambda_timeout * 6
}
