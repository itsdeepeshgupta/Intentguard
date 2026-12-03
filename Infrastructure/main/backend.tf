terraform {
  # Settings (bucket, key, region, lockfile) are passed by the GitHub Actions workflow with -backend-config.
  backend "s3" {}
}
