# Generate Private Key
resource "tls_private_key" "my_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Create AWS Key Pair
resource "aws_key_pair" "my_key" {
  key_name   = "java-springboot-project-key"
  public_key = tls_private_key.my_key.public_key_openssh
}

# Save Private Key Locally
resource "local_file" "private_key" {
  content         = tls_private_key.my_key.private_key_pem
  filename        = "${path.module}/java-springboot-project-key.pem"
  file_permission = "0400"
}