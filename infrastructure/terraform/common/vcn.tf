# Virtual Cloud Network (VCN)

resource "oci_core_vcn" "main" {
  compartment_id = var.compartment_ocid
  cidr_blocks    = [var.vcn_cidr]
  display_name   = "${var.app_name}-${var.environment}-vcn"
  dns_label      = replace("${var.app_name}${var.environment}", "-", "")

  freeform_tags = merge(var.tags, {
    Name        = "${var.app_name}-${var.environment}-vcn"
    Environment = var.environment
    Application = var.app_name
  })
}

# Internet Gateway for public subnet
resource "oci_core_internet_gateway" "main" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.app_name}-${var.environment}-igw"
  enabled        = true

  freeform_tags = merge(var.tags, {
    Name        = "${var.app_name}-${var.environment}-igw"
    Environment = var.environment
  })
}

# NAT Gateway for private subnet
resource "oci_core_nat_gateway" "main" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.app_name}-${var.environment}-nat"

  freeform_tags = merge(var.tags, {
    Name        = "${var.app_name}-${var.environment}-nat"
    Environment = var.environment
  })
}

# Service Gateway for OCI services
resource "oci_core_service_gateway" "main" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.main.id
  display_name   = "${var.app_name}-${var.environment}-sgw"

  services {
    service_id = data.oci_core_services.all_services.services[0].id
  }

  freeform_tags = merge(var.tags, {
    Name        = "${var.app_name}-${var.environment}-sgw"
    Environment = var.environment
  })
}

# Data source for OCI services
data "oci_core_services" "all_services" {
  filter {
    name   = "name"
    values = ["All .* Services In Oracle Services Network"]
    regex  = true
  }
}
