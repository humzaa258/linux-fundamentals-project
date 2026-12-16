# Deployment Guide

## Build the Docker Image
sudo docker build -t linux-fundamentals .

## Run the Website Container
sudo docker run -d --name linux-portfolio -p 80:80 --restart=unless-stopped linux-fundamentals

## Verify Deployment
sudo docker ps
curl -I localhost

The website is served through Nginx on port 80. The AWS security group allows HTTP traffic on port 80.
