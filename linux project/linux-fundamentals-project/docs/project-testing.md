# Project Testing

## Docker Testing
The Docker image was built successfully and the website container was started.

## Website Health Check
The health check script returned HTTP 200, confirming that the website was responding successfully.

## Backup Testing
The backup script created a compressed archive and verified its contents.

## Failure Testing
The health check script was tested while the website container was stopped. It returned exit code 1, indicating a failed health check.

## Result
The main deployment, health check, backup, and failure-testing procedures were completed successfully.
