/*# -- S3 bucket for flowlogs --

resource "aws_s3_bucket" "cnapp_flow_logs_store" {
  bucket = "cnapp-flow-logs-${var.account_id}"
  tags = {
    Name = "VPC flow logs"
  }
  lifecycle {
    prevent_destroy = false
  }
}

resource "aws_s3_bucket_public_access_block" "cnapp_flow_logs_store" {
  bucket                  = aws_s3_bucket.cnapp_flow_logs_store.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_flow_log" "cnapp_vpc_flow_logs" {
  log_destination      = aws_s3_bucket.cnapp_flow_logs_store.arn
  log_destination_type = "s3"
  traffic_type         = "ALL"
  vpc_id               = aws_vpc.cnapp_vpc.id

}
*/

