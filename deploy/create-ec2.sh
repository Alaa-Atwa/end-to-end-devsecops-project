#!/usr/bin/env bash 

echo "==========================================="
echo " creating the ec2 from terminal ..."
echo "==========================================="

aws configure 
# add aws credentials you got from aws home page.

# create a key pair for ssh login
aws ec2 create-key-pair --key-name my-key --query 'KeyMaterial' --output text > my-key.pem

# securing the creds 
chmod 400 my-key.pem 

# creating the secuirty group 
aws ec2 create-security-group --group-name my-sg --description "My security group"

# allow ssh (port 22)
aws ec2 authorize-security-group-ingress --group-name my-sg --protocol tcp --port 22  --cidr 0.0.0.0/0

# Launch EC2 instance 
aws ec2 run-instances \
  --image-id ami-0c02fb55956c7d316 \   # " == amazon linux OS"
  --count 1 \
  --instance-type t2.micro \
  --key-name my-key \
  --security-groups my-sg

##
