
terraform {
 backend "s3" {
    bucket       = "prospring-terraform-state-bucket-122"
    key          = "production/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true 
  }
}